-- FACT_ORDERS
CREATE TABLE fact_orders AS
SELECT 
    order_id,
    customer_id,
    order_status AS order_status_code, -- Kết nối với dim_order_status
    
    -- CHUYỂN ĐỔI CÁC MỐC THỜI GIAN THÀNH KHÓA SỐ ĐỂ JOIN VỚI dim_date
    CAST(DATE_FORMAT(order_purchase_timestamp, '%Y%m%d') AS UNSIGNED) AS purchase_date_key,
    CAST(DATE_FORMAT(order_approved_at, '%Y%m%d') AS UNSIGNED) AS approved_date_key,
    CAST(DATE_FORMAT(order_delivered_carrier_date, '%Y%m%d') AS UNSIGNED) AS delivered_carrier_date_key,
    CAST(DATE_FORMAT(order_delivered_customer_date, '%Y%m%d') AS UNSIGNED) AS delivered_customer_date_key,
    
    -- LẤY TRỰC TIẾP 2 CỘT CÓ SẴN 
    delivery_days,
    estimated_days,
    
    -- TÍNH THÊM CHỈ SỐ ĐỘ LỆCH (Giao sớm hay giao trễ bao nhiêu ngày)
    -- Nếu kết quả Dương (>0): Giao sớm/Đúng hạn. Nếu Âm (<0): Giao trễ.
    (estimated_days - delivery_days) AS delta_estimated_vs_actual_days,
    
    -- CỜ HIỆU ĐÁNH GIÁ (1: Đúng hạn, 0: Trễ hạn)
    CASE 
        WHEN delivery_days <= estimated_days THEN 1 
        ELSE 0 
    END AS is_delivered_on_time

FROM orders_cleaned;

-- Đặt thuộc tính NOT NULL cho Khóa chính
ALTER TABLE fact_orders MODIFY order_id VARCHAR(50) NOT NULL;

-- Gán PRIMARY KEY
ALTER TABLE fact_orders ADD PRIMARY KEY (order_id);

-- Tạo các INDEX để tối ưu tốc độ kéo thả Dashboard sau này
ALTER TABLE fact_orders ADD INDEX idx_fact_cust (customer_id);
ALTER TABLE fact_orders ADD INDEX idx_fact_status (order_status_code);
ALTER TABLE fact_orders ADD INDEX idx_fact_date_purch (purchase_date_key);

-- FACT_ORDER_ITEMS
CREATE TABLE fact_order_items AS
SELECT 
    oi.order_id,
    oi.order_item_id,
    oi.product_id,
    oi.seller_id,
    o.customer_id,
    CAST(DATE_FORMAT(o.order_purchase_timestamp, '%Y%m%d') AS UNSIGNED) AS purchase_date_key,
    
    -- ĐƯA CỘT SHIPPING LIMIT DATE VÀO ĐỂ PHÂN TÍCH SLA SELLER
    oi.shipping_limit_date, 
    
    oi.price,
    oi.freight_value,
    oi.total_price
FROM order_items_cleaned oi
LEFT JOIN orders_cleaned o 
    ON oi.order_id = o.order_id;
    
-- Gán Khóa chính phức hợp (Composite Primary Key)
ALTER TABLE fact_order_items 
ADD PRIMARY KEY (order_id, order_item_id);

-- Tạo các INDEX cho Khóa ngoại để tối ưu hóa tốc độ
ALTER TABLE fact_order_items ADD INDEX idx_items_prod (product_id);
ALTER TABLE fact_order_items ADD INDEX idx_items_sell (seller_id);
ALTER TABLE fact_order_items ADD INDEX idx_items_cust (customer_id);
ALTER TABLE fact_order_items ADD INDEX idx_items_date (purchase_date_key);


-- FACT_PAYMENTS
CREATE TABLE fact_payments AS
SELECT 
    op.order_id,
    op.payment_sequential,   -- Số thứ tự lượt thanh toán của đơn đó (1, 2, 3...)
    o.customer_id,            -- Kéo từ bảng orders sang để biết ai trả tiền
    
    -- CHUYỂN ĐỔI NGÀY MUA SANG KHÓA SỐ (INT) ĐỂ KẾT NỐI VỚI dim_date
    -- Giúp bạn phân tích dòng tiền đổ về theo Năm/Tháng/Quý trên Dashboard
    CAST(DATE_FORMAT(o.order_purchase_timestamp, '%Y%m%d') AS UNSIGNED) AS payment_date_key,
    
    -- CÁC PHÂN LOẠI VÀ CHỈ SỐ THANH TOÁN
    op.payment_type,          -- credit_card, boleto, voucher, debit_card...
    op.payment_installments,  -- Số kỳ trả góp (Ví dụ: khách chọn trả góp 12 tháng)
    op.payment_value          -- Số tiền thực tế thanh toán của lượt này

FROM payments_cleaned op
LEFT JOIN orders_cleaned o 
    ON op.order_id = o.order_id;
    
-- Gán Khóa chính phức hợp (Composite Primary Key)
ALTER TABLE fact_payments 
ADD PRIMARY KEY (order_id, payment_sequential);

-- Tạo các INDEX cho Khóa ngoại để tối ưu hóa tốc độ truy vấn
ALTER TABLE fact_payments ADD INDEX idx_pay_cust (customer_id);
ALTER TABLE fact_payments ADD INDEX idx_pay_date (payment_date_key);
ALTER TABLE fact_payments ADD INDEX idx_pay_type (payment_type);


-- FACT_REVIEWS
CREATE TABLE fact_reviews AS
SELECT 
    r.review_id,
    r.order_id,
    o.customer_id,            -- Kéo sang để biết khách hàng nào đánh giá
    
    -- CHUYỂN ĐỔI NGÀY ĐÁNH GIÁ SANG KHÓA SỐ (INT) ĐỂ JOIN VỚI dim_date
    CAST(DATE_FORMAT(r.review_answer_timestamp, '%Y%m%d') AS UNSIGNED) AS review_date_key,
    
    -- MỐC THỜI GIAN GỐC (DẠNG DATETIME)
    r.review_creation_date,    -- Ngày hệ thống gửi yêu cầu đánh giá cho khách
    r.review_answer_timestamp, -- Ngày giờ thực tế khách bấm gửi đánh giá
    
    -- CHỈ SỐ ĐO LƯỜNG SỰ HÀI LÒNG
    r.review_score             -- Điểm số từ 1 đến 5 sao

FROM reviews_cleaned r
LEFT JOIN orders_cleaned o 
    ON r.order_id = o.order_id;
    
-- Gán PRIMARY KEY
ALTER TABLE fact_reviews ADD PRIMARY KEY (review_id,order_id);

-- Tạo các INDEX cho Khóa ngoại để tối ưu hóa tốc độ truy vấn
ALTER TABLE fact_reviews ADD INDEX idx_rev_order (order_id);
ALTER TABLE fact_reviews ADD INDEX idx_rev_cust (customer_id);
ALTER TABLE fact_reviews ADD INDEX idx_rev_date (review_date_key);
ALTER TABLE fact_reviews ADD INDEX idx_rev_score (review_score);