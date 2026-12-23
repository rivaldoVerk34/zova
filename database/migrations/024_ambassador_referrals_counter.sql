-- 024_ambassador_referrals_counter.sql
-- Les parrainages affichés (total_referrals, active_referrals) sont recomptés depuis la table
-- referrals à chaque ajout, changement de statut ou suppression : plus d'addition à l'aveugle.
-- Idempotente.

CREATE OR REPLACE FUNCTION recount_ambassador_referrals(p_user UUID) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $fn$
BEGIN
  UPDATE ambassador_stats a SET
    total_referrals  = (SELECT count(*) FROM referrals r WHERE r.referrer_id = p_user),
    active_referrals = (SELECT count(*) FROM referrals r WHERE r.referrer_id = p_user AND r.status = 'active'),
    updated_at       = NOW()
  WHERE a.user_id = p_user;
  -- Le niveau et le taux de commission suivent les vrais chiffres (fonction existante de la base)
  IF to_regprocedure('update_ambassador_tier(uuid)') IS NOT NULL THEN
    PERFORM update_ambassador_tier(p_user);
  END IF;
END;
$fn$;

CREATE OR REPLACE FUNCTION trg_recount_referrals() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $fn$
BEGIN
  IF TG_OP IN ('UPDATE', 'DELETE') THEN PERFORM recount_ambassador_referrals(OLD.referrer_id); END IF;
  IF TG_OP IN ('INSERT', 'UPDATE') THEN PERFORM recount_ambassador_referrals(NEW.referrer_id); END IF;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_referrals_recount ON referrals;
CREATE TRIGGER trg_referrals_recount
  AFTER INSERT OR DELETE OR UPDATE OF status, referrer_id ON referrals
  FOR EACH ROW EXECUTE FUNCTION trg_recount_referrals();

SELECT recount_ambassador_referrals(user_id) FROM ambassador_stats;
