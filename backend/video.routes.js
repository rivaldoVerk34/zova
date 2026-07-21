
// GET /api/v1/videos - Liste toutes les vidéos
router.get('/', async (req, res, next) => {
  try {
    const page = parseInt(req.query.page) || 1;
    const limit = parseInt(req.query.limit) || 20;
    const offset = (page - 1) * limit;
    
    const { rows } = await db.query(`
      SELECT v.id, v.title, v.description, v.video_url, v.thumbnail_url, 
             v.duration, v.views_count, v.likes_count, v.comments_count,
             v.created_at, u.id as user_id, u.username, u.avatar_url
      FROM videos v
      JOIN users u ON u.id = v.user_id
      WHERE v.status = 'published' AND v.visibility = 'public'
      ORDER BY v.created_at DESC
      LIMIT $1 OFFSET $2
    `, [limit, offset]);
    
    res.json({
      success: true,
      data: rows,
      page,
      limit,
      hasMore: rows.length === limit
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/v1/videos/user/:userId - Vidéos d'un utilisateur
router.get('/user/:userId', async (req, res, next) => {
  try {
    const { userId } = req.params;
    const page = parseInt(req.query.page) || 1;
    const limit = parseInt(req.query.limit) || 20;
    const offset = (page - 1) * limit;
    
    const { rows } = await db.query(`
      SELECT v.id, v.title, v.description, v.video_url, v.thumbnail_url, 
             v.duration, v.views_count, v.likes_count, v.comments_count,
             v.created_at
      FROM videos v
      WHERE v.user_id = $1 AND v.status = 'published'
      ORDER BY v.created_at DESC
      LIMIT $2 OFFSET $3
    `, [userId, limit, offset]);
    
    res.json({
      success: true,
      data: rows,
      page,
      limit
    });
  } catch (err) {
    next(err);
  }
});
