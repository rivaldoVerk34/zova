-- ============================================================
-- ZOVA — Migration 009 : Gamification & Daily Rewards Streak
-- ============================================================

CREATE TABLE IF NOT EXISTS user_streaks (
  user_id          UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  current_streak   INT NOT NULL DEFAULT 0 CHECK (current_streak >= 0),
  max_streak       INT NOT NULL DEFAULT 0 CHECK (max_streak >= 0),
  last_claim_date  DATE,
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS daily_reward_logs (
  id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  streak_count  INT NOT NULL CHECK (streak_count > 0),
  coins_awarded INT NOT NULL CHECK (coins_awarded >= 0),
  claimed_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_daily_rewards_user ON daily_reward_logs(user_id);

CREATE TABLE IF NOT EXISTS wheel_spins (
  id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id      UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  prize_type   VARCHAR(50) NOT NULL,
  prize_amount INT NOT NULL DEFAULT 0,
  spun_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_wheel_spins_user ON wheel_spins(user_id);
