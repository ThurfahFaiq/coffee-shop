-- Run once against the coffee-shop database before deploying the demo payment API.
ALTER TABLE orders
  ADD COLUMN payment_method_code VARCHAR(32) NULL,
  ADD COLUMN payment_status VARCHAR(16) NOT NULL DEFAULT 'pending',
  ADD COLUMN payment_reference VARCHAR(64) NULL;
