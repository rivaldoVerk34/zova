-- 019_unified_wallet_escrow.sql
-- Portefeuille unique (wallet_balances), journal d'écritures (wallet_entries),
-- séquestre lié à la livraison, payouts exécutables, partitions audit_logs.
-- Idempotente : peut être rejouée sans erreur.

-- ─────────────────────────────────────────────────────────────
-- 1. audit_logs : partition par défaut si la table est partitionnée (sans chevaucher l'existant)
--    Sans cela, tout INSERT après 2026-03-31 échoue (retraits compris).
-- ─────────────────────────────────────────────────────────────
DO $$
DECLARE
  is_part BOOLEAN;
  has_default BOOLEAN;
BEGIN
  SELECT c.relkind = 'p' INTO is_part
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE c.relname = 'audit_logs' AND n.nspname = current_schema();

  IF is_part IS TRUE THEN
    SELECT EXISTS (SELECT 1 FROM pg_partitioned_table pt
                   WHERE pt.partrelid = 'audit_logs'::regclass AND pt.partdefid <> 0) INTO has_default;
    IF NOT has_default THEN
      EXECUTE 'CREATE TABLE audit_logs_default PARTITION OF audit_logs DEFAULT';
    END IF;
  END IF;
END $$;

-- ─────────────────────────────────────────────────────────────
-- 2. payments : provider 'nowpayments', statut 'needs_refund', référence unique
-- ─────────────────────────────────────────────────────────────
DO $$
DECLARE c RECORD;
BEGIN
  FOR c IN SELECT conname FROM pg_constraint
           WHERE conrelid = 'payments'::regclass AND contype = 'c'
             AND (pg_get_constraintdef(oid) ILIKE '%provider%' OR pg_get_constraintdef(oid) ILIKE '%status%')
  LOOP
    EXECUTE format('ALTER TABLE payments DROP CONSTRAINT %I', c.conname);
  END LOOP;
END $$;

ALTER TABLE payments ADD CONSTRAINT payments_provider_check
  CHECK (provider IN ('fedapay', 'cinetpay', 'nowpayments'));
ALTER TABLE payments ADD CONSTRAINT payments_status_check
  CHECK (status IN ('pending', 'approved', 'declined', 'cancelled', 'refunded', 'needs_refund'));

-- Échoue s'il existe déjà des doublons (provider, reference) : à nettoyer avant.
CREATE UNIQUE INDEX IF NOT EXISTS payments_provider_reference_uq
  ON payments (provider, reference) WHERE reference IS NOT NULL;

-- ─────────────────────────────────────────────────────────────
-- 3. escrow_holds : étapes de livraison, QR, commission, arbitrage
-- ─────────────────────────────────────────────────────────────
ALTER TABLE escrow_holds
  ADD COLUMN IF NOT EXISTS qr_token             VARCHAR(64),
  ADD COLUMN IF NOT EXISTS qr_token_expires_at  TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS platform_fee         NUMERIC(18,2),
  ADD COLUMN IF NOT EXISTS seller_payout        NUMERIC(18,2),
  ADD COLUMN IF NOT EXISTS release_reason       VARCHAR(30),
  ADD COLUMN IF NOT EXISTS resolved_by          UUID REFERENCES users(id),
  ADD COLUMN IF NOT EXISTS resolved_at          TIMESTAMPTZ;

-- Devise du séquestre : reprise depuis la COMMANDE (orders.currency_code, NOT NULL).
-- payments.currency n'est pas fiable (défaut 'XOF' même pour une commande en USD).
-- Un trigger remplit la devise des nouvelles lignes et refuse l'insertion plutôt que de la supposer.
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema = current_schema()
                   AND table_name = 'escrow_holds' AND column_name = 'currency') THEN
    ALTER TABLE escrow_holds ADD COLUMN currency CHAR(3);
    UPDATE escrow_holds eh SET currency = upper(trim(o.currency_code))
    FROM orders o WHERE o.id = eh.order_id;
    ALTER TABLE escrow_holds ALTER COLUMN currency SET NOT NULL;
    ALTER TABLE escrow_holds ADD CONSTRAINT escrow_holds_currency_format CHECK (currency ~ '^[A-Z]{3}$');
  END IF;
