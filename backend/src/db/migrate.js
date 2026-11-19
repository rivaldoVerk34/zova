import 'dotenv/config';
import fs from 'fs/promises';
import path from 'path';
import pg from 'pg';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname  = path.dirname(__filename);

const { Pool } = pg;

const migrationsDir = path.resolve(__dirname, '../../../database/migrations');

async function runMigrations() {
  console.log('🔄 [MIGRATION] Connexion à PostgreSQL pour appliquer les migrations...');
  console.log(`📂 Dossier des migrations: ${migrationsDir}`);

  const pool = new Pool({
    connectionString: process.env.DATABASE_URL,
    connectionTimeoutMillis: 10000,
  });

  const client = await pool.connect();

  try {
    // 1. Créer la table de suivi des migrations
    await client.query(`
      CREATE TABLE IF NOT EXISTS schema_migrations (
        version VARCHAR(255) PRIMARY KEY,
        applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      );
    `);

    // 2. Récupérer la liste des migrations déjà appliquées
    const res = await client.query('SELECT version FROM schema_migrations');
    const appliedVersions = new Set(res.rows.map((row) => row.version));

    // 3. Lire les fichiers SQL du dossier
    const files = await fs.readdir(migrationsDir);
    const sqlFiles = files
      .filter((file) => file.endsWith('.sql'))
      .sort();

    console.log(`📋 ${sqlFiles.length} fichier(s) de migration détecté(s).`);

    let appliedCount = 0;

    for (const file of sqlFiles) {
      if (appliedVersions.has(file)) {
        console.log(`  ↪️  [DÉJÀ APPLIQUÉ] ${file}`);
        continue;
      }

      console.log(`  ⏳ [APPLIQUE] Executing migration: ${file}...`);
      const filePath = path.join(migrationsDir, file);
      const sql = await fs.readFile(filePath, 'utf-8');

      await client.query('BEGIN');
      try {
        await client.query(sql);
        await client.query(
          'INSERT INTO schema_migrations (version) VALUES ($1)',
          [file]
        );
        await client.query('COMMIT');
        console.log(`  ✅ [RÉUSSI] Migration ${file} appliquée avec succès.`);
        appliedCount++;
      } catch (err) {
        await client.query('ROLLBACK');
        console.error(`  ❌ [ÉCHEC] Erreur lors de l'exécution de ${file}:`, err.message);
        throw err;
      }
    }

    if (appliedCount === 0) {
      console.log('✨ [MIGRATION] Aucune nouvelle migration à appliquer. Base de données à jour !');
    } else {
      console.log(`🎉 [MIGRATION] Terminé ! ${appliedCount} nouvelle(s) migration(s) appliquée(s).`);
    }
  } catch (err) {
    console.error('💥 [MIGRATION FATALE] Échec du processus de migration:', err.message);
    process.exitCode = 1;
  } finally {
    client.release();
    await pool.end();
  }
}

runMigrations();
