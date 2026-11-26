-- Achat groupé viral
CREATE TABLE IF NOT EXISTS group_deals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id UUID NOT NULL REFERENCES products(id),
  seller_id UUID NOT NULL REFERENCES users(id),
  original_price NUMERIC(12,2) NOT NULL,
  price_2 NUMERIC(12,2) NOT NULL,   -- prix si 2 participants
  price_3plus NUMERIC(12,2) NOT NULL, -- prix si 3+ participants
  min_participants INT NOT NULL DEFAULT 2,
  max_participants INT NOT NULL DEFAULT 10,
  expires_at TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '24 hours'),
  status VARCHAR(20) NOT NULL DEFAULT 'open' CHECK (status IN ('open','completed','expired','cancelled')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS group_deal_participants (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  deal_id UUID NOT NULL REFERENCES group_deals(id),
  user_id UUID NOT NULL REFERENCES users(id),
  amount_paid NUMERIC(12,2),
  joined_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(deal_id, user_id)
);

-- Super-Chat Live
CREATE TABLE IF NOT EXISTS live_super_chats (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  live_id UUID NOT NULL REFERENCES live_sessions(id),
  sender_id UUID NOT NULL REFERENCES users(id),
  host_id UUID NOT NULL REFERENCES users(id),
  message TEXT NOT NULL,
  coin_amount INT NOT NULL CHECK (coin_amount > 0),
  platform_share NUMERIC(12,2) NOT NULL,  -- 30% platform
  host_share NUMERIC(12,2) NOT NULL,      -- 70% host
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Vendeur Certifié Or
CREATE TABLE IF NOT EXISTS seller_subscriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id UUID NOT NULL REFERENCES users(id) UNIQUE,
  plan VARCHAR(20) NOT NULL DEFAULT 'gold' CHECK (plan IN ('gold')),
  price_fcfa NUMERIC(12,2) NOT NULL DEFAULT 9900,
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  next_billing_at TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '30 days'),
  status VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active','cancelled','expired')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE users ADD COLUMN IF NOT EXISTS is_verified_seller BOOLEAN NOT NULL DEFAULT FALSE;

CREATE INDEX IF NOT EXISTS idx_group_deals_product ON group_deals(product_id);
CREATE INDEX IF NOT EXISTS idx_group_deals_status ON group_deals(status);
CREATE INDEX IF NOT EXISTS idx_live_super_chats_live ON live_super_chats(live_id);
CREATE INDEX IF NOT EXISTS idx_seller_subscriptions_seller ON seller_subscriptions(seller_id);
