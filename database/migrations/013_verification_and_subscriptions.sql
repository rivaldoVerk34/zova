-- ============================================================
-- Migration 013 : Vérification d'Identité (Badge Bleu) & Abonnements VIP
-- ============================================================

-- 1. Ajout des colonnes premium sur users
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'users' AND column_name = 'is_premium'
    ) THEN
        ALTER TABLE users ADD COLUMN is_premium BOOLEAN NOT NULL DEFAULT FALSE;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'users' AND column_name = 'premium_until'
    ) THEN
        ALTER TABLE users ADD COLUMN premium_until TIMESTAMPTZ;
    END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_users_is_premium ON users(is_premium) WHERE is_premium = TRUE;

-- 2. Types ENUM si non existants
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'verification_status') THEN
        CREATE TYPE verification_status AS ENUM ('pending', 'approved', 'rejected');
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'subscription_tier') THEN
        CREATE TYPE subscription_tier AS ENUM ('monthly', 'annual');
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'subscription_status') THEN
        CREATE TYPE subscription_status AS ENUM ('active', 'cancelled', 'expired');
    END IF;
END $$;

-- 3. Table des demandes de vérification (Badge Bleu Officiel)
CREATE TABLE IF NOT EXISTS verification_requests (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    full_name           VARCHAR(150) NOT NULL,
    category            VARCHAR(50) NOT NULL, -- 'creator', 'business', 'public_figure', 'merchant'
    document_type       VARCHAR(50) NOT NULL, -- 'id_card', 'passport', 'driver_license'
    document_url        TEXT NOT NULL,
    bio                 TEXT,
    status              verification_status NOT NULL DEFAULT 'pending',
    reviewed_by         UUID REFERENCES users(id) ON DELETE SET NULL,
    reviewed_at         TIMESTAMPTZ,
    rejection_reason    TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_verification_user ON verification_requests(user_id);
CREATE INDEX IF NOT EXISTS idx_verification_status ON verification_requests(status, created_at DESC);

-- RLS sur verification_requests
ALTER TABLE verification_requests ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS verification_user_own ON verification_requests;
CREATE POLICY verification_user_own ON verification_requests
    USING (
        user_id = current_setting('app.current_user_id', TRUE)::UUID
        OR current_setting('app.user_role', TRUE) IN ('admin', 'superadmin', 'moderator')
    );

-- 4. Table des abonnements VIP / ZOVA Gold
CREATE TABLE IF NOT EXISTS subscriptions (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    tier                subscription_tier NOT NULL DEFAULT 'monthly',
    status              subscription_status NOT NULL DEFAULT 'active',
    current_period_start TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    current_period_end   TIMESTAMPTZ NOT NULL,
    auto_renew          BOOLEAN NOT NULL DEFAULT TRUE,
    payment_method      VARCHAR(50) NOT NULL DEFAULT 'wallet', -- 'wallet', 'fedapay', 'crypto'
    amount_paid         NUMERIC(18,2) NOT NULL,
    currency            CHAR(3) NOT NULL DEFAULT 'XOF',
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT subscriptions_user_unique UNIQUE (user_id)
);

CREATE INDEX IF NOT EXISTS idx_subscriptions_status_end ON subscriptions(status, current_period_end);

-- RLS sur subscriptions
ALTER TABLE subscriptions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS subscriptions_user_own ON subscriptions;
CREATE POLICY subscriptions_user_own ON subscriptions
    USING (
        user_id = current_setting('app.current_user_id', TRUE)::UUID
        OR current_setting('app.user_role', TRUE) IN ('admin', 'superadmin')
    );

-- 5. Ajout de subscription dans txn_type
ALTER TYPE txn_type ADD VALUE IF NOT EXISTS 'subscription';

