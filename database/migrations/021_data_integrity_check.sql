-- 021_data_integrity_check.sql
-- Fonction de contrôle : compare chaque compteur affiché à la vraie table et signale
-- tout écart ou toute donnée sans source. Aucun résultat = tout est cohérent.
-- Usage :  SELECT * FROM check_data_integrity();
-- Ne modifie rien. Idempotente (CREATE OR REPLACE).

CREATE OR REPLACE FUNCTION check_data_integrity()
RETURNS TABLE (verification TEXT, reference TEXT, affiche TEXT, reel TEXT)
LANGUAGE plpgsql STABLE SET search_path = public, pg_temp AS $fn$
BEGIN
  -- Abonnés / abonnements
  RETURN QUERY SELECT 'abonnes'::text, up.user_id::text, up.followers_count::text,
      (SELECT count(*) FROM follows f WHERE f.following_id = up.user_id)::text
    FROM user_profiles up
    WHERE up.followers_count <> (SELECT count(*) FROM follows f WHERE f.following_id = up.user_id);
  RETURN QUERY SELECT 'abonnements'::text, up.user_id::text, up.following_count::text,
      (SELECT count(*) FROM follows f WHERE f.follower_id = up.user_id)::text
    FROM user_profiles up
    WHERE up.following_count <> (SELECT count(*) FROM follows f WHERE f.follower_id = up.user_id);

  -- Vidéos : likes, commentaires, vues
  RETURN QUERY SELECT 'likes_video'::text, v.id::text, v.likes_count::text,
      (SELECT count(*) FROM likes l WHERE l.video_id = v.id)::text
    FROM videos v WHERE v.likes_count <> (SELECT count(*) FROM likes l WHERE l.video_id = v.id);
  RETURN QUERY SELECT 'commentaires_video'::text, v.id::text, v.comments_count::text,
      (SELECT count(*) FROM comments c WHERE c.video_id = v.id AND NOT c.is_deleted)::text
    FROM videos v WHERE v.comments_count <> (SELECT count(*) FROM comments c WHERE c.video_id = v.id AND NOT c.is_deleted);
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = current_schema()
             AND table_name = 'watch_history' AND column_name = 'counted') THEN
    RETURN QUERY EXECUTE $q$SELECT 'vues_video'::text, v.id::text, v.views_count::text,
        (SELECT count(*) FROM watch_history w WHERE w.video_id = v.id AND w.counted)::text
      FROM videos v WHERE v.views_count <> (SELECT count(*) FROM watch_history w WHERE w.video_id = v.id AND w.counted)$q$;
  ELSE
    RETURN QUERY SELECT 'vues_video (aucune preuve en base)'::text, v.id::text, v.views_count::text,
        (SELECT count(*) FROM watch_history w WHERE w.video_id = v.id)::text
      FROM videos v WHERE v.views_count <> (SELECT count(*) FROM watch_history w WHERE w.video_id = v.id);
  END IF;

  -- Profils : contenus et totaux
  RETURN QUERY SELECT 'videos_profil'::text, up.user_id::text, up.videos_count::text,
      (SELECT count(*) FROM videos v WHERE v.creator_id = up.user_id AND v.status = 'active' AND v.deleted_at IS NULL)::text
    FROM user_profiles up
    WHERE up.videos_count <> (SELECT count(*) FROM videos v WHERE v.creator_id = up.user_id AND v.status = 'active' AND v.deleted_at IS NULL);
  RETURN QUERY SELECT 'produits_profil'::text, up.user_id::text, up.products_count::text,
      (SELECT count(*) FROM products p WHERE p.seller_id = up.user_id AND p.status = 'active' AND p.is_active)::text
    FROM user_profiles up
    WHERE up.products_count <> (SELECT count(*) FROM products p WHERE p.seller_id = up.user_id AND p.status = 'active' AND p.is_active);
  RETURN QUERY SELECT 'likes_profil'::text, up.user_id::text, up.total_likes::text,
      (SELECT coalesce(sum(v.likes_count), 0) FROM videos v WHERE v.creator_id = up.user_id AND v.status = 'active' AND v.deleted_at IS NULL)::text
    FROM user_profiles up
    WHERE up.total_likes <> (SELECT coalesce(sum(v.likes_count), 0) FROM videos v WHERE v.creator_id = up.user_id AND v.status = 'active' AND v.deleted_at IS NULL);
  RETURN QUERY SELECT 'vues_profil'::text, up.user_id::text, up.total_views::text,
      (SELECT coalesce(sum(v.views_count), 0) FROM videos v WHERE v.creator_id = up.user_id AND v.status = 'active' AND v.deleted_at IS NULL)::text
    FROM user_profiles up
    WHERE up.total_views <> (SELECT coalesce(sum(v.views_count), 0) FROM videos v WHERE v.creator_id = up.user_id AND v.status = 'active' AND v.deleted_at IS NULL);
  RETURN QUERY SELECT 'utilisateur_sans_profil'::text, u.id::text, 'aucun profil'::text, 'profil attendu'::text
    FROM users u WHERE NOT EXISTS (SELECT 1 FROM user_profiles p WHERE p.user_id = u.id);

  -- Enchères
  RETURN QUERY SELECT 'encheres'::text, a.id::text, a.bid_count::text,
      (SELECT count(*) FROM auction_bids b WHERE b.auction_id = a.id)::text
    FROM auctions a WHERE a.bid_count <> (SELECT count(*) FROM auction_bids b WHERE b.auction_id = a.id);

  -- Associations : totaux affichés vs dons enregistrés comme complétés
  RETURN QUERY SELECT 'dons_total'::text, c.id::text, c.total_raised::text,
      (SELECT coalesce(sum(d.amount), 0) FROM donations d WHERE d.charity_id = c.id AND d.status = 'completed')::text
    FROM charities c
    WHERE c.total_raised <> (SELECT coalesce(sum(d.amount), 0) FROM donations d WHERE d.charity_id = c.id AND d.status = 'completed');
  RETURN QUERY SELECT 'dons_donateurs'::text, c.id::text, c.donor_count::text,
      (SELECT count(DISTINCT d.donor_id) FROM donations d WHERE d.charity_id = c.id AND d.status = 'completed')::text
    FROM charities c
    WHERE c.donor_count <> (SELECT count(DISTINCT d.donor_id) FROM donations d WHERE d.charity_id = c.id AND d.status = 'completed');

  -- Données saisies à la main, sans source
  IF to_regclass('impact_metrics') IS NOT NULL THEN
    RETURN QUERY EXECUTE $q$SELECT 'impact_metrics (ligne manuelle)'::text, id::text, total_users::text, 'aucune source'::text FROM impact_metrics$q$;
  END IF;

  -- Ventes par produit : commandes payées et au-delà, hors lignes remboursées
  IF to_regclass('order_items') IS NOT NULL THEN
    RETURN QUERY EXECUTE $q$SELECT 'ventes_produit'::text, p.id::text, p.total_sold::text,
        (SELECT coalesce(sum(oi.quantity), 0) FROM order_items oi JOIN orders o ON o.id = oi.order_id
          WHERE oi.product_id = p.id AND o.status::text IN ('paid','preparing','shipped','delivered') AND oi.refunded_at IS NULL)::text
      FROM products p
      WHERE p.total_sold <> (SELECT coalesce(sum(oi.quantity), 0) FROM order_items oi JOIN orders o ON o.id = oi.order_id
          WHERE oi.product_id = p.id AND o.status::text IN ('paid','preparing','shipped','delivered') AND oi.refunded_at IS NULL)$q$;
  END IF;

  -- Ambassadeurs : parrainages et commissions réels
  IF to_regclass('ambassador_stats') IS NOT NULL AND to_regclass('referrals') IS NOT NULL
     AND to_regclass('ambassador_commissions') IS NOT NULL THEN
    RETURN QUERY EXECUTE $q$SELECT 'ambassadeur_parrainages'::text, a.user_id::text, a.total_referrals::text,
        (SELECT count(*) FROM referrals r WHERE r.referrer_id = a.user_id)::text
      FROM ambassador_stats a
      WHERE a.total_referrals <> (SELECT count(*) FROM referrals r WHERE r.referrer_id = a.user_id)$q$;
    RETURN QUERY EXECUTE $q$SELECT 'ambassadeur_commission'::text, a.user_id::text, a.total_commission::text,
        (SELECT coalesce(sum(c.commission_amount), 0) FROM ambassador_commissions c WHERE c.ambassador_id = a.user_id)::text
      FROM ambassador_stats a
      WHERE a.total_commission <> (SELECT coalesce(sum(c.commission_amount), 0) FROM ambassador_commissions c WHERE c.ambassador_id = a.user_id)$q$;
  END IF;

  -- Réputation vendeur : les avis vendeur vivent dans seller_reviews
  IF to_regclass('seller_trust_scores') IS NOT NULL AND to_regclass('seller_reviews') IS NOT NULL THEN
    RETURN QUERY EXECUTE $q$SELECT 'avis_vendeur'::text, s.seller_id::text, s.total_reviews::text,
        (SELECT count(*) FROM seller_reviews r WHERE r.seller_id = s.seller_id)::text
      FROM seller_trust_scores s
      WHERE s.total_reviews <> (SELECT count(*) FROM seller_reviews r WHERE r.seller_id = s.seller_id)$q$;
  END IF;

  -- Commandes et séquestre
  RETURN QUERY SELECT 'commande_payee_sans_paid_at'::text, o.id::text, o.status::text, 'paid_at vide'::text
    FROM orders o WHERE o.status::text IN ('paid','preparing','shipped','delivered') AND o.paid_at IS NULL;
  IF to_regclass('escrow_holds') IS NOT NULL THEN
    RETURN QUERY SELECT 'commande_payee_sans_sequestre'::text, o.id::text, o.status::text, 'aucun escrow_holds'::text
      FROM orders o WHERE o.status::text IN ('paid','preparing','shipped')
      AND NOT EXISTS (SELECT 1 FROM escrow_holds e WHERE e.order_id = o.id);
  END IF;

  -- Portefeuilles : solde = somme du journal (si le portefeuille unifié existe)
  IF to_regclass('wallet_entries') IS NOT NULL THEN
    RETURN QUERY EXECUTE $q$SELECT 'portefeuille_vs_journal'::text, w.user_id::text || ' ' || w.currency,
        w.balance::text, coalesce(e.s, 0)::text
      FROM wallet_balances w
      LEFT JOIN (SELECT user_id, currency, sum(amount) AS s FROM wallet_entries WHERE bucket = 'available' GROUP BY 1, 2) e
        ON e.user_id = w.user_id AND e.currency = w.currency
      WHERE w.balance <> coalesce(e.s, 0)$q$;
  END IF;
END;
$fn$;
