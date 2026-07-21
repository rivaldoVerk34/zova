import { v2 as cloudinary } from 'cloudinary';
import multer from 'multer';

// Réutilise la même config Cloudinary que les vidéos (déjà initialisée dans
// cloudinary.config globalement au premier import — voir videos/cloudinary.gateway.js).
// On rappelle .config() ici aussi : idempotent, sans effet de bord si déjà fait.
cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET,
});

export const uploadImages = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 10 * 1024 * 1024, files: 8 },
  fileFilter: (req, file, cb) => {
    const allowed = ['image/jpeg', 'image/png', 'image/webp'];
    if (allowed.includes(file.mimetype)) {
      cb(null, true);
    } else {
      cb(new Error('Format image non supporté. Utilisez JPEG, PNG ou WebP.'));
    }
  },
});

export async function uploadProductImageToCloudinary(buffer, productId, index) {
  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      {
        resource_type: 'image',
        folder: `zova/products/${productId}`,
        public_id: `${productId}_${Date.now()}_${index}`,
        transformation: [{ quality: 'auto', fetch_format: 'auto', width: 1200, crop: 'limit' }],
      },
      (error, result) => {
        if (error) reject(error);
        else resolve(result);
      }
    );
    stream.end(buffer);
  });
}
