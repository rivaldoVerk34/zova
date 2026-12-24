-- ============================================================
-- ZOVA — Migration 018 : Permissions rôle applicatif RLS (zova_app)
-- Garantit l'accès à toutes les tables/séquences créées après 001.
-- ============================================================

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'zova_app') THEN
    GRANT USAGE ON SCHEMA public TO zova_app;
    GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO zova_app;
    GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO zova_app;
  END IF;
END $$;

