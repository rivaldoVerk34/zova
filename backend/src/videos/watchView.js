// Remplace insertWatchHistory + incrementViews dans videos.service.js / videos.repository.js.
// Une vue = une ligne watch_history `counted`, au plus UNE par personne, par vidéo et par jour
// (index unique partiel). Le compteur de la vidéo et du profil est incrémenté par le trigger
// de la base, dans la même transaction : il n'existe plus de chemin qui ajoute une vue sans
// laisser de preuve. Une vue n'est comptée que si la lecture atteint 80 % et que le
// spectateur n'est pas le créateur de la vidéo.
import { db } from '../config/database.js';

const COUNT_THRESHOLD_PCT = 80;

export async function recordWatch(userId, videoId, watchPct, watchMs, source) {
  const pct = Math.min(100, Math.max(0, Number(watchPct) || 0));
  const ms = Math.max(0, Math.trunc(Number(watchMs) || 0));
  const { rows } = await db.query(
    `INSERT INTO watch_history (user_id, video_id, watch_pct, watch_ms, source, counted)
     SELECT $1::uuid, v.id, $3::numeric, $4::int, $5::text,
            ($3::numeric >= $6::numeric AND v.creator_id <> $1::uuid)
     FROM videos v
     WHERE v.id = $2::uuid AND v.status = 'active' AND v.deleted_at IS NULL
     ON CONFLICT DO NOTHING
     RETURNING counted`,
    [userId, videoId, pct, ms, source || 'feed', COUNT_THRESHOLD_PCT]
  );
  return { recorded: rows.length > 0, counted: rows[0]?.counted === true };
}
