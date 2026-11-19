-- ============================================================
-- ZOVA — Migration 005 : Bibliothèque musicale
-- ============================================================

CREATE TABLE IF NOT EXISTS music_tracks (
  id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  title        VARCHAR(150) NOT NULL,
  artist       VARCHAR(150),
  url          TEXT NOT NULL,            -- URL Cloudinary du fichier audio
  cover_url    TEXT,                     -- pochette affichée dans le picker
  duration_ms  INTEGER NOT NULL,
  category     VARCHAR(30),              -- 'trending', 'chill', 'afro', etc.
  is_active    BOOLEAN NOT NULL DEFAULT TRUE,
  usage_count  INTEGER NOT NULL DEFAULT 0,  -- popularité, pour trier/mettre en avant
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_music_tracks_active   ON music_tracks(is_active);
CREATE INDEX IF NOT EXISTS idx_music_tracks_category ON music_tracks(category);
CREATE INDEX IF NOT EXISTS idx_music_tracks_usage     ON music_tracks(usage_count DESC);

DROP TRIGGER IF EXISTS trg_music_tracks_updated_at ON music_tracks;
CREATE TRIGGER trg_music_tracks_updated_at
  BEFORE UPDATE ON music_tracks
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- Lien piste utilisée -> vidéo (optionnel mais utile pour stats + affichage "musique utilisée")
ALTER TABLE videos ADD COLUMN IF NOT EXISTS music_track_id UUID REFERENCES music_tracks(id) ON DELETE SET NULL;
CREATE INDEX IF NOT EXISTS idx_videos_music_track ON videos(music_track_id);
