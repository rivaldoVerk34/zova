-- 022_counter_integrity.sql
-- Les compteurs affichés sont recalculés à partir des vraies tables, jamais additionnés
-- à l'aveugle. Les vues deviennent vérifiables : une vue = une ligne de watch_history
-- marquée `counted`, au plus une par personne, par vidéo et par jour.
-- Idempotente. Toutes les fonctions sont SECURITY DEFINER : la politique de sécurité par
-- ligne de user_profiles ne les empêche pas de mettre à jour le profil d'un autre compte.

-- ── Profil créateur : vidéos, produits, likes, vues (une seule définition) ──
ALTER TABLE user_profiles
  ADD COLUMN IF NOT EXISTS videos_count INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS products_count INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS followers_count INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS following_count INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS total_likes BIGINT NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS total_views BIGINT NOT NULL DEFAULT 0;

CREATE OR REPLACE FUNCTION recount_creator(p_user UUID) RETURNS VOID
LANGUAGE sql SECURITY DEFINER SET search_path = public, pg_temp AS $fn$
  UPDATE user_profiles up SET
    videos_count   = (SELECT count(*) FROM videos v WHERE v.creator_id = p_user AND v.status = 'active' AND v.deleted_at IS NULL),
    products_count = (SELECT count(*) FROM products p WHERE p.seller_id = p_user AND p.status = 'active' AND p.is_active),
    total_likes    = (SELECT coalesce(sum(v.likes_count), 0) FROM videos v WHERE v.creator_id = p_user AND v.status = 'active' AND v.deleted_at IS NULL),
    total_views    = (SELECT coalesce(sum(v.views_count), 0) FROM videos v WHERE v.creator_id = p_user AND v.status = 'active' AND v.deleted_at IS NULL)
  WHERE up.user_id = p_user;
$fn$;

CREATE OR REPLACE FUNCTION trg_recount_creator_videos() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $fn$
BEGIN
  IF TG_OP IN ('UPDATE', 'DELETE') THEN PERFORM recount_creator(OLD.creator_id); END IF;
  IF TG_OP IN ('INSERT', 'UPDATE') THEN PERFORM recount_creator(NEW.creator_id); END IF;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_videos_recount_creator ON videos;
CREATE TRIGGER trg_videos_recount_creator
  AFTER INSERT OR DELETE OR UPDATE OF status, deleted_at, creator_id ON videos
  FOR EACH ROW EXECUTE FUNCTION trg_recount_creator_videos();

CREATE OR REPLACE FUNCTION trg_recount_creator_products() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $fn$
BEGIN
  IF TG_OP IN ('UPDATE', 'DELETE') THEN PERFORM recount_creator(OLD.seller_id); END IF;
  IF TG_OP IN ('INSERT', 'UPDATE') THEN PERFORM recount_creator(NEW.seller_id); END IF;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_products_recount_creator ON products;
CREATE TRIGGER trg_products_recount_creator
  AFTER INSERT OR DELETE OR UPDATE OF status, is_active, seller_id ON products
  FOR EACH ROW EXECUTE FUNCTION trg_recount_creator_products();

-- ── Likes : recompte la vidéo puis le profil (ne dérive plus au retrait d'un like) ──
CREATE OR REPLACE FUNCTION public.sync_video_likes() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $fn$
DECLARE vid UUID; creator UUID;
BEGIN
  IF TG_OP = 'INSERT' THEN vid := NEW.video_id; ELSE vid := OLD.video_id; END IF;
  UPDATE videos SET likes_count = (SELECT count(*) FROM likes WHERE video_id = vid)
    WHERE id = vid RETURNING creator_id INTO creator;
  IF creator IS NOT NULL THEN PERFORM recount_creator(creator); END IF;
  RETURN NULL;
END;
$fn$;

-- ── Commentaires : comments_count de la vidéo et replies_count du parent ──
CREATE OR REPLACE FUNCTION trg_recount_comments() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $fn$
DECLARE vid UUID; par UUID;
BEGIN
  IF TG_OP = 'DELETE' THEN vid := OLD.video_id; par := OLD.parent_id;
  ELSE vid := NEW.video_id; par := NEW.parent_id; END IF;
  UPDATE videos SET comments_count = (SELECT count(*) FROM comments WHERE video_id = vid AND NOT is_deleted) WHERE id = vid;
  IF par IS NOT NULL THEN
    UPDATE comments SET replies_count = (SELECT count(*) FROM comments WHERE parent_id = par AND NOT is_deleted) WHERE id = par;
  END IF;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_comments_recount ON comments;
CREATE TRIGGER trg_comments_recount
  AFTER INSERT OR DELETE OR UPDATE OF is_deleted, video_id, parent_id ON comments
  FOR EACH ROW EXECUTE FUNCTION trg_recount_comments();

-- ── Enchères : bid_count ──
CREATE OR REPLACE FUNCTION trg_recount_bids() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $fn$
DECLARE aid UUID;
BEGIN
  IF TG_OP = 'DELETE' THEN aid := OLD.auction_id; ELSE aid := NEW.auction_id; END IF;
  UPDATE auctions SET bid_count = (SELECT count(*) FROM auction_bids WHERE auction_id = aid) WHERE id = aid;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_bids_recount ON auction_bids;
CREATE TRIGGER trg_bids_recount
  AFTER INSERT OR DELETE ON auction_bids
  FOR EACH ROW EXECUTE FUNCTION trg_recount_bids();

-- ── Vues : une ligne `counted` par personne, vidéo et jour ──
ALTER TABLE watch_history ADD COLUMN IF NOT EXISTS counted BOOLEAN NOT NULL DEFAULT FALSE;
CREATE UNIQUE INDEX IF NOT EXISTS watch_history_one_counted_per_day
  ON watch_history (user_id, video_id, ((watched_at AT TIME ZONE 'UTC')::date)) WHERE counted;

CREATE OR REPLACE FUNCTION trg_count_video_view() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $fn$
DECLARE creator UUID;
BEGIN
  UPDATE videos SET views_count = views_count + 1 WHERE id = NEW.video_id RETURNING creator_id INTO creator;
  IF creator IS NOT NULL THEN
    UPDATE user_profiles SET total_views = total_views + 1 WHERE user_id = creator;
  END IF;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_watch_history_count ON watch_history;
CREATE TRIGGER trg_watch_history_count
  AFTER INSERT ON watch_history
  FOR EACH ROW WHEN (NEW.counted) EXECUTE FUNCTION trg_count_video_view();

-- ── Remise en cohérence unique de ce qui existe déjà ──
UPDATE videos v SET
  likes_count    = (SELECT count(*) FROM likes l WHERE l.video_id = v.id),
  comments_count = (SELECT count(*) FROM comments c WHERE c.video_id = v.id AND NOT c.is_deleted),
  views_count    = (SELECT count(*) FROM watch_history w WHERE w.video_id = v.id AND w.counted);
UPDATE comments c SET replies_count = (SELECT count(*) FROM comments r WHERE r.parent_id = c.id AND NOT r.is_deleted);
UPDATE auctions a SET bid_count = (SELECT count(*) FROM auction_bids b WHERE b.auction_id = a.id);
UPDATE user_profiles up SET
  followers_count = (SELECT count(*) FROM follows f WHERE f.following_id = up.user_id),
  following_count = (SELECT count(*) FROM follows f WHERE f.follower_id = up.user_id);
SELECT recount_creator(user_id) FROM user_profiles;
