-- ============================================================
-- ZOVA — Migration 008 : Logs de récompense de visionnage
-- ============================================================

CREATE TABLE IF NOT EXISTS watch_reward_logs (
  id             UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id        UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  video_id       UUID NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
  coins_awarded  INTEGER NOT NULL,
  watch_pct      NUMERIC(5, 2),
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, video_id)
);

CREATE INDEX IF NOT EXISTS idx_watch_reward_logs_user  ON watch_reward_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_watch_reward_logs_video ON watch_reward_logs(video_id);
