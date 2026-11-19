import path from 'path';
import { v2 as cloudinary } from 'cloudinary';
import multer from 'multer';

cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET,
});

const ALLOWED_MIMETYPES = ['video/mp4', 'video/mpeg', 'video/quicktime', 'video/x-matroska', 'video/webm'];
const ALLOWED_EXTENSIONS = ['.mp4', '.mov', '.mkv', '.webm', '.mpeg'];

export const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 500 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    const mimetypeOk = ALLOWED_MIMETYPES.includes(file.mimetype);
    const extensionOk = ALLOWED_EXTENSIONS.includes(ext);

    if (mimetypeOk || extensionOk) {
      cb(null, true);
    } else {
      cb(new Error('Format vidéo non supporté. Utilisez MP4, MOV, MKV ou WebM.'));
    }
  },
});

export async function uploadVideoToCloudinary(buffer, userId, videoId) {
  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      {
        resource_type: 'video',
        folder: `zova/videos/${userId}`,
        public_id: videoId,
        eager: [{ streaming_profile: 'full_hd', format: 'm3u8' }],
        eager_async: true,
        chunk_size: 6000000,
        transformation: [{ quality: 'auto', fetch_format: 'auto' }],
      },
      (error, result) => {
        if (error) reject(error);
        else resolve(result);
      }
    );
    stream.end(buffer);
  });
}

// resource_type: 'video' est le type Cloudinary correct pour l'audio (pas 'raw') —
// donne accès aux transformations audio (format, bitrate) et à la diffusion CDN
// optimisée. Le cache-control long terme est automatique côté CDN Cloudinary à la
// livraison, aucun paramètre à régler ici.
export async function uploadAudioToCloudinary(buffer, trackSlug) {
  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      {
        resource_type: 'video',
        folder: 'zova/music',
        public_id: trackSlug,
        transformation: [{ quality: 'auto', fetch_format: 'auto' }],
      },
      (error, result) => {
        if (error) reject(error);
        else resolve(result);
      }
    );
    stream.end(buffer);
  });
}
