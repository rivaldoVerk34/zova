-- ============================================================
-- ZOVA — Migration 002: Ultra-Modern & Next-Gen Innovations
-- ============================================================

-- 1. Ajout de la valeur 'blitz' dans l'enum auction_status si elle n'existe pas
ALTER TYPE auction_status ADD VALUE IF NOT EXISTS 'blitz';

-- 2. Colonne is_blitz sur les enchères live
ALTER TABLE live_auctions 
ADD COLUMN IF NOT EXISTS is_blitz BOOLEAN NOT NULL DEFAULT FALSE,
ADD COLUMN IF NOT EXISTS duration_seconds INTEGER DEFAULT 60;

-- 3. Métadonnées 1-Swipe et AR sur les produits et paramètres
ALTER TABLE products 
ADD COLUMN IF NOT EXISTS ar_model_url TEXT,
ADD COLUMN IF NOT EXISTS 3d_preview_url TEXT;

ALTER TABLE user_settings 
ADD COLUMN IF NOT EXISTS one_click_enabled BOOLEAN NOT NULL DEFAULT TRUE;

-- 4. Table d'historique des gains Watch-to-Earn
CREATE TABLE IF NOT EXISTS watch_reward_logs (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    video_id        UUID NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
    coins_awarded   INTEGER NOT NULL DEFAULT 5,
    watch_pct       DECIMAL(5,2) NOT NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT watch_reward_unique_video UNIQUE(user_id, video_id)
);

CREATE INDEX IF NOT EXISTS watch_rewards_user ON watch_reward_logs(user_id, created_at DESC);

-- 5. RLS pour watch_reward_logs
ALTER TABLE watch_reward_logs ENABLE ROW LEVEL SECURITY;

DO $$ 
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies WHERE tablename = 'watch_reward_logs' AND policyname = 'watch_reward_own'
    ) THEN
        CREATE POLICY watch_reward_own ON watch_reward_logs 
        USING (user_id = current_setting('app.current_user_id', TRUE)::UUID);
    END IF;
END $$;
