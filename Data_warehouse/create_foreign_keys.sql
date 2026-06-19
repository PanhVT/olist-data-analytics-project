-- TẠO FOREIGN KEY CHO CÁC BẢNG FACT
-- FACT_ORDER_ITEMS
-- 1. Đồng bộ kiểu dữ liệu
ALTER TABLE fact_order_items 
MODIFY COLUMN purchase_date_key INT,
MODIFY COLUMN product_id VARCHAR(50),
MODIFY COLUMN seller_id VARCHAR(50);

-- 2. Tạo khóa ngoại
ALTER TABLE fact_order_items 
ADD CONSTRAINT fk_fact_items_product FOREIGN KEY (product_id) REFERENCES dim_product(product_id),
ADD CONSTRAINT fk_fact_items_seller FOREIGN KEY (seller_id) REFERENCES dim_seller(seller_id),
ADD CONSTRAINT fk_fact_items_date FOREIGN KEY (purchase_date_key) REFERENCES dim_date(date_key);


-- FACT_ORDERS
-- 1. Ép cột ở bảng Dim về kiểu INT thường
ALTER TABLE dim_order_status MODIFY COLUMN status_id INT;

-- 2. Ép cột ở bảng Fact về kiểu INT thường
ALTER TABLE fact_orders MODIFY COLUMN order_status_id INT;

-- 3. Chạy lại lệnh gán trọn bộ Khóa ngoại cho bảng fact_orders
ALTER TABLE fact_orders
  ADD CONSTRAINT fk_orders_customer 
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id),
    
  ADD CONSTRAINT fk_orders_status_id 
    FOREIGN KEY (order_status_id) REFERENCES dim_order_status(status_id),
    
  ADD CONSTRAINT fk_orders_date_purch 
    FOREIGN KEY (purchase_date_key) REFERENCES dim_date(date_key),
    
  ADD CONSTRAINT fk_orders_date_appr 
    FOREIGN KEY (approved_date_key) REFERENCES dim_date(date_key),
    
  ADD CONSTRAINT fk_orders_date_carrier 
    FOREIGN KEY (delivered_carrier_date_key) REFERENCES dim_date(date_key),
    
  ADD CONSTRAINT fk_orders_date_customer 
    FOREIGN KEY (delivered_customer_date_key) REFERENCES dim_date(date_key);
    
-- FACT_PAYMENTS
-- 1. Đồng bộ kiểu dữ liệu cho khớp với các bảng Dim và Fact cha
ALTER TABLE fact_payments 
MODIFY COLUMN order_id VARCHAR(50),
MODIFY COLUMN customer_id VARCHAR(50),
MODIFY COLUMN payment_date_key INT;

-- 2. Tạo các mối quan hệ Khóa ngoại
ALTER TABLE fact_payments
  -- Nối sang bảng Fact Orders cha (Để đảm bảo đơn thanh toán phải có đơn hàng tồn tại)
  ADD CONSTRAINT fk_payments_order 
    FOREIGN KEY (order_id) REFERENCES fact_orders(order_id),
    
  -- Nối sang bảng Khách hàng
  ADD CONSTRAINT fk_payments_customer 
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id),
    
  -- Nối sang bảng Ngày tháng
  ADD CONSTRAINT fk_payments_date 
    FOREIGN KEY (payment_date_key) REFERENCES dim_date(date_key);

-- FACT_REVIEWS
-- 1. Đồng bộ kiểu dữ liệu
ALTER TABLE fact_reviews 
MODIFY COLUMN order_id VARCHAR(50),
MODIFY COLUMN customer_id VARCHAR(50),
MODIFY COLUMN review_date_key INT;

-- 2. Tạo các mối quan hệ Khóa ngoại
ALTER TABLE fact_reviews
  -- Nối sang bảng Fact Orders cha
  ADD CONSTRAINT fk_reviews_order 
    FOREIGN KEY (order_id) REFERENCES fact_orders(order_id),
    
  -- Nối sang bảng Khách hàng
  ADD CONSTRAINT fk_reviews_customer 
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id),
    
  -- Nối sang bảng Ngày tháng
  ADD CONSTRAINT fk_reviews_date 
    FOREIGN KEY (review_date_key) REFERENCES dim_date(date_key);