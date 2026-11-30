import { Request, Response } from 'express';
import { pool } from '../config/db';
import { sendResponse } from '../utils/respone';

const isMissingDemoPaymentColumn = (error: unknown): boolean => {
  if (typeof error !== 'object' || error === null) return false;
  const databaseError = error as { code?: unknown; message?: unknown };
  return (
    databaseError.code === 'ER_BAD_FIELD_ERROR' &&
    typeof databaseError.message === 'string' &&
    /payment_method_code|payment_status|payment_reference/.test(databaseError.message)
  );
};

// ==========================================
// FITUR CUSTOMER: MEMBUAT PESANAN BARU
// ==========================================
export const createOrder = async (req: Request, res: Response) => {
  const connection = await pool.getConnection(); // Ambil koneksi khusus untuk transaksi
  try {
    const {
      order_type,
      table_number,
      notes,
      payment_method_id,
      payment_method_code,
      items
    } = req.body;
    const userId = req.user?.id;
    const validPaymentMethods = ['qris_demo', 'bca_demo', 'card_demo', 'cash_demo'];

    // 1. Validasi Input Dasar
    if (!Array.isArray(items) || items.length === 0) {
      return sendResponse(res, 400, false, 'Pesanan minimal harus berisi 1 item');
    }
    if (!['dine_in', 'takeaway', 'take_away'].includes(order_type)) {
      return sendResponse(res, 400, false, 'Tipe pesanan tidak valid');
    }
    if (order_type === 'dine_in' && !table_number) {
      return sendResponse(res, 400, false, 'Nomor meja wajib diisi untuk pesanan Dine In');
    }
    const databaseOrderType = order_type === 'takeaway' ? 'take_away' : order_type;
    if (payment_method_code && !validPaymentMethods.includes(payment_method_code)) {
      return sendResponse(res, 400, false, 'Metode pembayaran tidak valid');
    }

    await connection.beginTransaction(); // MULAI TRANSAKSI

    // 2. Hitung Total Harga & Validasi Produk
    let totalPrice = 0;
    const orderItemsData = [];

    for (const item of items) {
      const quantity = Number(item.quantity);
      if (!Number.isInteger(quantity) || quantity <= 0) {
        throw new Error('Jumlah produk harus berupa bilangan bulat lebih dari 0');
      }

      // Ambil harga produk langsung dari database (jangan percaya harga dari Flutter)
      const [products]: any = await connection.query(
        'SELECT price, is_available FROM products WHERE id = ?', 
        [item.product_id]
      );

      if (products.length === 0) throw new Error(`Produk dengan ID ${item.product_id} tidak ditemukan`);
      if (!products[0].is_available) throw new Error(`Produk dengan ID ${item.product_id} sedang habis`);

      const unitPrice = products[0].price;
      const subtotal = unitPrice * quantity;
      totalPrice += subtotal;

      orderItemsData.push({
        product_id: item.product_id,
        quantity,
        unit_price: unitPrice,
        subtotal: subtotal,
        note: item.note || null
      });
    }

    // 3. Generate Kode Pesanan Unik (Contoh: CF-20261123-001)
    const today = new Date().toISOString().slice(0, 10).replace(/-/g, '');
    const [countOrders]: any = await connection.query(
      'SELECT COUNT(*) as count FROM orders WHERE DATE(created_at) = CURDATE()'
    );
    const sequence = String(countOrders[0].count + 1).padStart(3, '0');
    const orderCode = `CF-${today}-${sequence}`;

    // 4. Simpan ke tabel `orders`
    const [orderResult]: any = await connection.query(
      `INSERT INTO orders 
      (user_id, payment_method_id, payment_method_code, order_code, order_type, table_number, status, total_price, notes, payment_status)
      VALUES (?, ?, ?, ?, ?, ?, 'menunggu', ?, ?, 'unpaid')`,
      [
        userId,
        payment_method_id || null,
        payment_method_code || null,
        orderCode,
        databaseOrderType,
        table_number || null,
        totalPrice,
        notes || null
      ]
    );
    const orderId = orderResult.insertId;

    // 5. Simpan ke tabel `order_items`
    for (const itemData of orderItemsData) {
      await connection.query(
        `INSERT INTO order_items 
        (order_id, product_id, quantity, unit_price, subtotal, note) 
        VALUES (?, ?, ?, ?, ?, ?)`,
        [orderId, itemData.product_id, itemData.quantity, itemData.unit_price, itemData.subtotal, itemData.note]
      );
    }

    await connection.commit(); // SIMPAN SEMUA DATA (BERHASIL)

    return sendResponse(res, 201, true, 'Pesanan berhasil dibuat', {
      order_id: orderId,
      order_code: orderCode,
      total_price: totalPrice,
      payment_method_code: payment_method_code || null,
      payment_status: 'unpaid'
    });

  } catch (error: unknown) {
    await connection.rollback(); // BATALKAN SEMUA JIKA ADA ERROR
    if (isMissingDemoPaymentColumn(error)) {
      return sendResponse(
        res,
        503,
        false,
        'Database belum diperbarui untuk pembayaran demo. Jalankan migrasi 20261130_add_demo_payment_fields.sql terlebih dahulu.'
      );
    }
    const message = error instanceof Error ? error.message : 'Gagal membuat pesanan';
    return sendResponse(res, 400, false, message);
  } finally {
    connection.release(); // Kembalikan koneksi ke pool
  }
};

