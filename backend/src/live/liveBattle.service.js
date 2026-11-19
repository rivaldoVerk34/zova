import { db } from '../config/database.js';
import { AppError, ValidationError, NotFoundError } from '../core/errors/AppError.js';

/**
 * Lance une Battle PK entre deux streams en direct.
 */
export async function startBattle(userId, hostStreamId, challengerStreamId, durationSeconds = 300) {
  if (hostStreamId === challengerStreamId) {
    throw new ValidationError('Un créateur ne peut pas lancer de duel contre son propre live');
  }

  return await db.transaction(async (trx) => {
    // Vérifier que le live hôte appartient bien à l'utilisateur
    const hostRes = await trx.query(
      `SELECT id, creator_id, status FROM live_streams WHERE id = $1`,
      [hostStreamId]
    );
    if (!hostRes.rows[0] || hostRes.rows[0].creator_id !== userId) {
      throw new AppError('Accès non autorisé au live hôte', 403, 'FORBIDDEN');
    }

    // Vérifier que le live challenger existe et est actif
    const chalRes = await trx.query(
      `SELECT id, creator_id, status FROM live_streams WHERE id = $1`,
      [challengerStreamId]
    );
    if (!chalRes.rows[0] || chalRes.rows[0].status !== 'live') {
      throw new AppError('Le live adverse est introuvable ou n\'est plus en direct', 400, 'CHALLENGER_NOT_LIVE');
    }

    // Vérifier qu'aucun des deux n'est déjà en battle
    const existing = await trx.query(
      `SELECT id FROM live_battles
       WHERE (host_stream_id IN ($1, $2) OR challenger_stream_id IN ($1, $2))
         AND status = 'active' AND ends_at > NOW()`,
      [hostStreamId, challengerStreamId]
    );
    if (existing.rows.length > 0) {
      throw new AppError('L\'un des deux streams participe déjà à une battle en cours', 400, 'BATTLE_ALREADY_ACTIVE');
    }

    const endsAt = new Date(Date.now() + durationSeconds * 1000);

    const { rows } = await trx.query(
      `INSERT INTO live_battles
         (host_stream_id, challenger_stream_id, status, host_points, challenger_points, duration_seconds, started_at, ends_at)
       VALUES ($1, $2, 'active', 0, 0, $3, NOW(), $4)
       RETURNING id, host_stream_id, challenger_stream_id, host_points, challenger_points, ends_at`,
      [hostStreamId, challengerStreamId, durationSeconds, endsAt]
    );

    return rows[0];
  });
}

/**
 * Récupère l'état d'un duel en cours pour un live donné.
 */
export async function getActiveBattle(streamId) {
  const { rows } = await db.query(
    `SELECT lb.*,
            hs.title AS host_title, hu.username AS host_username, hu.avatar_url AS host_avatar,
            cs.title AS challenger_title, cu.username AS challenger_username, cu.avatar_url AS challenger_avatar
     FROM live_battles lb
     JOIN live_streams hs ON hs.id = lb.host_stream_id
     JOIN users hu ON hu.id = hs.creator_id
     JOIN live_streams cs ON cs.id = lb.challenger_stream_id
     JOIN users cu ON cu.id = cs.creator_id
     WHERE (lb.host_stream_id = $1 OR lb.challenger_stream_id = $1)
       AND lb.status = 'active'
     ORDER BY lb.created_at DESC
     LIMIT 1`,
    [streamId]
  );

  const battle = rows[0];
  if (!battle) return null;

  const now = new Date();
  const endsAt = new Date(battle.ends_at);
  const remainingSeconds = Math.max(0, Math.floor((endsAt.getTime() - now.getTime()) / 1000));

  // Clôture automatique si le temps est écoulé
  if (remainingSeconds === 0 && battle.status === 'active') {
    let winnerId = null;
    if (battle.host_points > battle.challenger_points) winnerId = battle.host_stream_id;
    else if (battle.challenger_points > battle.host_points) winnerId = battle.challenger_stream_id;

    await db.query(
      `UPDATE live_battles SET status = 'completed', winner_stream_id = $1 WHERE id = $2`,
      [winnerId, battle.id]
    );
    battle.status = 'completed';
    battle.winner_stream_id = winnerId;
  }

  return { ...battle, remainingSeconds };
}