END $$;

CREATE OR REPLACE FUNCTION escrow_holds_set_currency() RETURNS trigger AS $t$
BEGIN
  IF NEW.currency IS NULL THEN
    SELECT upper(trim(currency_code)) INTO NEW.currency FROM orders WHERE id = NEW.order_id;
  END IF;
  IF NEW.currency IS NULL THEN
    RAISE EXCEPTION 'Devise du séquestre introuvable pour la commande %', NEW.order_id;
  END IF;
  RETURN NEW;
END;
$t$ LANGUAGE plpgsql;
DROP TRIGGER IF EXISTS trg_escrow_holds_set_currency ON escrow_holds;
CREATE TRIGGER trg_escrow_holds_set_currency
  BEFORE INSERT ON escrow_holds FOR EACH ROW EXECUTE FUNCTION escrow_holds_set_currency();

DO $$
DECLARE c RECORD;
BEGIN
  FOR c IN SELECT conname FROM pg_constraint
           WHERE conrelid = 'escrow_holds'::regclass AND contype = 'c'
             AND pg_get_constraintdef(oid) ILIKE '%status%'
  LOOP
    EXECUTE format('ALTER TABLE escrow_holds DROP CONSTRAINT %I', c.conname);
  END LOOP;
END $$;

ALTER TABLE escrow_holds ADD CONSTRAINT escrow_holds_status_check
  CHECK (status IN ('held', 'released', 'refund_pending', 'refunded', 'disputed'));

-- Les dates de livraison vivent sur orders (shipped_at / delivered_at).
CREATE INDEX IF NOT EXISTS idx_orders_delivered_at ON orders (delivered_at) WHERE delivered_at IS NOT NULL;

-- ─────────────────────────────────────────────────────────────
-- 4. Journal d'écritures (remplace wallet_ledger, jamais utilisée par le code)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS wallet_entries (
  id               BIGSERIAL PRIMARY KEY,
  user_id          UUID NOT NULL REFERENCES users(id),
  currency         CHAR(3) NOT NULL,
  bucket           VARCHAR(10) NOT NULL CHECK (bucket IN ('available', 'pending')),
  amount           NUMERIC(18,2) NOT NULL CHECK (amount <> 0),
  balance_after    NUMERIC(18,2) NOT NULL,
  entry_type       VARCHAR(40) NOT NULL,
  ref_type         VARCHAR(30),
  ref_id           UUID,
  idempotency_key  VARCHAR(150) NOT NULL UNIQUE,
  metadata         JSONB,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_wallet_entries_user ON wallet_entries (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_wallet_entries_ref  ON wallet_entries (ref_type, ref_id);

-- ─────────────────────────────────────────────────────────────
-- 5. wallet_balances devient LE portefeuille (disponible + en attente + cumuls)
--    Fusion unique depuis creator_wallets, dans la devise de chaque ligne (jamais convertie).
--    Quand une ligne (user, devise) existe déjà dans wallet_balances, on garde son solde
--    disponible pour ne pas compter deux fois l'argent crédité dans les deux tables.
-- ─────────────────────────────────────────────────────────────
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema = current_schema()
                   AND table_name = 'wallet_balances' AND column_name = 'pending_balance') THEN

    ALTER TABLE wallet_balances
      ADD COLUMN pending_balance  NUMERIC(18,2) NOT NULL DEFAULT 0 CHECK (pending_balance >= 0),
      ADD COLUMN total_earned     NUMERIC(18,2) NOT NULL DEFAULT 0,
      ADD COLUMN total_withdrawn  NUMERIC(18,2) NOT NULL DEFAULT 0;

    IF to_regclass('creator_wallets') IS NOT NULL THEN
      INSERT INTO wallet_balances (user_id, currency, balance, pending_balance, total_earned, total_withdrawn)
      SELECT cw.user_id, upper(trim(cw.currency_code)),
             GREATEST(cw.available_balance, 0), GREATEST(cw.pending_balance, 0),
             cw.total_earned, cw.total_withdrawn
      FROM creator_wallets cw
      ON CONFLICT (user_id, currency) DO UPDATE
        SET pending_balance = EXCLUDED.pending_balance,
            total_earned    = EXCLUDED.total_earned,
            total_withdrawn = EXCLUDED.total_withdrawn;
    END IF;

    -- Écritures d'ouverture : le journal se réconcilie avec les soldes repris.
    INSERT INTO wallet_entries (user_id, currency, bucket, amount, balance_after, entry_type, idempotency_key)
    SELECT user_id, currency, 'available', balance, balance, 'opening_balance', 'opening:available:' || id
    FROM wallet_balances WHERE balance > 0
    ON CONFLICT (idempotency_key) DO NOTHING;
    INSERT INTO wallet_entries (user_id, currency, bucket, amount, balance_after, entry_type, idempotency_key)
    SELECT user_id, currency, 'pending', pending_balance, pending_balance, 'opening_balance', 'opening:pending:' || id
    FROM wallet_balances WHERE pending_balance > 0
    ON CONFLICT (idempotency_key) DO NOTHING;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'wallet_balances_currency_format') THEN
    ALTER TABLE wallet_balances ADD CONSTRAINT wallet_balances_currency_format CHECK (currency ~ '^[A-Z]{3}$') NOT VALID;
  END IF;
