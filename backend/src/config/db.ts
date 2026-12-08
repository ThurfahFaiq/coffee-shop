import mysql from 'mysql2/promise';
import dotenv from 'dotenv';
import { readFileSync } from 'node:fs';

dotenv.config();

// const caCertificate = process.env.DB_SSL_CA;
// const caCertificatePath = process.env.DB_SSL_CA_PATH;
// const sslCa = caCertificate
//   ? Buffer.from(caCertificate.replace(/\\n/g, '\n'))
//   : caCertificatePath
//     ? readFileSync(caCertificatePath)
//     : undefined;

// if (!sslCa) {
//   throw new Error('Atur DB_SSL_CA atau DB_SSL_CA_PATH untuk koneksi database');
// }

export const pool = mysql.createPool({
  host: process.env.DB_HOST,       // Contoh: mysql-xxxx.aivencloud.com
  user: process.env.DB_USER,       // Contoh: avnadmin
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,   // Biasanya: defaultdb
  port: Number(process.env.DB_PORT) || 3306, // Aiven biasanya kasih port random, cek di dashboard
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
  connectTimeout: 10000,
  ssl: {
    rejectUnauthorized: false,
  }
});

export const testConnection = async () => {
  try {
    const connection = await pool.getConnection();
    console.log('✅ Berhasil terhubung ke database Aiven MySQL!');
    connection.release();
  } catch (error) {
    console.error('❌ Gagal terhubung ke database:', error);
  }
};