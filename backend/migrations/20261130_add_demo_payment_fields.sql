-- Run once against an existing coffee-shop database.
-- payment_status already exists in schema.sql as ENUM('unpaid', 'paid').
ALTER TABLE orders
  ADD COLUMN payment_method_code VARCHAR(32) NULL,
  ADD COLUMN payment_reference VARCHAR(64) NULL;
