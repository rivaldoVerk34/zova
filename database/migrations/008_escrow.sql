-- ============================================================
-- ZOVA — Migration 006 : Escrow (séquestre des fonds de commande)
-- ============================================================

CREATE TABLE IF NOT EXISTS escrow_holds (
  id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id      UUID NOT NULL UNIQUE REFERENCES orders(id) ON DELETE RESTRICT,
  seller_id     UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  buyer_id      UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  amount        NUMERIC(12, 2) NOT NULL,
  status        VARCHAR(20) NOT NULL DEFAULT 'held'
                  CHECK (status IN ('held', 'released', 'refunded', 'disputed')),
  released_at   TIMESTAMPTZ,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_escrow_holds_order  ON escrow_holds(order_id);
CREATE INDEX IF NOT EXISTS idx_escrow_holds_seller ON escrow_holds(seller_id);
CREATE INDEX IF NOT EXISTS idx_escrow_holds_status ON escrow_holds(status);

DROP TRIGGER IF EXISTS trg_escrow_holds_updated_at ON escrow_holds;
CREATE TRIGGER trg_escrow_holds_updated_at
  BEFORE UPDATE ON escrow_holds
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();
