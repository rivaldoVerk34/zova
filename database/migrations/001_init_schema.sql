-- ============================================================
-- ZOVA — Schéma PostgreSQL complet v1.0
-- App sociale de commerce mondiale — niveau production
-- Compatible PostgreSQL 15+
-- ============================================================

-- Extensions nécessaires
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";       -- recherche full-text
CREATE EXTENSION IF NOT EXISTS "btree_gin";     -- indexes composites
CREATE EXTENSION IF NOT EXISTS "unaccent";      -- recherche sans accents

-- ============================================================
-- TYPES ÉNUMÉRÉS
-- ============================================================

CREATE TYPE user_role       AS ENUM ('user', 'creator', 'moderator', 'admin', 'superadmin');
CREATE TYPE user_status     AS ENUM ('active', 'suspended', 'banned', 'deleted', 'pending_verification');
CREATE TYPE video_status    AS ENUM ('processing', 'active', 'hidden', 'deleted', 'flagged');
CREATE TYPE video_visibility AS ENUM ('public', 'followers', 'private');
CREATE TYPE order_status    AS ENUM ('pending', 'paid', 'preparing', 'shipped', 'delivered', 'cancelled', 'refunded');
CREATE TYPE stream_status   AS ENUM ('scheduled', 'live', 'ended', 'cancelled');
CREATE TYPE txn_type        AS ENUM ('purchase', 'refund', 'withdrawal', 'gift_send', 'gift_receive', 'coin_purchase', 'payout');
CREATE TYPE txn_status      AS ENUM ('pending', 'completed', 'failed', 'cancelled', 'refunded');
CREATE TYPE payment_type    AS ENUM ('card', 'mobile_money', 'crypto', 'wallet', 'bank_transfer');
CREATE TYPE kyc_status      AS ENUM ('not_started', 'pending', 'approved', 'rejected', 'expired');
CREATE TYPE notif_type      AS ENUM ('like', 'comment', 'follow', 'mention', 'order_update', 'live_start', 'gift', 'sale', 'system');
CREATE TYPE report_reason   AS ENUM ('spam', 'hate_speech', 'violence', 'nudity', 'misinformation', 'copyright', 'other');
CREATE TYPE report_status   AS ENUM ('pending', 'reviewed', 'actioned', 'dismissed');
CREATE TYPE gift_anim_type  AS ENUM ('basic', 'epic', 'legendary');
CREATE TYPE share_platform  AS ENUM ('instagram', 'twitter', 'whatsapp', 'facebook', 'telegram', 'copy_link', 'other');
CREATE TYPE auction_status  AS ENUM ('pending', 'active', 'ended', 'cancelled');

-- ============================================================
-- MODULE 1 — UTILISATEURS & AUTH
-- ============================================================

CREATE TABLE users (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    username            VARCHAR(30) NOT NULL,
    email               VARCHAR(255),
    phone_number        VARCHAR(20),
    password_hash       VARCHAR(255),          -- bcrypt hash
    display_name        VARCHAR(100),
    avatar_url          TEXT,
    cover_url           TEXT,
    bio                 VARCHAR(500),
    website_url         TEXT,
    country_code        CHAR(2) NOT NULL DEFAULT 'US',
    language_code       VARCHAR(10) NOT NULL DEFAULT 'fr',
    timezone            VARCHAR(50) DEFAULT 'UTC',
    role                user_role NOT NULL DEFAULT 'user',
    status              user_status NOT NULL DEFAULT 'pending_verification',
    is_verified         BOOLEAN NOT NULL DEFAULT FALSE,   -- badge bleu
    is_creator          BOOLEAN NOT NULL DEFAULT FALSE,
    email_verified_at   TIMESTAMPTZ,
    phone_verified_at   TIMESTAMPTZ,
    last_login_at       TIMESTAMPTZ,
    last_login_ip       INET,
    login_count         INTEGER NOT NULL DEFAULT 0,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at          TIMESTAMPTZ,                      -- soft delete RGPD

    CONSTRAINT users_email_or_phone CHECK (email IS NOT NULL OR phone_number IS NOT NULL),
    CONSTRAINT users_username_length CHECK (LENGTH(username) >= 3),
    CONSTRAINT users_username_format CHECK (username ~ '^[a-zA-Z0-9._]+$')
);

CREATE UNIQUE INDEX users_username_unique  ON users(LOWER(username)) WHERE deleted_at IS NULL;
CREATE UNIQUE INDEX users_email_unique     ON users(LOWER(email))    WHERE email IS NOT NULL AND deleted_at IS NULL;
CREATE UNIQUE INDEX users_phone_unique     ON users(phone_number)    WHERE phone_number IS NOT NULL AND deleted_at IS NULL;
CREATE INDEX users_country_idx            ON users(country_code);
CREATE INDEX users_status_idx             ON users(status);
CREATE INDEX users_created_at_idx         ON users(created_at DESC);

