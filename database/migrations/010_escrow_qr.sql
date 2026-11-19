-- ============================================================
-- ZOVA — Migration 010 : Séquestre Escrow P2P QR Code
-- ============================================================

-- Table des logs de vérification de livraison Escrow par QR Code
CREATE TABLE IF NOT EXISTS escrow_qr_logs (
  id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  escrow_id    UUID NOT NULL REFERENCES escrow_holds(id) ON DELETE CASCADE,
  seller_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  buyer_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  qr_token     VARCHAR(255) NOT NULL UNIQUE,
  status       VARCHAR(20) NOT NULL DEFAULT 'generated'
                 CHECK (status IN ('generated', 'verified', 'cancelled')),
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  verified_at  TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_escrow_qr_escrow ON escrow_qr_logs(escrow_id);
CREATE INDEX IF NOT EXISTS idx_escrow_qr_token  ON escrow_qr_logs(qr_token);
