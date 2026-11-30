import multer from 'multer';
import { NextFunction, Request, Response, Router } from 'express';
import { getAllProducts, createProduct, updateProduct, deleteProduct } from '../controllers/productController';
import { verifyToken } from '../middlewares/authMiddleware';
import { allowRoles } from '../middlewares/roleMiddleware';
import { upload } from '../middlewares/uploadMiddleware';
import { sendResponse } from '../utils/respone';

const router = Router();

const uploadProductImage = (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  upload.single('image')(req, res, (error: unknown) => {
    if (!error) {
      next();
      return;
    }

    if (error instanceof multer.MulterError) {
      if (error.code === 'LIMIT_FILE_SIZE') {
        return sendResponse(res, 413, false, 'Ukuran foto maksimal 5 MB.');
      }
      return sendResponse(res, 400, false, 'File foto produk tidak valid.');
    }

    if (error instanceof Error) {
      return sendResponse(res, 400, false, error.message);
    }

    console.error('Product image middleware error:', error);
    return sendResponse(res, 500, false, 'Gagal memproses upload foto produk.');
  });
};

router.get('/', verifyToken, getAllProducts);
// Gunakan upload.single('image') untuk menerima 1 file dengan key 'image'
router.post('/', verifyToken, allowRoles('admin'), uploadProductImage, createProduct);
router.put('/:id', verifyToken, allowRoles('admin'), uploadProductImage, updateProduct);
router.delete('/:id', verifyToken, allowRoles('admin'), deleteProduct);

export default router;