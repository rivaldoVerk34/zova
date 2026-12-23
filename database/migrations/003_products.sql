-- ============================================================
-- ZOVA — Migration 001 : Produits
-- ============================================================

-- Extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ------------------------------------------------------------
-- Catégories (arbre auto-référentiel)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS categories (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name       VARCHAR(100) NOT NULL,
  slug       VARCHAR(120) NOT NULL UNIQUE,
  parent_id  UUID REFERENCES categories(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Quelques catégories de démarrage
INSERT INTO categories (name, slug) VALUES
  ('Mode', 'mode'),
  ('Électronique', 'electronique'),
  ('Beauté', 'beaute'),
  ('Maison', 'maison')
ON CONFLICT (slug) DO NOTHING;

-- ------------------------------------------------------------
-- Produits
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS products (
  id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  seller_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  category_id  UUID REFERENCES categories(id) ON DELETE SET NULL,
  name         VARCHAR(255) NOT NULL,
  description  TEXT,
  base_price   NUMERIC(12, 2) NOT NULL CHECK (base_price >= 0),
  status       VARCHAR(20) NOT NULL DEFAULT 'draft'
                 CHECK (status IN ('draft', 'active', 'paused', 'deleted')),
  tags         TEXT[] DEFAULT '{}',
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_products_seller   ON products(seller_id);
CREATE INDEX IF NOT EXISTS idx_products_category ON products(category_id);
ALTER TABLE products ADD COLUMN IF NOT EXISTS status VARCHAR(20) NOT NULL DEFAULT 'active'
  CHECK (status IN ('draft', 'active', 'paused', 'deleted'));
CREATE INDEX IF NOT EXISTS idx_products_status   ON products(status);

-- ------------------------------------------------------------
-- Variantes (taille, couleur, stock, prix spécifique)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS product_variants (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  sku        VARCHAR(100) UNIQUE,
  size       VARCHAR(50),
  color      VARCHAR(50),
  price      NUMERIC(12, 2) CHECK (price >= 0),  -- NULL = hérite de base_price
  stock      INT NOT NULL DEFAULT 0 CHECK (stock >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_variants_product ON product_variants(product_id);

-- ------------------------------------------------------------
-- Images produits (stockées sur Cloudinary)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS product_images (
  id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  product_id   UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  url          TEXT NOT NULL,
  cloudinary_id TEXT,
  is_primary   BOOLEAN NOT NULL DEFAULT FALSE,
  position     SMALLINT NOT NULL DEFAULT 0,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_images_product ON product_images(product_id);

-- Garantit une seule image primaire par produit
CREATE UNIQUE INDEX IF NOT EXISTS idx_images_primary
  ON product_images(product_id)
  WHERE is_primary = TRUE;

-- ------------------------------------------------------------
-- Trigger : updated_at automatique sur products
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_products_updated_at ON products;
CREATE TRIGGER trg_products_updated_at
  BEFORE UPDATE ON products
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();
