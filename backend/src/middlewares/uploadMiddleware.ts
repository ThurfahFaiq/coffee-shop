import multer from 'multer';
import path from 'path';

// Gunakan memoryStorage agar file bisa langsung di-stream ke Cloudinary
const storage = multer.memoryStorage();

const fileFilter = (req: any, file: any, cb: any) => {
  const allowedExtensions = new Set([
    '.jpg',
    '.jpeg',
    '.jfif',
    '.png',
    '.webp',
  ]);
  const allowedMimeTypes = new Set([
    'image/jpeg',
    'image/pjpeg',
    'image/png',
    'image/webp',
  ]);
  const extname = allowedExtensions.has(
    path.extname(file.originalname).toLowerCase(),
  );
  const mimetype = allowedMimeTypes.has(file.mimetype);

  if (extname || mimetype) {
    return cb(null, true);
  } else {
    cb(new Error('Format foto harus JPG, PNG, atau WEBP.'));
  }
};

export const upload = multer({
  storage: storage,
  limits: { fileSize: 5 * 1024 * 1024 },
  fileFilter: fileFilter
});