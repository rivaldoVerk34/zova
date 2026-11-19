-- ============================================================
-- ZOVA — Migration 004 : Paiements
-- ============================================================

CREATE TABLE IF NOT EXISTS payments (
  id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id     UUID NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
  provider     VARCHAR(20) NOT NULL CHECK (provider IN ('fedapay', 'cinetpay')),
  method       VARCHAR(30),              -- 'mtn_open', 'moov', 'card', etc.
  status       VARCHAR(20) NOT NULL DEFAULT 'pending'
                 CHECK (status IN ('pending', 'approved', 'declined', 'cancelled', 'refunded')),
  amount       NUMERIC(12, 2) NOT NULL,
  currency     VARCHAR(5) NOT NULL DEFAULT 'XOF',
  reference    VARCHAR(255),             -- ID transaction chez le provider
  checkout_url TEXT,                     -- URL de paiement renvoyée par le provider
  webhook_data JSONB,                    -- données brutes du webhook
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_payments_order     ON payments(order_id);
CREATE INDEX IF NOT EXISTS idx_payments_reference ON payments(reference);
CREATE INDEX IF NOT EXISTS idx_payments_status    ON payments(status);

DROP TRIGGER IF EXISTS trg_payments_updated_at ON payments;
CREATE TRIGGER trg_payments_updated_at
  BEFORE UPDATE ON payments
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();