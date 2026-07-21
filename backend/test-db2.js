import pg from 'pg';
const { Client } = pg;

const client = new Client({
  host: 'localhost',
  port: 5432,
  user: 'zova_user',
  password: 'ZovaSecret2025!',
  database: 'zova_db'
});

try {
  await client.connect();
  const res = await client.query('SELECT 1 as test');
  console.log('✅ PostgreSQL connected:', res.rows);
  await client.end();
} catch(e) {
  console.error('❌ Connection error:', e.message);
}