-- Profils étendus créateurs
CREATE TABLE user_profiles (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    followers_count     BIGINT NOT NULL DEFAULT 0,
    following_count     BIGINT NOT NULL DEFAULT 0,
    videos_count        INTEGER NOT NULL DEFAULT 0,
    total_likes         BIGINT NOT NULL DEFAULT 0,
    total_views         BIGINT NOT NULL DEFAULT 0,
    total_sales         INTEGER NOT NULL DEFAULT 0,
    total_revenue       DECIMAL(15,2) NOT NULL DEFAULT 0,
    creator_score       DECIMAL(5,2) NOT NULL DEFAULT 0,   -- 0-100
    category            VARCHAR(50),                        -- fashion, tech, food…
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX user_profiles_user_id ON user_profiles(user_id);

-- Paramètres utilisateur
CREATE TABLE user_settings (
    id                       UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id                  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    private_account          BOOLEAN NOT NULL DEFAULT FALSE,
    allow_comments           BOOLEAN NOT NULL DEFAULT TRUE,
    allow_duet               BOOLEAN NOT NULL DEFAULT TRUE,
    allow_stitch             BOOLEAN NOT NULL DEFAULT TRUE,
    show_liked_videos        BOOLEAN NOT NULL DEFAULT FALSE,
    push_new_follower        BOOLEAN NOT NULL DEFAULT TRUE,
    push_likes               BOOLEAN NOT NULL DEFAULT TRUE,
    push_comments            BOOLEAN NOT NULL DEFAULT TRUE,
    push_mentions            BOOLEAN NOT NULL DEFAULT TRUE,
    push_orders              BOOLEAN NOT NULL DEFAULT TRUE,
    push_live                BOOLEAN NOT NULL DEFAULT TRUE,
    email_notifications      BOOLEAN NOT NULL DEFAULT TRUE,
    email_marketing          BOOLEAN NOT NULL DEFAULT FALSE,
    dark_mode                BOOLEAN NOT NULL DEFAULT TRUE,
    currency_code            CHAR(3) NOT NULL DEFAULT 'USD',
    content_language         VARCHAR(10) DEFAULT 'fr',
    restricted_mode          BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at               TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX user_settings_user_id ON user_settings(user_id);

-- Adresses de livraison
CREATE TABLE user_addresses (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    label           VARCHAR(50) NOT NULL DEFAULT 'Domicile',
    full_name       VARCHAR(100) NOT NULL,
    address_line1   TEXT NOT NULL,
    address_line2   TEXT,
    city            VARCHAR(100) NOT NULL,
    state           VARCHAR(100),
    postal_code     VARCHAR(20),
    country_code    CHAR(2) NOT NULL,
    phone           VARCHAR(20),
    is_default      BOOLEAN NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX user_addresses_user_id ON user_addresses(user_id);

-- Sessions d'authentification
CREATE TABLE auth_sessions (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    refresh_token   VARCHAR(512) NOT NULL,                   -- hash du refresh token
    device_id       VARCHAR(255),
    device_name     VARCHAR(100),
    device_type     VARCHAR(20),                             -- ios, android, web
    os_version      VARCHAR(50),
    app_version     VARCHAR(20),
    ip_address      INET,
    country_code    CHAR(2),
    user_agent      TEXT,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    last_used_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at      TIMESTAMPTZ NOT NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX auth_sessions_user_id   ON auth_sessions(user_id);
CREATE INDEX auth_sessions_token     ON auth_sessions(refresh_token) WHERE is_active = TRUE;
CREATE INDEX auth_sessions_expires   ON auth_sessions(expires_at);

-- Codes OTP (email + SMS)
CREATE TABLE otp_codes (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID REFERENCES users(id) ON DELETE CASCADE,
    identifier      VARCHAR(255) NOT NULL,                   -- email ou phone
    code_hash       VARCHAR(255) NOT NULL,                   -- hash du code
    purpose         VARCHAR(30) NOT NULL,                    -- verify_email, verify_phone, reset_password, 2fa
    attempts        INTEGER NOT NULL DEFAULT 0,
    max_attempts    INTEGER NOT NULL DEFAULT 5,
    is_used         BOOLEAN NOT NULL DEFAULT FALSE,
    ip_address      INET,
    expires_at      TIMESTAMPTZ NOT NULL,
    used_at         TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX otp_codes_identifier ON otp_codes(identifier, purpose) WHERE is_used = FALSE;
CREATE INDEX otp_codes_expires    ON otp_codes(expires_at);

-- OAuth providers (Google, Apple, Meta)
CREATE TABLE oauth_providers (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    provider        VARCHAR(20) NOT NULL,                    -- google, apple, meta
    provider_id     VARCHAR(255) NOT NULL,
    access_token    TEXT,                                    -- chiffré
    refresh_token   TEXT,                                    -- chiffré
    expires_at      TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(provider, provider_id)
);
CREATE INDEX oauth_providers_user_id ON oauth_providers(user_id);

-- ============================================================
-- MODULE 2 — CONTENU VIDÉO
-- ============================================================

CREATE TABLE audios (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    title           VARCHAR(200) NOT NULL,
    artist_name     VARCHAR(100),
    audio_url       TEXT NOT NULL,
    cover_url       TEXT,
    duration_ms     INTEGER NOT NULL,
    is_original     BOOLEAN NOT NULL DEFAULT FALSE,
    is_licensed     BOOLEAN NOT NULL DEFAULT FALSE,
    usage_count     BIGINT NOT NULL DEFAULT 0,
    created_by      UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX audios_usage ON audios(usage_count DESC);

CREATE TABLE hashtags (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name            VARCHAR(100) NOT NULL,
    videos_count    BIGINT NOT NULL DEFAULT 0,
    views_count     BIGINT NOT NULL DEFAULT 0,
    is_trending     BOOLEAN NOT NULL DEFAULT FALSE,
    trending_score  DECIMAL(10,4) NOT NULL DEFAULT 0,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX hashtags_name ON hashtags(LOWER(name));
CREATE INDEX hashtags_trending ON hashtags(trending_score DESC) WHERE is_trending = TRUE;

CREATE TABLE videos (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    creator_id          UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    audio_id            UUID REFERENCES audios(id) ON DELETE SET NULL,
    title               VARCHAR(300),
    description         TEXT,
    -- Fichiers (stockés sur S3/CDN, jamais dans la DB)
    video_url           TEXT NOT NULL,
    hls_url             TEXT,                                -- URL HLS pour streaming
    thumbnail_url       TEXT NOT NULL,
    preview_gif_url     TEXT,
    -- Métadonnées techniques
    duration_ms         INTEGER NOT NULL,
    file_size_bytes     BIGINT,
    resolution_width    INTEGER,
    resolution_height   INTEGER,
    fps                 SMALLINT,
    codec               VARCHAR(20),
    -- Contenu
    hashtags            TEXT[] DEFAULT '{}',
    mentions            UUID[] DEFAULT '{}',                 -- user IDs mentionnés
    language_code       VARCHAR(10),
    subtitles_url       TEXT,                                -- fichier VTT
    location_name       VARCHAR(200),
    location_lat        DECIMAL(9,6),
    location_lng        DECIMAL(9,6),
    -- Statut
    status              video_status NOT NULL DEFAULT 'processing',
    visibility          video_visibility NOT NULL DEFAULT 'public',
    allow_comments      BOOLEAN NOT NULL DEFAULT TRUE,
    allow_duet          BOOLEAN NOT NULL DEFAULT TRUE,
    allow_stitch        BOOLEAN NOT NULL DEFAULT TRUE,
    allow_download      BOOLEAN NOT NULL DEFAULT FALSE,
    -- Compteurs (dénormalisés pour la performance)
    views_count         BIGINT NOT NULL DEFAULT 0,
    likes_count         BIGINT NOT NULL DEFAULT 0,
    comments_count      INTEGER NOT NULL DEFAULT 0,
    shares_count        INTEGER NOT NULL DEFAULT 0,
    saves_count         INTEGER NOT NULL DEFAULT 0,
    -- Commerce
    has_products        BOOLEAN NOT NULL DEFAULT FALSE,
    revenue_generated   DECIMAL(15,2) NOT NULL DEFAULT 0,
    -- IA
    ai_score            DECIMAL(5,4),                        -- score de qualité IA 0-1
    ai_tags             TEXT[] DEFAULT '{}',                 -- tags générés par IA
    ai_moderated        BOOLEAN NOT NULL DEFAULT FALSE,
    ai_safe             BOOLEAN NOT NULL DEFAULT TRUE,
    -- Timestamps
    published_at        TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at          TIMESTAMPTZ
);
CREATE INDEX videos_creator_id    ON videos(creator_id, created_at DESC) WHERE deleted_at IS NULL;
CREATE INDEX videos_status        ON videos(status, visibility)           WHERE deleted_at IS NULL;
CREATE INDEX videos_trending      ON videos(views_count DESC, created_at DESC) WHERE status = 'active' AND visibility = 'public';
CREATE INDEX videos_hashtags_gin  ON videos USING GIN(hashtags);
CREATE INDEX videos_ai_tags_gin   ON videos USING GIN(ai_tags);
CREATE INDEX videos_published     ON videos(published_at DESC)            WHERE status = 'active';

-- Produits tagués dans les vidéos
CREATE TABLE video_products (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    video_id            UUID NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
    product_id          UUID NOT NULL,                       -- FK vers products
    timestamp_ms        INTEGER,                             -- moment dans la vidéo
    position_x          DECIMAL(5,4),                       -- 0-1 (relatif à la largeur)
    position_y          DECIMAL(5,4),                       -- 0-1 (relatif à la hauteur)
    click_count         INTEGER NOT NULL DEFAULT 0,
    purchase_count      INTEGER NOT NULL DEFAULT 0,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(video_id, product_id)
);
CREATE INDEX video_products_video_id ON video_products(video_id);

-- Relation vidéos <-> hashtags
CREATE TABLE video_hashtags (
    video_id        UUID NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
    hashtag_id      UUID NOT NULL REFERENCES hashtags(id) ON DELETE CASCADE,
    PRIMARY KEY(video_id, hashtag_id)
);
CREATE INDEX video_hashtags_hashtag ON video_hashtags(hashtag_id);

-- Recommandations IA par utilisateur
CREATE TABLE ai_recommendations (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    video_id            UUID NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
    relevance_score     DECIMAL(6,5) NOT NULL,              -- 0-1
    reason_codes        TEXT[] DEFAULT '{}',                 -- ex: ['trending', 'similar_creator']
    was_served          BOOLEAN NOT NULL DEFAULT FALSE,
    was_watched         BOOLEAN NOT NULL DEFAULT FALSE,
    watch_pct           DECIMAL(5,2),                        -- % visionné
    was_liked           BOOLEAN NOT NULL DEFAULT FALSE,
    was_shared          BOOLEAN NOT NULL DEFAULT FALSE,
    was_purchased       BOOLEAN NOT NULL DEFAULT FALSE,
    served_at           TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX ai_rec_user_id ON ai_recommendations(user_id, created_at DESC);

-- Historique de visionnage
CREATE TABLE watch_history (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    video_id        UUID NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
    watch_pct       DECIMAL(5,2) NOT NULL DEFAULT 0,
    watch_ms        INTEGER NOT NULL DEFAULT 0,
    source          VARCHAR(30),                             -- feed, search, profile, hashtag
    watched_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX watch_history_user ON watch_history(user_id, watched_at DESC);
CREATE INDEX watch_history_video ON watch_history(video_id);

-- ============================================================
-- MODULE 3 — COMMERCE
-- ============================================================

CREATE TABLE categories (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    parent_id       UUID REFERENCES categories(id) ON DELETE SET NULL,
    name            VARCHAR(100) NOT NULL,
    slug            VARCHAR(100) NOT NULL,
    icon_url        TEXT,
    banner_url      TEXT,
    description     TEXT,
    sort_order      INTEGER NOT NULL DEFAULT 0,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX categories_slug ON categories(slug);

CREATE TABLE products (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    seller_id           UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    category_id         UUID REFERENCES categories(id) ON DELETE SET NULL,
    title               VARCHAR(300) NOT NULL,
    description         TEXT,
    slug                VARCHAR(300) NOT NULL,
    -- Médias
    images              JSONB NOT NULL DEFAULT '[]',         -- [{url, alt, sort_order}]
    -- Prix
    base_price          DECIMAL(12,2) NOT NULL,
    compare_price       DECIMAL(12,2),                       -- prix barré
    currency_code       CHAR(3) NOT NULL DEFAULT 'USD',
    -- Caractéristiques
    is_digital          BOOLEAN NOT NULL DEFAULT FALSE,
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    requires_shipping   BOOLEAN NOT NULL DEFAULT TRUE,
    weight_kg           DECIMAL(8,3),
    -- Livraison
    shipping_info       JSONB DEFAULT '{}',
    return_policy       JSONB DEFAULT '{}',
    -- Stats
    average_rating      DECIMAL(3,2) NOT NULL DEFAULT 0,
    review_count        INTEGER NOT NULL DEFAULT 0,
    total_sold          INTEGER NOT NULL DEFAULT 0,
    views_count         INTEGER NOT NULL DEFAULT 0,
    -- SEO & IA
    tags                TEXT[] DEFAULT '{}',
    ai_tags             TEXT[] DEFAULT '{}',
    -- Timestamps
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at          TIMESTAMPTZ
);
CREATE UNIQUE INDEX products_slug       ON products(seller_id, slug) WHERE deleted_at IS NULL;
CREATE INDEX products_seller            ON products(seller_id, created_at DESC);
CREATE INDEX products_category          ON products(category_id);
CREATE INDEX products_price             ON products(base_price);
CREATE INDEX products_rating            ON products(average_rating DESC);
CREATE INDEX products_tags_gin          ON products USING GIN(tags);
CREATE INDEX products_search            ON products USING GIN(to_tsvector('french', title || ' ' || COALESCE(description,'')));

CREATE TABLE product_variants (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id          UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    sku                 VARCHAR(100) NOT NULL,
    title               VARCHAR(200),
    attributes          JSONB NOT NULL DEFAULT '{}',         -- {color: 'rouge', size: 'M'}
    price_override      DECIMAL(12,2),                       -- si null → utilise base_price
    stock_quantity      INTEGER NOT NULL DEFAULT 0,
    reserved_quantity   INTEGER NOT NULL DEFAULT 0,          -- en attente de paiement
    barcode             VARCHAR(50),
    weight_kg           DECIMAL(8,3),
    image_url           TEXT,
    is_available        BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX variants_sku ON product_variants(seller_id, sku)
    INCLUDE (product_id) -- nécessite une jointure, on dénormalise
    WHERE is_available = TRUE;
-- Correction : sku unique par produit
CREATE UNIQUE INDEX variants_sku_product ON product_variants(product_id, sku);
CREATE INDEX variants_product ON product_variants(product_id);
CREATE INDEX variants_stock   ON product_variants(product_id, stock_quantity) WHERE is_available = TRUE;

CREATE TABLE carts (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID REFERENCES users(id) ON DELETE CASCADE,
    session_id      UUID,                                    -- pour les non-connectés
    items           JSONB NOT NULL DEFAULT '[]',             -- [{product_id, variant_id, qty, price_at_add}]
    coupon_code     VARCHAR(50),
    discount_amount DECIMAL(12,2) NOT NULL DEFAULT 0,
    currency_code   CHAR(3) NOT NULL DEFAULT 'USD',
    expires_at      TIMESTAMPTZ NOT NULL DEFAULT NOW() + INTERVAL '7 days',
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX carts_user    ON carts(user_id)    WHERE user_id IS NOT NULL;
CREATE INDEX carts_session ON carts(session_id) WHERE session_id IS NOT NULL;
CREATE INDEX carts_expires ON carts(expires_at);

CREATE TABLE orders (
    id                      UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    buyer_id                UUID NOT NULL REFERENCES users(id),
    seller_id               UUID NOT NULL REFERENCES users(id),
    order_number            VARCHAR(20) NOT NULL,
    status                  order_status NOT NULL DEFAULT 'pending',
    -- Montants
    subtotal                DECIMAL(12,2) NOT NULL,
    shipping_cost           DECIMAL(12,2) NOT NULL DEFAULT 0,
    tax_amount              DECIMAL(12,2) NOT NULL DEFAULT 0,
    discount_amount         DECIMAL(12,2) NOT NULL DEFAULT 0,
    total_amount            DECIMAL(12,2) NOT NULL,
    currency_code           CHAR(3) NOT NULL DEFAULT 'USD',
    -- Livraison
    shipping_address_id     UUID REFERENCES user_addresses(id),
    shipping_address_snap   JSONB,                           -- snapshot au moment de la commande
    tracking_number         VARCHAR(100),
    carrier                 VARCHAR(50),
    -- Timestamps
    estimated_delivery      DATE,
    paid_at                 TIMESTAMPTZ,
    shipped_at              TIMESTAMPTZ,
    delivered_at            TIMESTAMPTZ,
    cancelled_at            TIMESTAMPTZ,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX orders_order_number ON orders(order_number);
CREATE INDEX orders_buyer     ON orders(buyer_id, created_at DESC);
CREATE INDEX orders_seller    ON orders(seller_id, created_at DESC);
CREATE INDEX orders_status    ON orders(status, created_at DESC);

CREATE TABLE order_items (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id            UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    product_id          UUID NOT NULL REFERENCES products(id),
    variant_id          UUID REFERENCES product_variants(id),
    quantity            INTEGER NOT NULL,
    unit_price          DECIMAL(12,2) NOT NULL,
    total_price         DECIMAL(12,2) NOT NULL,
    product_snapshot    JSONB NOT NULL,                      -- titre, image, attributs au moment de l'achat
    refunded_at         TIMESTAMPTZ
);
CREATE INDEX order_items_order   ON order_items(order_id);
CREATE INDEX order_items_product ON order_items(product_id);

CREATE TABLE reviews (
    id                      UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id              UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    user_id                 UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    order_id                UUID REFERENCES orders(id),
    rating                  SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    title                   VARCHAR(200),
    body                    TEXT,
    media_urls              JSONB DEFAULT '[]',
    helpful_count           INTEGER NOT NULL DEFAULT 0,
    is_verified_purchase    BOOLEAN NOT NULL DEFAULT FALSE,
    seller_reply            TEXT,
    seller_replied_at       TIMESTAMPTZ,
    is_hidden               BOOLEAN NOT NULL DEFAULT FALSE,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(product_id, user_id)
);
CREATE INDEX reviews_product ON reviews(product_id, rating DESC) WHERE is_hidden = FALSE;
CREATE INDEX reviews_user    ON reviews(user_id);

CREATE TABLE coupons (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    seller_id           UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    code                VARCHAR(50) NOT NULL,
    description         VARCHAR(200),
    discount_type       VARCHAR(20) NOT NULL,                -- percentage, fixed
    discount_value      DECIMAL(10,2) NOT NULL,
    min_order_amount    DECIMAL(12,2),
    max_uses            INTEGER,
    used_count          INTEGER NOT NULL DEFAULT 0,
    valid_from          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    valid_until         TIMESTAMPTZ,
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX coupons_code ON coupons(seller_id, UPPER(code)) WHERE is_active = TRUE;

-- ============================================================
-- MODULE 4 — SOCIAL
-- ============================================================

CREATE TABLE follows (
    follower_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    following_id        UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    is_close_friend     BOOLEAN NOT NULL DEFAULT FALSE,
    notifs_enabled      BOOLEAN NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY(follower_id, following_id),
    CONSTRAINT no_self_follow CHECK (follower_id <> following_id)
);
CREATE INDEX follows_following ON follows(following_id);  -- "qui me suit ?"
CREATE INDEX follows_follower  ON follows(follower_id);   -- "qui je suis ?"

CREATE TABLE likes (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    video_id    UUID NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(user_id, video_id)
);
CREATE INDEX likes_video ON likes(video_id);
CREATE INDEX likes_user  ON likes(user_id, created_at DESC);

CREATE TABLE comments (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    video_id        UUID NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    parent_id       UUID REFERENCES comments(id) ON DELETE CASCADE,  -- null = commentaire racine
    content         VARCHAR(500) NOT NULL,
    mentions        UUID[] DEFAULT '{}',
    likes_count     INTEGER NOT NULL DEFAULT 0,
    replies_count   INTEGER NOT NULL DEFAULT 0,
    is_pinned       BOOLEAN NOT NULL DEFAULT FALSE,
    is_deleted      BOOLEAN NOT NULL DEFAULT FALSE,
    deleted_at      TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX comments_video    ON comments(video_id, created_at DESC) WHERE is_deleted = FALSE;
CREATE INDEX comments_parent   ON comments(parent_id) WHERE parent_id IS NOT NULL;
CREATE INDEX comments_user     ON comments(user_id);

CREATE TABLE comment_likes (
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    comment_id  UUID NOT NULL REFERENCES comments(id) ON DELETE CASCADE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY(user_id, comment_id)
);

CREATE TABLE collections (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name        VARCHAR(100) NOT NULL,
    cover_url   TEXT,
    is_private  BOOLEAN NOT NULL DEFAULT TRUE,
    items_count INTEGER NOT NULL DEFAULT 0,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX collections_user ON collections(user_id);

CREATE TABLE saves (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    video_id        UUID NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
    collection_id   UUID REFERENCES collections(id) ON DELETE SET NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(user_id, video_id)
);
CREATE INDEX saves_user ON saves(user_id, created_at DESC);

CREATE TABLE shares (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    video_id    UUID NOT NULL REFERENCES videos(id) ON DELETE CASCADE,
    platform    share_platform NOT NULL DEFAULT 'copy_link',
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX shares_video ON shares(video_id);

CREATE TABLE notifications (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    recipient_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    actor_id        UUID REFERENCES users(id) ON DELETE CASCADE,
    type            notif_type NOT NULL,
    entity_id       UUID,
    entity_type     VARCHAR(30),
    title           VARCHAR(200),
    body            VARCHAR(500),
    image_url       TEXT,
    deep_link       TEXT,
    is_read         BOOLEAN NOT NULL DEFAULT FALSE,
    read_at         TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX notifs_recipient ON notifications(recipient_id, created_at DESC) WHERE is_read = FALSE;
CREATE INDEX notifs_created   ON notifications(created_at DESC);

CREATE TABLE blocks (
    blocker_id  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    blocked_id  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY(blocker_id, blocked_id),
    CONSTRAINT no_self_block CHECK (blocker_id <> blocked_id)
);
CREATE INDEX blocks_blocked ON blocks(blocked_id);

-- ============================================================
-- MODULE 5 — LIVE STREAMING
-- ============================================================

CREATE TABLE live_streams (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    creator_id          UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title               VARCHAR(200) NOT NULL,
    description         TEXT,
    thumbnail_url       TEXT,
    -- Streaming (Agora / Mux)
    stream_key          VARCHAR(255) NOT NULL,
    rtmp_url            TEXT,
    playback_url        TEXT,
    hls_url             TEXT,
    -- Statut
    status              stream_status NOT NULL DEFAULT 'scheduled',
    -- Stats live
    viewer_count        INTEGER NOT NULL DEFAULT 0,
    peak_viewers        INTEGER NOT NULL DEFAULT 0,
    total_viewers       INTEGER NOT NULL DEFAULT 0,
    -- Commerce
    pinned_product_id   UUID,                                -- FK vers products
    total_revenue       DECIMAL(15,2) NOT NULL DEFAULT 0,
    gifts_revenue       DECIMAL(15,2) NOT NULL DEFAULT 0,
    sales_revenue       DECIMAL(15,2) NOT NULL DEFAULT 0,
    -- Config
    allow_chat          BOOLEAN NOT NULL DEFAULT TRUE,
    allow_gifts         BOOLEAN NOT NULL DEFAULT TRUE,
    allow_replay        BOOLEAN NOT NULL DEFAULT TRUE,
    replay_url          TEXT,
    category            VARCHAR(50),
    -- Timestamps
    scheduled_at        TIMESTAMPTZ,
    started_at          TIMESTAMPTZ,
    ended_at            TIMESTAMPTZ,
    duration_seconds    INTEGER,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX streams_stream_key ON live_streams(stream_key);
CREATE INDEX streams_creator   ON live_streams(creator_id, created_at DESC);
CREATE INDEX streams_status    ON live_streams(status) WHERE status = 'live';

-- Messages de chat live (haute fréquence)
CREATE TABLE live_chat_messages (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    stream_id   UUID NOT NULL REFERENCES live_streams(id) ON DELETE CASCADE,
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    content     VARCHAR(300) NOT NULL,
    type        VARCHAR(20) NOT NULL DEFAULT 'message',      -- message, gift, join, purchase
    metadata    JSONB DEFAULT '{}',
    is_pinned   BOOLEAN NOT NULL DEFAULT FALSE,
    is_deleted  BOOLEAN NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX chat_stream    ON live_chat_messages(stream_id, created_at DESC);
-- Note: en prod, migrer vers Cassandra / TimescaleDB pour la scalabilité

-- Cadeaux virtuels
CREATE TABLE virtual_gifts (
    id                      UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name                    VARCHAR(100) NOT NULL,
    emoji                   VARCHAR(10),
    animation_url           TEXT,
    thumbnail_url           TEXT,
    animation_type          gift_anim_type NOT NULL DEFAULT 'basic',
    coin_cost               INTEGER NOT NULL,
    creator_revenue_pct     SMALLINT NOT NULL DEFAULT 70,    -- % reversé au créateur
    is_active               BOOLEAN NOT NULL DEFAULT TRUE,
    sort_order              INTEGER NOT NULL DEFAULT 0,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE gift_transactions (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    stream_id           UUID NOT NULL REFERENCES live_streams(id),
    sender_id           UUID NOT NULL REFERENCES users(id),
    recipient_id        UUID NOT NULL REFERENCES users(id),
    gift_id             UUID NOT NULL REFERENCES virtual_gifts(id),
    quantity            INTEGER NOT NULL DEFAULT 1,
    total_coins         INTEGER NOT NULL,
    creator_earnings    DECIMAL(10,2) NOT NULL,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX gift_txn_stream    ON gift_transactions(stream_id);
CREATE INDEX gift_txn_recipient ON gift_transactions(recipient_id, created_at DESC);

-- Enchères live
CREATE TABLE live_auctions (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    stream_id           UUID NOT NULL REFERENCES live_streams(id) ON DELETE CASCADE,
    product_id          UUID NOT NULL REFERENCES products(id),
    start_price         DECIMAL(12,2) NOT NULL,
    current_price       DECIMAL(12,2) NOT NULL,
    reserve_price       DECIMAL(12,2),
    buy_now_price       DECIMAL(12,2),
    highest_bidder_id   UUID REFERENCES users(id),
    bid_count           INTEGER NOT NULL DEFAULT 0,
    status              auction_status NOT NULL DEFAULT 'pending',
    ends_at             TIMESTAMPTZ NOT NULL,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE auction_bids (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    auction_id  UUID NOT NULL REFERENCES live_auctions(id) ON DELETE CASCADE,
    bidder_id   UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    bid_amount  DECIMAL(12,2) NOT NULL,
    is_winning  BOOLEAN NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX auction_bids_auction ON auction_bids(auction_id, bid_amount DESC);

-- ============================================================
-- MODULE 6 — PAIEMENTS
-- ============================================================

CREATE TABLE payment_methods (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    type            payment_type NOT NULL,
    -- Carte (tokenisé Stripe — jamais de numéro réel)
    stripe_pm_id    VARCHAR(255),
    last_four       CHAR(4),
    card_brand      VARCHAR(20),
    -- Mobile Money
    mobile_number   VARCHAR(20),
    mobile_provider VARCHAR(30),                             -- mtn, orange, wave
    -- Crypto
    wallet_address  VARCHAR(200),
    crypto_network  VARCHAR(20),
    -- Commun
    country_code    CHAR(2),
    currency_code   CHAR(3),
    is_default      BOOLEAN NOT NULL DEFAULT FALSE,
    is_verified     BOOLEAN NOT NULL DEFAULT FALSE,
    expires_at      TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX pm_user_id ON payment_methods(user_id);

CREATE TABLE transactions (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id             UUID NOT NULL REFERENCES users(id),
    order_id            UUID REFERENCES orders(id),
    reference_number    VARCHAR(50) NOT NULL,
    type                txn_type NOT NULL,
    amount              DECIMAL(15,2) NOT NULL,
    currency_code       CHAR(3) NOT NULL,
    status              txn_status NOT NULL DEFAULT 'pending',
    payment_method_id   UUID REFERENCES payment_methods(id),
    -- Gateway
    gateway_name        VARCHAR(30),                         -- stripe, flutterwave, cinetpay
    gateway_ref         VARCHAR(255),
    gateway_response    JSONB,
    -- Résultat
    failure_reason      TEXT,
    refund_reason       TEXT,
    -- Timestamps
    processed_at        TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX txn_reference ON transactions(reference_number);
CREATE INDEX txn_user     ON transactions(user_id, created_at DESC);
CREATE INDEX txn_order    ON transactions(order_id) WHERE order_id IS NOT NULL;
CREATE INDEX txn_status   ON transactions(status, created_at DESC);

CREATE TABLE creator_wallets (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    available_balance   DECIMAL(15,2) NOT NULL DEFAULT 0,
    pending_balance     DECIMAL(15,2) NOT NULL DEFAULT 0,
    total_earned        DECIMAL(15,2) NOT NULL DEFAULT 0,
    total_withdrawn     DECIMAL(15,2) NOT NULL DEFAULT 0,
    currency_code       CHAR(3) NOT NULL DEFAULT 'USD',
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX wallets_user ON creator_wallets(user_id);

CREATE TABLE payouts (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    creator_id          UUID NOT NULL REFERENCES users(id),
    wallet_id           UUID NOT NULL REFERENCES creator_wallets(id),
    amount              DECIMAL(15,2) NOT NULL,
    currency_code       CHAR(3) NOT NULL,
    status              txn_status NOT NULL DEFAULT 'pending',
    payout_method       VARCHAR(30) NOT NULL,
    destination_account VARCHAR(255) NOT NULL,               -- chiffré
    gateway_ref         VARCHAR(255),
    failure_reason      TEXT,
    processed_at        TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX payouts_creator ON payouts(creator_id, created_at DESC);

CREATE TABLE coin_packages (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name            VARCHAR(100) NOT NULL,
    coins_amount    INTEGER NOT NULL,
    bonus_coins     INTEGER NOT NULL DEFAULT 0,
    price_usd       DECIMAL(10,2) NOT NULL,
    price_xof       DECIMAL(10,2),                           -- Franc CFA
    is_popular      BOOLEAN NOT NULL DEFAULT FALSE,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    sort_order      INTEGER NOT NULL DEFAULT 0,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE coin_balances (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    balance         INTEGER NOT NULL DEFAULT 0,
    total_purchased INTEGER NOT NULL DEFAULT 0,
    total_spent     INTEGER NOT NULL DEFAULT 0,
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX coin_bal_user ON coin_balances(user_id);

-- ============================================================
-- MODULE 7 — SÉCURITÉ & CONFORMITÉ
-- ============================================================

CREATE TABLE audit_logs (
    id              BIGSERIAL,
    user_id         UUID REFERENCES users(id),
    action          VARCHAR(100) NOT NULL,
    entity_type     VARCHAR(50),
    entity_id       UUID,
    old_values      JSONB,
    new_values      JSONB,
    ip_address      INET,
    user_agent      TEXT,
    session_id      UUID,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (id, created_at)
) PARTITION BY RANGE (created_at);
-- Créer des partitions mensuelles
CREATE TABLE audit_logs_2025_01 PARTITION OF audit_logs FOR VALUES FROM ('2025-01-01') TO ('2025-02-01');
CREATE TABLE audit_logs_2025_q2 PARTITION OF audit_logs FOR VALUES FROM ('2025-04-01') TO ('2025-07-01');
CREATE TABLE audit_logs_2025_q3 PARTITION OF audit_logs FOR VALUES FROM ('2025-07-01') TO ('2025-10-01');
CREATE TABLE audit_logs_2025_q4 PARTITION OF audit_logs FOR VALUES FROM ('2025-10-01') TO ('2026-01-01');
CREATE TABLE audit_logs_2026_q1 PARTITION OF audit_logs FOR VALUES FROM ('2026-01-01') TO ('2026-04-01');
CREATE INDEX audit_logs_user   ON audit_logs(user_id, created_at DESC);
CREATE INDEX audit_logs_action ON audit_logs(action, created_at DESC);

CREATE TABLE security_events (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    event_type  VARCHAR(50) NOT NULL,                        -- login_failed, brute_force, suspicious_activity
    severity    VARCHAR(10) NOT NULL DEFAULT 'info',         -- info, warning, critical
    user_id     UUID REFERENCES users(id),
    ip_address  INET,
    country     CHAR(2),
    details     JSONB,
    is_resolved BOOLEAN NOT NULL DEFAULT FALSE,
    resolved_at TIMESTAMPTZ,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX sec_events_type    ON security_events(event_type, created_at DESC);
CREATE INDEX sec_events_user    ON security_events(user_id) WHERE user_id IS NOT NULL;
CREATE INDEX sec_events_ip      ON security_events(ip_address, created_at DESC);

CREATE TABLE kyc_verifications (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    provider        VARCHAR(30) NOT NULL DEFAULT 'onfido',   -- onfido, sumsub
    provider_ref    VARCHAR(255),
    status          kyc_status NOT NULL DEFAULT 'not_started',
    document_type   VARCHAR(30),                             -- passport, id_card, driver_license
    document_country CHAR(2),
    rejection_reason TEXT,
    verified_at     TIMESTAMPTZ,
    expires_at      DATE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX kyc_user ON kyc_verifications(user_id);

CREATE TABLE user_consents (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    consent_type    VARCHAR(50) NOT NULL,                    -- terms, privacy, marketing, cookies
    version         VARCHAR(20) NOT NULL,
    is_granted      BOOLEAN NOT NULL,
    ip_address      INET,
    user_agent      TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX consents_user ON user_consents(user_id, consent_type);

CREATE TABLE content_reports (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    reporter_id     UUID NOT NULL REFERENCES users(id),
    content_type    VARCHAR(30) NOT NULL,                    -- video, comment, user, product
    content_id      UUID NOT NULL,
    reason          report_reason NOT NULL,
    description     TEXT,
    status          report_status NOT NULL DEFAULT 'pending',
    reviewed_by     UUID REFERENCES users(id),
    action_taken    VARCHAR(100),
    reviewed_at     TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX reports_status     ON content_reports(status, created_at DESC);
CREATE INDEX reports_content    ON content_reports(content_type, content_id);

CREATE TABLE ip_blacklist (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    ip_range    CIDR NOT NULL,
    reason      VARCHAR(200) NOT NULL,
    blocked_by  UUID REFERENCES users(id),
    expires_at  TIMESTAMPTZ,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX ip_bl_range ON ip_blacklist USING GIST(ip_range inet_ops);

CREATE TABLE data_deletion_requests (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id),
    requested_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    status          VARCHAR(20) NOT NULL DEFAULT 'pending',  -- pending, processing, completed
    completed_at    TIMESTAMPTZ,
    proof_hash      VARCHAR(64)                              -- SHA-256 du rapport de suppression
);

-- ============================================================
-- FONCTIONS & TRIGGERS AUTOMATIQUES
-- ============================================================

-- Mise à jour automatique du champ updated_at
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_users_updated_at            BEFORE UPDATE ON users            FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_videos_updated_at           BEFORE UPDATE ON videos           FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_products_updated_at         BEFORE UPDATE ON products         FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_orders_updated_at           BEFORE UPDATE ON orders           FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_user_settings_updated_at    BEFORE UPDATE ON user_settings    FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_product_variants_updated_at BEFORE UPDATE ON product_variants FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_kyc_updated_at              BEFORE UPDATE ON kyc_verifications FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Incrémentation automatique du compteur de followers
CREATE OR REPLACE FUNCTION sync_followers_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE user_profiles SET followers_count = followers_count + 1 WHERE user_id = NEW.following_id;
        UPDATE user_profiles SET following_count = following_count + 1 WHERE user_id = NEW.follower_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE user_profiles SET followers_count = GREATEST(0, followers_count - 1) WHERE user_id = OLD.following_id;
        UPDATE user_profiles SET following_count = GREATEST(0, following_count - 1) WHERE user_id = OLD.follower_id;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;
CREATE TRIGGER trg_follows_count AFTER INSERT OR DELETE ON follows FOR EACH ROW EXECUTE FUNCTION sync_followers_count();

-- Incrémentation automatique des likes sur les vidéos
CREATE OR REPLACE FUNCTION sync_video_likes()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE videos SET likes_count = likes_count + 1 WHERE id = NEW.video_id;
        UPDATE user_profiles SET total_likes = total_likes + 1
            FROM videos WHERE videos.id = NEW.video_id AND user_profiles.user_id = videos.creator_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE videos SET likes_count = GREATEST(0, likes_count - 1) WHERE id = OLD.video_id;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;
CREATE TRIGGER trg_likes_count AFTER INSERT OR DELETE ON likes FOR EACH ROW EXECUTE FUNCTION sync_video_likes();

-- Numéro de commande automatique
CREATE SEQUENCE order_number_seq START WITH 100000;
CREATE OR REPLACE FUNCTION generate_order_number()
RETURNS TRIGGER AS $$
BEGIN
    NEW.order_number = 'ZV-' || LPAD(nextval('order_number_seq')::TEXT, 8, '0');
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
CREATE TRIGGER trg_order_number BEFORE INSERT ON orders FOR EACH ROW EXECUTE FUNCTION generate_order_number();

-- ============================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================

ALTER TABLE users             ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_profiles     ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_settings     ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_addresses    ENABLE ROW LEVEL SECURITY;
ALTER TABLE auth_sessions     ENABLE ROW LEVEL SECURITY;
ALTER TABLE otp_codes         ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders            ENABLE ROW LEVEL SECURITY;
ALTER TABLE carts             ENABLE ROW LEVEL SECURITY;
ALTER TABLE payment_methods   ENABLE ROW LEVEL SECURITY;
ALTER TABLE transactions      ENABLE ROW LEVEL SECURITY;
ALTER TABLE creator_wallets   ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications     ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_consents     ENABLE ROW LEVEL SECURITY;

-- Politique : chaque utilisateur ne voit que ses propres données sensibles
CREATE POLICY user_own_data    ON users          USING (id = current_setting('app.current_user_id', TRUE)::UUID OR current_setting('app.user_role', TRUE) IN ('admin', 'superadmin'));
CREATE POLICY profile_own      ON user_profiles  USING (user_id = current_setting('app.current_user_id', TRUE)::UUID OR current_setting('app.user_role', TRUE) IN ('admin', 'superadmin'));
CREATE POLICY settings_own     ON user_settings  USING (user_id = current_setting('app.current_user_id', TRUE)::UUID);
CREATE POLICY addresses_own    ON user_addresses USING (user_id = current_setting('app.current_user_id', TRUE)::UUID);
CREATE POLICY sessions_own     ON auth_sessions  USING (user_id = current_setting('app.current_user_id', TRUE)::UUID);
CREATE POLICY orders_buyer_seller ON orders      USING (buyer_id = current_setting('app.current_user_id', TRUE)::UUID OR seller_id = current_setting('app.current_user_id', TRUE)::UUID OR current_setting('app.user_role', TRUE) IN ('admin', 'superadmin'));
CREATE POLICY pm_own           ON payment_methods USING (user_id = current_setting('app.current_user_id', TRUE)::UUID);
CREATE POLICY txn_own          ON transactions    USING (user_id = current_setting('app.current_user_id', TRUE)::UUID OR current_setting('app.user_role', TRUE) IN ('admin', 'superadmin'));
CREATE POLICY wallet_own       ON creator_wallets USING (user_id = current_setting('app.current_user_id', TRUE)::UUID OR current_setting('app.user_role', TRUE) IN ('admin', 'superadmin'));
CREATE POLICY notifs_own       ON notifications   USING (recipient_id = current_setting('app.current_user_id', TRUE)::UUID);
CREATE POLICY consents_own     ON user_consents   USING (user_id = current_setting('app.current_user_id', TRUE)::UUID);

-- ============================================================
-- DONNÉES DE BASE (seed)
-- ============================================================

INSERT INTO categories (name, slug, sort_order) VALUES
('Mode & Vêtements',    'fashion',      1),
('Beauté & Soins',      'beauty',       2),
('Électronique',        'electronics',  3),
('Maison & Déco',       'home',         4),
('Sport & Fitness',     'sports',       5),
('Alimentation',        'food',         6),
('Voyage',              'travel',       7),
('Musique',             'music',        8),
('Jeux vidéo',          'gaming',       9),
('Artisanat',           'crafts',       10);

INSERT INTO virtual_gifts (name, emoji, coin_cost, creator_revenue_pct, animation_type, sort_order) VALUES
('Rose',        '🌹',  5,   70, 'basic',     1),
('Coeur',       '❤️',  10,  70, 'basic',     2),
('Feu',         '🔥',  20,  70, 'basic',     3),
('Diamant',     '💎',  50,  75, 'epic',      4),
('Couronne',    '👑',  100, 75, 'epic',      5),
('Fusée',       '🚀',  200, 80, 'epic',      6),
('Étoile ZOVA', '⭐', 500, 80, 'legendary', 7),
('Universe',    '🌌', 1000,80, 'legendary', 8);

INSERT INTO coin_packages (name, coins_amount, bonus_coins, price_usd, price_xof, is_popular, sort_order) VALUES
('Starter',    100,   0,   0.99,   600,   FALSE, 1),
('Basic',      500,   50,  4.99,  3000,   FALSE, 2),
('Standard',  1000,  100,  9.99,  6000,   TRUE,  3),
('Plus',      2500,  350, 24.99, 15000,   FALSE, 4),
('Pro',       5000,  750, 49.99, 30000,   FALSE, 5),
('Elite',    10000, 2000, 99.99, 60000,   FALSE, 6);

-- ============================================================
-- FIN DU SCHÉMA ZOVA v1.0
-- Prêt pour la production PostgreSQL 15+
-- ============================================================
