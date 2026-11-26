-- ============================================================
-- ZOVA — Migration 017 : Consolidation schéma & enums manquants
-- Idempotente (sûre à ré-exécuter)
-- ============================================================

-- 1. Valeur 'sale' manquante dans l'enum txn_type (filtre wallet_screen)
ALTER TYPE txn_type ADD VALUE IF NOT EXISTS 'sale';
ALTER TYPE txn_type ADD VALUE IF NOT EXISTS 'platform_fee';
ALTER TYPE txn_type ADD VALUE IF NOT EXISTS 'escrow_release';
ALTER TYPE txn_type ADD VALUE IF NOT EXISTS 'watch_reward';
ALTER TYPE txn_type ADD VALUE IF NOT EXISTS 'spin_reward';
ALTER TYPE txn_type ADD VALUE IF NOT EXISTS 'ambassador_bonus';
ALTER TYPE txn_type ADD VALUE IF NOT EXISTS 'subscription';

-- 2. Colonne duration_seconds sur videos (watch-reward)
ALTER TABLE videos ADD COLUMN IF NOT EXISTS duration_seconds INTEGER DEFAULT 60;

-- 3. Tables gamification (user_streaks, daily_reward_logs, wheel_spins)
CREATE TABLE IF NOT EXISTS user_streaks (
  user_id          UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  current_streak   INT NOT NULL DEFAULT 0 CHECK (current_streak >= 0),
  max_streak       INT NOT NULL DEFAULT 0 CHECK (max_streak >= 0),
  last_claim_date  DATE,
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS daily_reward_logs (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  streak_count  INT NOT NULL CHECK (streak_count > 0),
  coins_awarded INT NOT NULL CHECK (coins_awarded >= 0),
  claimed_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_daily_rewards_user ON daily_reward_logs(user_id);

CREATE TABLE IF NOT EXISTS wheel_spins (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  prize_type   VARCHAR(50) NOT NULL,
  prize_amount INT NOT NULL DEFAULT 0,
  spun_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_wheel_spins_user ON wheel_spins(user_id);

-- 4. Abonnement Vendeur Certifié Or
CREATE TABLE IF NOT EXISTS seller_subscriptions (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id       UUID NOT NULL REFERENCES users(id) UNIQUE,
  plan            VARCHAR(20) NOT NULL DEFAULT 'gold' CHECK (plan IN ('gold')),
  price_fcfa      NUMERIC(12,2) NOT NULL DEFAULT 9900,
  started_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  next_billing_at TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '30 days'),
  status          VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active','cancelled','expired')),
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE users ADD COLUMN IF NOT EXISTS is_verified_seller BOOLEAN NOT NULL DEFAULT FALSE;
CREATE INDEX IF NOT EXISTS idx_seller_subscriptions_seller ON seller_subscriptions(seller_id);

