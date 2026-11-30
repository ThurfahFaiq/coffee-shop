import { Request, Response } from 'express';
import { pool } from '../config/db';
import { sendResponse } from '../utils/respone';
import cloudinary from '../config/cloudinary';
import streamifier from 'streamifier';

class ProductImageUploadError extends Error {
  constructor(
    message: string,
    readonly providerStatus?: number,
  ) {
    super(message);
    this.name = 'ProductImageUploadError';
  }
}

const uploadProductImage = (buffer: Buffer): Promise<string> =>
  new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      { folder: 'coffee_shop_products' },
      (error, result) => {
        if (error || !result?.secure_url) {
          const providerError = error as
            | { message?: unknown; http_code?: unknown }
            | undefined;
          const message =
            typeof providerError?.message === 'string'
              ? providerError.message
              : 'Cloudinary did not return an image URL';
          const providerStatus =
            typeof providerError?.http_code === 'number'
              ? providerError.http_code
              : undefined;
          reject(new ProductImageUploadError(message, providerStatus));
          return;
        }
        resolve(result.secure_url);
      }
    );
    streamifier.createReadStream(buffer).pipe(stream);
  });

// GET /api/products
export const getAllProducts = async (req: Request, res: Response) => {
  try {
    const query = `
      SELECT p.*, c.name AS category_name 
      FROM products p 
      JOIN categories c ON p.category_id = c.id
    `;
    const [rows] = await pool.query(query);
    return sendResponse(res, 200, true, 'Berhasil mengambil data produk', rows);
  } catch (error) {
    return sendResponse(res, 500, false, 'Terjadi kesalahan pada server');
  }
};

// POST /api/products
export const createProduct = async (req: any, res: Response) => {
  try {
    const { category_id, name, description, price, is_available } = req.body;
    let image_path = null;

    // HANYA CEK NAMA, HARGA, DAN KATEGORI
    if (!category_id || !name || !price) {
      return sendResponse(res, 400, false, 'Kategori, Nama, dan Harga wajib diisi');
    }

    // Jika ada file gambar, upload ke Cloudinary
    if (req.file) {
      image_path = await uploadProductImage(req.file.buffer);
    }

    // Simpan ke database (image_path bisa null jika tidak upload)
    const [result]: any = await pool.query(
      'INSERT INTO products (category_id, name, description, price, image_path, is_available) VALUES (?, ?, ?, ?, ?, ?)',
      [category_id, name, description || null, price, image_path, is_available === 'true' ? 1 : 0]
    );

    return sendResponse(res, 201, true, 'Produk berhasil ditambahkan', {
      id: result.insertId, name, image_path
    });
  } catch (error) {
    if (error instanceof ProductImageUploadError) {
      console.error('Cloudinary product image upload failed:', {
        status: error.providerStatus,
        message: error.message,
      });
      return sendResponse(
        res,
        502,
        false,
        cloudinaryUploadMessage(error.providerStatus)
      );
    }
    console.error("Error createProduct:", error);
    return sendResponse(res, 500, false, 'Terjadi kesalahan pada server');
  }
};

// PUT /api/products/:id
export const updateProduct = async (req: any, res: Response) => {
  try {
    const { id } = req.params;
    const { category_id, name, description, price, is_available } = req.body;
    
    const [existing]: any = await pool.query('SELECT * FROM products WHERE id = ?', [id]);
    if (existing.length === 0) return sendResponse(res, 404, false, 'Produk tidak ditemukan');

    let image_path = existing[0].image_path;

    if (req.file) {
      image_path = await uploadProductImage(req.file.buffer);
    }

    await pool.query(
      'UPDATE products SET category_id=?, name=?, description=?, price=?, image_path=?, is_available=? WHERE id=?',
      [category_id, name, description, price, image_path, is_available === 'true' ? 1 : 0, id]
    );

    return sendResponse(res, 200, true, 'Produk berhasil diupdate');
  } catch (error) {
    if (error instanceof ProductImageUploadError) {
      console.error('Cloudinary product image upload failed:', {
        status: error.providerStatus,
        message: error.message,
      });
      return sendResponse(
        res,
        502,
        false,
        cloudinaryUploadMessage(error.providerStatus)
      );
    }
    console.error("Error updateProduct:", error);
    return sendResponse(res, 500, false, 'Terjadi kesalahan pada server');
  }
};

const cloudinaryUploadMessage = (status?: number): string => {
  if (status === 401 || status === 403) {
    return 'Cloudinary menolak kredensial. Periksa kembali CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, dan CLOUDINARY_API_SECRET di backend/.env.';
  }
  if (status === 420 || status === 429) {
    return 'Cloudinary membatasi upload. Coba lagi nanti atau periksa batas akun.';
  }
  return 'Cloudinary menolak upload foto. Lihat detail aman di terminal backend.';
};

// DELETE /api/products/:id
export const deleteProduct = async (req: Request, res: Response) => {
  try {
    const { id } = req.params;
    const [result]: any = await pool.query('DELETE FROM products WHERE id = ?', [id]);
    if (result.affectedRows === 0) return sendResponse(res, 404, false, 'Produk tidak ditemukan');

    return sendResponse(res, 200, true, 'Produk berhasil dihapus');
  } catch (error: any) {
    if (error.code === 'ER_ROW_IS_REFERENCED_2') {
      return sendResponse(res, 409, false, 'Gagal menghapus. Produk ini sudah pernah dipesan. Tandai tidak tersedia saja.');
    }
    return sendResponse(res, 500, false, 'Terjadi kesalahan pada server');
  }
};