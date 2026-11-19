-- ============================================================
-- ZOVA — Migration 007 : Jeton QR pour remise en main propre (escrow P2P)
-- ============================================================

ALTER TABLE escrow_holds ADD COLUMN IF NOT EXISTS qr_token VARCHAR(64) UNIQUE;
ALTER TABLE escrow_holds ADD COLUMN IF NOT EXISTS qr_token_expires_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS idx_escrow_holds_qr_token ON escrow_holds(qr_token) WHERE qr_token IS NOT NULL;
