-- 020 : codes promo robustes

-- Code plateforme possible (seller_id NULL) et financement explicite
ALTER TABLE coupons ALTER COLUMN seller_id DROP NOT NULL;
ALTER TABLE coupons ADD COLUMN IF NOT EXISTS funded_by VARCHAR(10) NOT NULL DEFAULT 'seller'
  CHECK (funded_by IN ('seller', 'platform'));
ALTER TABLE coupons ADD COLUMN IF NOT EXISTS currency_code CHAR(3);
ALTER TABLE coupons ADD COLUMN IF NOT EXISTS max_discount_amount DECIMAL(12,2);
ALTER TABLE coupons ADD COLUMN IF NOT EXISTS max_uses_per_user INTEGER DEFAULT 1;
ALTER TABLE coupons ADD COLUMN IF NOT EXISTS first_order_only BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE coupons ADD COLUMN IF NOT EXISTS created_by UUID REFERENCES users(id);

-- Valeurs cohérentes, garanties par la base
ALTER TABLE coupons ADD CONSTRAINT coupons_type_check
  CHECK (discount_type IN ('percentage', 'fixed'));
ALTER TABLE coupons ADD CONSTRAINT coupons_value_check
  CHECK (discount_value > 0 AND (discount_type <> 'percentage' OR discount_value <= 100));
ALTER TABLE coupons ADD CONSTRAINT coupons_fixed_currency_check
  CHECK (discount_type <> 'fixed' OR currency_code IS NOT NULL);
ALTER TABLE coupons ADD CONSTRAINT coupons_usage_check
  CHECK (used_count >= 0 AND (max_uses IS NULL OR used_count <= max_uses));
ALTER TABLE coupons ADD CONSTRAINT coupons_per_user_check
  CHECK (max_uses_per_user IS NULL OR max_uses_per_user >= 1);

-- Un code actif est unique sur toute la plateforme (sinon la saisie est ambiguë)
DROP INDEX IF EXISTS coupons_code;
CREATE UNIQUE INDEX IF NOT EXISTS coupons_code_global ON coupons (UPPER(code)) WHERE is_active = TRUE;

-- Quel code a été utilisé sur quelle commande
ALTER TABLE orders ADD COLUMN IF NOT EXISTS coupon_id UUID REFERENCES coupons(id);
ALTER TABLE orders ADD COLUMN IF NOT EXISTS coupon_code VARCHAR(50);

CREATE TABLE IF NOT EXISTS coupon_redemptions (
  id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  coupon_id       UUID NOT NULL REFERENCES coupons(id) ON DELETE RESTRICT,
  user_id         UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  order_id        UUID NOT NULL UNIQUE REFERENCES orders(id) ON DELETE RESTRICT,
  discount_amount DECIMAL(12,2) NOT NULL CHECK (discount_amount >= 0),
  funded_by       VARCHAR(10) NOT NULL CHECK (funded_by IN ('seller', 'platform')),
  status          VARCHAR(12) NOT NULL DEFAULT 'applied' CHECK (status IN ('applied', 'released')),
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  released_at     TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS coupon_redemptions_user
  ON coupon_redemptions (coupon_id, user_id) WHERE status = 'applied';
