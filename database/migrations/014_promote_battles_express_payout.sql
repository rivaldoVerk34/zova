-- ============================================================
-- Migration 014 : Monétisation Ultra-Rentable ZOVA
-- 1. ZOVA Promote (Sponsorisation vidéo & produits en 1 clic)
-- 2. Live Battles PK (Partage 50/50 des cadeaux en temps réel)
-- 3. Retraits Express Instantanés (< 60 secondes, commission majorée)
-- ============================================================

-- 1. Table des campagnes de sponsorisation vidéo (ZOVA Promote)
CREATE TABLE IF NOT EXISTS video_promotions (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    video_id            UUID NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
    user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    budget              NUMERIC(18,2) NOT NULL CHECK (budget > 0),
    currency            CHAR(3) NOT NULL DEFAULT 'XOF',
    target_views        INTEGER NOT NULL CHECK (target_views > 0),
    delivered_views     INTEGER NOT NULL DEFAULT 0 CHECK (delivered_views >= 0),
    status              VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'completed', 'paused')),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at        TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_promotions_active ON video_promotions(status, created_at DESC) WHERE status = 'active';
CREATE INDEX IF NOT EXISTS idx_promotions_video ON video_promotions(video_id);
CREATE INDEX IF NOT EXISTS idx_promotions_user ON video_promotions(user_id);

-- RLS
ALTER TABLE video_promotions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS video_promotions_own ON video_promotions;
CREATE POLICY video_promotions_own ON video_promotions
    USING (
        user_id = current_setting('app.current_user_id', TRUE)::UUID
        OR current_setting('app.user_role', TRUE) IN ('admin', 'superadmin')
    );

-- 2. Table des Live Battles PK (Duels de créateurs en direct)
CREATE TABLE IF NOT EXISTS live_battles (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    host_stream_id      UUID NOT NULL REFERENCES live_streams(id) ON DELETE CASCADE,
    challenger_stream_id UUID NOT NULL REFERENCES live_streams(id) ON DELETE CASCADE,
    status              VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'completed', 'cancelled')),
    host_points         INTEGER NOT NULL DEFAULT 0,
    challenger_points   INTEGER NOT NULL DEFAULT 0,
    duration_seconds    INTEGER NOT NULL DEFAULT 300, -- 5 minutes standard
    started_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    ends_at             TIMESTAMPTZ NOT NULL,
    winner_stream_id    UUID REFERENCES live_streams(id) ON DELETE SET NULL,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_live_battles_active ON live_battles(status, ends_at) WHERE status = 'active';

-- 3. Colonnes d'enrichissement sur payouts (Retrait Express vs Standard)
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'payouts' AND column_name = 'is_express'
    ) THEN
        ALTER TABLE payouts ADD COLUMN is_express BOOLEAN NOT NULL DEFAULT FALSE;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'payouts' AND column_name = 'fee_amount'
    ) THEN
        ALTER TABLE payouts ADD COLUMN fee_amount DECIMAL(15,2) NOT NULL DEFAULT 0.00;
    END IF;
END $$;