export const simulateOrderPayment = async (req: Request, res: Response) => {
  const { id } = req.params;
  const userId = req.user?.id;

  try {
    const [orders]: any = await pool.query(
      `SELECT id, order_code, payment_method_code, payment_status, payment_reference, status
       FROM orders
       WHERE id = ? AND user_id = ?`,
      [id, userId]
    );
    if (orders.length === 0) {
      return sendResponse(res, 404, false, 'Pesanan tidak ditemukan');
    }

    const order = orders[0];
    if (order.status === 'dibatalkan') {
      return sendResponse(res, 409, false, 'Pesanan yang dibatalkan tidak dapat dibayar');
    }
    if (order.payment_status === 'paid') {
      return sendResponse(res, 200, true, 'Simulasi pembayaran sudah berhasil', {
        order_id: order.id,
        order_code: order.order_code,
        payment_method_code: order.payment_method_code,
        payment_status: order.payment_status,
        payment_reference: order.payment_reference
      });
    }
    if (order.status !== 'menunggu') {
      return sendResponse(res, 409, false, 'Pesanan sudah tidak menunggu pembayaran');
    }
    if (!order.payment_method_code) {
      return sendResponse(res, 400, false, 'Metode pembayaran belum dipilih');
    }

    const paymentReference = `DEMO-${order.id}-${Date.now()}`;
    const [result]: any = await pool.query(
      `UPDATE orders
       SET payment_status = 'paid', payment_reference = ?
       WHERE id = ? AND user_id = ? AND payment_status = 'unpaid' AND status = 'menunggu'`,
      [paymentReference, id, userId]
    );

    if (result.affectedRows === 0) {
      return sendResponse(res, 409, false, 'Status pembayaran sudah berubah');
    }

    return sendResponse(res, 200, true, 'Simulasi pembayaran berhasil', {
      order_id: order.id,
      order_code: order.order_code,
      payment_method_code: order.payment_method_code,
      payment_status: 'paid',
      payment_reference: paymentReference,
      is_demo: true
    });
  } catch (error) {
    console.error('Error simulateOrderPayment:', error);
    return sendResponse(res, 500, false, 'Tidak dapat menyimpan status pembayaran');
  }
};

// ==========================================
// FITUR: MELIHAT DAFTAR PESANAN
// ==========================================
export const getOrders = async (req: Request, res: Response) => {
  try {
    const userRole = req.user?.role;
    const userId = req.user?.id;

    let query = `
      SELECT o.*, u.name AS customer_name 
      FROM orders o 
      JOIN users u ON o.user_id = u.id
    `;
    const params: any[] = [];

    // Jika yang minta adalah customer, batasi hanya pesanannya sendiri
    if (userRole !== 'admin') {
      query += ' WHERE o.user_id = ?';
      params.push(userId);
    }

    query += ' ORDER BY o.created_at DESC';

    const [orders]: any = await pool.query(query, params);

    // Ambil item pesanan untuk masing-masing order
    for (let order of orders) {
      const [items]: any = await pool.query(`
        SELECT oi.*, p.name AS product_name, p.image_path 
        FROM order_items oi 
        JOIN products p ON oi.product_id = p.id 
        WHERE oi.order_id = ?
      `, [order.id]);
      order.items = items;
    }

    return sendResponse(res, 200, true, 'Berhasil mengambil data pesanan', orders);
  } catch (error) {
    return sendResponse(res, 500, false, 'Terjadi kesalahan pada server');
  }
};

