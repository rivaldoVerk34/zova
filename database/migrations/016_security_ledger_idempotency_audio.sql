-- 016: Sécurité financière (contraintes solde >= 0, ledger immuable, idempotence) + Notes vocales

-- 1. Contraintes strictes anti-solde-négatif au niveau PostgreSQL
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'wallets')
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_wallets_balance_non_negative') THEN
    ALTER TABLE wallets ADD CONSTRAINT chk_wallets_balance_non_negative CHECK (balance >= 0);
  END IF;

  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'coin_balances')
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_coin_balances_non_negative') THEN
    ALTER TABLE coin_balances ADD CONSTRAINT chk_coin_balances_non_negative CHECK (balance >= 0);
  END IF;
END $$;

-- 2. Grand livre comptable immuable (Double-entry Ledger)
CREATE TABLE IF NOT EXISTS wallet_ledger (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id),
  currency VARCHAR(10) NOT NULL DEFAULT 'XOF',
  amount NUMERIC(14,2) NOT NULL,
  balance_before NUMERIC(14,2) NOT NULL,
  balance_after NUMERIC(14,2) NOT NULL,
  reference_type VARCHAR(50) NOT NULL,
  reference_id UUID,
  idempotency_key VARCHAR(128) UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_wallet_ledger_user_created ON wallet_ledger(user_id, created_at DESC);

-- Empêcher toute modification ou suppression sur wallet_ledger
CREATE OR REPLACE FUNCTION prevent_ledger_mutation()
RETURNS TRIGGER AS $$
BEGIN
  RAISE EXCEPTION 'wallet_ledger est immuable : UPDATE et DELETE sont interdits';
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_wallet_ledger_immutable ON wallet_ledger;
CREATE TRIGGER trg_wallet_ledger_immutable
  BEFORE UPDATE OR DELETE ON wallet_ledger
  FOR EACH ROW EXECUTE FUNCTION prevent_ledger_mutation();

-- 3. Clés d'idempotence (protection anti-double paiement / double clic)
CREATE TABLE IF NOT EXISTS idempotency_keys (
  key VARCHAR(128) PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id),
  method VARCHAR(10) NOT NULL,
  path TEXT NOT NULL,
  response_status INT,
  response_body JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  expires_at TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '24 hours')
);

CREATE INDEX IF NOT EXISTS idx_idempotency_expires ON idempotency_keys(expires_at);

-- 4. Support des messages vocaux compressés dans le chat
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'messages') THEN
    ALTER TABLE messages ADD COLUMN IF NOT EXISTS voice_note_url TEXT;
    ALTER TABLE messages ADD COLUMN IF NOT EXISTS voice_duration_ms INT;
    ALTER TABLE messages ADD COLUMN IF NOT EXISTS voice_waveform JSONB;
  END IF;
END $$;

