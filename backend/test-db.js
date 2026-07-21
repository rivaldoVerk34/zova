import pg from 'pg';
const { Client } = pg;

const client = new Client({ 
  connectionString: 'postgresql://zova_user:ZovaSecret2025!@localhost:5432/zova_db' 
});

try {
  await client.connect();
  const res = await client.query('SELECT 1 as test');
  console.log('✅ PostgreSQL connected:', res.rows);
  await client.end();
} catch(e) {
  console.error('❌ Connection error:', e.message);
}
