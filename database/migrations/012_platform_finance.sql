-- ============================================================
-- Migration 012 : Infrastructure financière plateforme
-- - Ajout des valeurs manquantes dans l'enum txn_type
-- - Création de la table wallet_balances (solde XOF disponible)
-- - Index sur transactions pour audit rapide
-- ============================================================

-- 1. Nouveaux types de transaction (commissions, déblocages escrow)
-- IF NOT EXISTS évite les erreurs si déjà présents (rollback-safe)
ALTER TYPE txn_type ADD VALUE IF NOT EXISTS 'platform_fee';
ALTER TYPE txn_type ADD VALUE IF NOT EXISTS 'escrow_release';
ALTER TYPE txn_type ADD VALUE IF NOT EXISTS 'watch_reward';
ALTER TYPE txn_type ADD VALUE IF NOT EXISTS 'spin_reward';
ALTER TYPE txn_type ADD VALUE IF NOT EXISTS 'ambassador_bonus';

-- 2. Table wallet_balances : solde fiat (XOF/EUR/USD) disponible pour retrait
--    Séparé de creator_wallets (qui gère les coins et le pending des créateurs)
CREATE TABLE IF NOT EXISTS wallet_balances (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    currency        CHAR(3) NOT NULL DEFAULT 'XOF',
    balance         NUMERIC(18,2) NOT NULL DEFAULT 0.00 CHECK (balance >= 0),
    locked_balance  NUMERIC(18,2) NOT NULL DEFAULT 0.00 CHECK (locked_balance >= 0),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT wallet_balances_user_currency UNIQUE (user_id, currency)
);

-- Index pour lecture rapide par user (tous ses portefeuilles)
CREATE INDEX IF NOT EXISTS idx_wallet_balances_user ON wallet_balances(user_id);

-- RLS : un utilisateur ne voit que son propre solde
ALTER TABLE wallet_balances ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS wallet_balances_own ON wallet_balances;
CREATE POLICY wallet_balances_own ON wallet_balances
    USING (
        user_id = current_setting('app.current_user_id', TRUE)::UUID
        OR current_setting('app.user_role', TRUE) IN ('admin', 'superadmin')
    );

-- 3. Table platform_revenues : traçabilité des revenus ZOVA (audit comptable)
CREATE TABLE IF NOT EXISTS platform_revenues (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source_type     TEXT NOT NULL,       -- 'escrow_commission' | 'gift_cut' | 'coin_margin' | 'withdrawal_fee'
    source_id       UUID,               -- order_id / transaction_id source
    amount          NUMERIC(18,2) NOT NULL CHECK (amount > 0),
    currency        CHAR(3) NOT NULL DEFAULT 'XOF',
    recorded_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    metadata        JSONB
);

CREATE INDEX IF NOT EXISTS idx_platform_revenues_type ON platform_revenues(source_type, recorded_at DESC);

-- 4. Index supplémentaires sur transactions pour recherche rapide
CREATE INDEX IF NOT EXISTS idx_transactions_type ON transactions(type, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_user_type ON transactions(user_id, type, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_reference ON transactions(reference_number);

-- 5. Colonne metadata sur transactions si absente (pour stocker infos extra webhook)
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'transactions' AND column_name = 'metadata'
    ) THEN
        ALTER TABLE transactions ADD COLUMN metadata JSONB;
    END IF;
END $$;

-- 6. Trigger : mettre à jour wallet_balances.updated_at automatiquement
CREATE OR REPLACE FUNCTION update_wallet_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_wallet_balances_updated_at ON wallet_balances;
CREATE TRIGGER trg_wallet_balances_updated_at
    BEFORE UPDATE ON wallet_balances
    FOR EACH ROW EXECUTE FUNCTION update_wallet_updated_at();