END $$;

-- ─────────────────────────────────────────────────────────────
-- 6. payouts : plus de dépendance à creator_wallets, reprise sur incident
-- ─────────────────────────────────────────────────────────────
ALTER TABLE payouts ALTER COLUMN wallet_id DROP NOT NULL;
ALTER TABLE payouts
  ADD COLUMN IF NOT EXISTS wallet_balance_id UUID REFERENCES wallet_balances(id),
  ADD COLUMN IF NOT EXISTS attempts          INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS locked_at         TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS idempotency_key   VARCHAR(100);

CREATE UNIQUE INDEX IF NOT EXISTS payouts_idempotency_uq
  ON payouts (creator_id, idempotency_key) WHERE idempotency_key IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_payouts_pending
  ON payouts (created_at) WHERE status = 'pending';

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'payouts_amount_positive') THEN
    ALTER TABLE payouts ADD CONSTRAINT payouts_amount_positive CHECK (amount > 0) NOT VALID;
  END IF;
END $$;

-- ─────────────────────────────────────────────────────────────
-- 7. Idempotence des requêtes : empreinte du corps (si la table existe)
-- ─────────────────────────────────────────────────────────────
DO $$
BEGIN
  IF to_regclass('idempotency_keys') IS NOT NULL THEN
    ALTER TABLE idempotency_keys ADD COLUMN IF NOT EXISTS request_hash VARCHAR(64);
  END IF;
END $$;

-- ─────────────────────────────────────────────────────────────
-- 8. creator_wallets passe en lecture seule : tout code oublié échoue bruyamment
--    (retirer ce bloc si tu veux une période de transition silencieuse).
-- ─────────────────────────────────────────────────────────────
DO $$
BEGIN
  IF to_regclass('creator_wallets') IS NOT NULL THEN
    EXECUTE $f$
      CREATE OR REPLACE FUNCTION creator_wallets_readonly() RETURNS trigger AS $t$
      BEGIN
        RAISE EXCEPTION 'creator_wallets est en lecture seule depuis la migration 019 : utiliser wallet_balances';
      END;
      $t$ LANGUAGE plpgsql
    $f$;
    DROP TRIGGER IF EXISTS trg_creator_wallets_readonly ON creator_wallets;
    CREATE TRIGGER trg_creator_wallets_readonly
      BEFORE INSERT OR UPDATE OR DELETE ON creator_wallets
      FOR EACH ROW EXECUTE FUNCTION creator_wallets_readonly();
    COMMENT ON TABLE creator_wallets IS 'LEGACY (019) : remplacée par wallet_balances. À supprimer après validation.';
  END IF;
END $$;