// ==========================================
// FITUR ADMIN: MENGUBAH STATUS PESANAN
// ==========================================
export const updateOrderStatus = async (req: Request, res: Response) => {
  try {
    const { id } = req.params;
    const { status } = req.body; // 'diproses', 'siap', 'selesai'

    // Validasi Enum Status
    const validStatuses = ['menunggu', 'diproses', 'siap', 'selesai', 'dibatalkan'];
    if (!validStatuses.includes(status)) {
      return sendResponse(res, 400, false, 'Status tidak valid');
    }

    const [orders]: any = await pool.query(
      'SELECT payment_method_code, payment_status FROM orders WHERE id = ?',
      [id]
    );
    if (orders.length === 0) return sendResponse(res, 404, false, 'Pesanan tidak ditemukan');
    if (status === 'dibatalkan' && orders[0].payment_status === 'paid') {
      return sendResponse(res, 409, false, 'Pesanan sudah dibayar; pembatalan/refund belum tersedia');
    }
    if (
      ['diproses', 'siap', 'selesai'].includes(status) &&
      orders[0].payment_method_code &&
      orders[0].payment_status !== 'paid'
    ) {
      return sendResponse(res, 409, false, 'Pembayaran demo harus berhasil sebelum pesanan diproses');
    }

    const [result]: any = await pool.query(
      `UPDATE orders
       SET status = ?
       WHERE id = ?
         AND (? NOT IN ('diproses', 'siap', 'selesai')
           OR payment_method_code IS NULL
           OR payment_status = 'paid')
         AND (? != 'dibatalkan' OR payment_status != 'paid')`,
      [status, id, status, status]
    );
    if (result.affectedRows === 0) {
      return sendResponse(res, 409, false, 'Status pesanan berubah; muat ulang lalu coba lagi');
    }

    return sendResponse(res, 200, true, `Status pesanan berhasil diubah menjadi ${status}`);
  } catch (error) {
    return sendResponse(res, 500, false, 'Terjadi kesalahan pada server');
  }
};

// ==========================================
// FITUR CUSTOMER/ADMIN: MEMBATALKAN PESANAN
// ==========================================
export const cancelOrder = async (req: Request, res: Response) => {
  try {
    const { id } = req.params;
    const userRole = req.user?.role;
    const userId = req.user?.id;

    // Cek pesanan ada dan milik siapa
    const [orders]: any = await pool.query(
      'SELECT user_id, status, payment_status FROM orders WHERE id = ?',
      [id]
    );
    if (orders.length === 0) return sendResponse(res, 404, false, 'Pesanan tidak ditemukan');

    const order = orders[0];

    // Validasi: Hanya pemilik pesanan (customer) atau admin yang bisa membatalkan
    if (userRole !== 'admin' && order.user_id !== userId) {
      return sendResponse(res, 403, false, 'Anda tidak berhak membatalkan pesanan ini');
    }

    // Validasi: Hanya bisa batal jika status masih 'menunggu'
    if (order.status !== 'menunggu') {
      return sendResponse(res, 400, false, 'Pesanan hanya bisa dibatalkan saat status masih "menunggu"');
    }
    if (order.payment_status === 'paid') {
      return sendResponse(res, 409, false, 'Pesanan sudah dibayar; pembatalan/refund belum tersedia');
    }

    const [result]: any = await pool.query(
      `UPDATE orders
       SET status = 'dibatalkan'
       WHERE id = ? AND status = 'menunggu' AND payment_status != 'paid'`,
      [id]
    );
    if (result.affectedRows === 0) {
      return sendResponse(res, 409, false, 'Status pesanan berubah; muat ulang lalu coba lagi');
    }
    return sendResponse(res, 200, true, 'Pesanan berhasil dibatalkan');
  } catch (error) {
    return sendResponse(res, 500, false, 'Terjadi kesalahan pada server');
  }
};