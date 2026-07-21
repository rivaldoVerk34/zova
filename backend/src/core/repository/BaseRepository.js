import { db } from '../../config/database.js';

// Toute nouvelle repository étend ça au lieu de réimporter `db` partout
export class BaseRepository {
  constructor(tableName) {
    this.table = tableName;
  }

  async findById(id) {
    const { rows } = await db.query(`SELECT * FROM ${this.table} WHERE id = $1`, [id]);
    return rows[0] || null;
  }

  async query(sql, params) {
    return db.query(sql, params);
  }
}
