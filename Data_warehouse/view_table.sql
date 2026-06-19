-- ============================================================================
-- 1. VIEW TỔNG QUAN DOANH THU & TĂNG TRƯỞNG (Bổ sung ngành hàng để tránh lỗi lặp số)
-- ============================================================================
CREATE OR REPLACE VIEW vw_executive_sales_perf AS
SELECT 
    fo.purchase_date_key AS date_key,
    p.category, -- Bổ sung khóa liên kết ngành hàng trực tiếp vào đây
    COUNT(DISTINCT fo.order_id) AS total_orders,
    COUNT(DISTINCT fo.customer_id) AS total_active_customers,
    ROUND(SUM(foi.price), 2) AS product_revenue,
    ROUND(SUM(foi.freight_value), 2) AS total_freight,
    ROUND(SUM(foi.total_price), 2) AS gross_revenue
FROM fact_orders fo
JOIN fact_order_items foi ON fo.order_id = foi.order_id
JOIN dim_product p ON foi.product_id = p.product_id -- JOIN thêm để lấy ngành hàng
GROUP BY fo.purchase_date_key, p.category;


-- ============================================================================
-- 2. VIEW VẬN HÀNH & CHUỖI CUNG ỨNG (Bổ sung Khóa để kết nối chéo sang Customer & Seller)
-- ============================================================================
CREATE OR REPLACE VIEW vw_logistics_delivery_perf AS
SELECT 
    fo.order_id,
    fo.purchase_date_key AS date_key,
    c.customer_id,
    c.customer_unique_id, 
    foi.seller_id,        
    c.customer_state,
    s.seller_state,
    fo.delivery_days AS actual_delivery_days,
    fo.estimated_days AS estimated_delivery_days,
    fo.delta_estimated_vs_actual_days AS days_deviation,
    fo.is_delivered_on_time,
    -- BỔ SUNG TRƯỜNG CHI PHÍ VẬN CHUYỂN VÀO ĐÂY:
    foi.freight_value AS freight_value 
FROM fact_orders fo
JOIN fact_order_items foi ON fo.order_id = foi.order_id
JOIN dim_customer c ON fo.customer_id = c.customer_id
JOIN dim_seller s ON foi.seller_id = s.seller_id;

-- ============================================================================
-- 3. VIEW CHÂN DUNG KHÁCH HÀNG & THỊ TRƯỜNG
-- ============================================================================
-- 3.1. Phục vụ riêng cho trang bản đồ nhiệt (Bổ sung date_key để lọc thời gian trên Map)
CREATE OR REPLACE VIEW vw_customer_geo_analytics AS
SELECT 
    fo.purchase_date_key AS date_key, -- Thêm ngày để sếp lọc Map theo Năm/Tháng
    c.customer_state,
    c.customer_city,
    AVG(c.customer_lat) AS avg_latitude, 
    AVG(c.customer_lng) AS avg_longitude, 
    COUNT(DISTINCT fo.order_id) AS total_orders,
    COUNT(DISTINCT c.customer_unique_id) AS unique_customers,
    ROUND(SUM(foi.total_price), 2) AS total_spend
FROM fact_orders fo
JOIN dim_customer c ON fo.customer_id = c.customer_id
JOIN fact_order_items foi ON fo.order_id = foi.order_id
GROUP BY fo.purchase_date_key, c.customer_state, c.customer_city;

-- 3.2. Dữ liệu thô phục vụ bài toán phân khúc RFM (Giữ nguyên cấu trúc chuẩn)
CREATE OR REPLACE VIEW vw_customer_rfm_raw AS
SELECT 
    c.customer_unique_id, -- Sẽ làm khóa chính nối với bảng Logistics/Sales
    MAX(fo.purchase_date_key) AS last_purchase_date_key, 
    COUNT(DISTINCT fo.order_id) AS total_orders,         
    ROUND(SUM(foi.total_price), 2) AS total_monetary     
FROM fact_orders fo
JOIN dim_customer c ON fo.customer_id = c.customer_id
JOIN fact_order_items foi ON fo.order_id = foi.order_id
GROUP BY c.customer_unique_id;


-- ============================================================================
-- 4. VIEW QUẢN LÝ ĐỐI TÁC & SẢN PHẨM
-- ============================================================================
-- 4.1. Hiệu suất ngành hàng (Bổ sung date_key để sếp chọn Quý/Tháng thì bảng Matrix tự nhảy số)
CREATE OR REPLACE VIEW vw_product_category_perf AS
SELECT 
    fo.purchase_date_key AS date_key, -- Thêm ngày để Matrix ăn theo bộ lọc Slicer
    p.category,                       -- Khóa chính để map dữ liệu
    COUNT(foi.order_id) AS total_items_sold,
    ROUND(SUM(foi.total_price), 2) AS total_revenue,
    ROUND(AVG(fr.review_score), 2) AS avg_review_score
FROM fact_order_items foi
JOIN fact_orders fo ON foi.order_id = fo.order_id -- JOIN thêm để lấy ngày mua
JOIN dim_product p ON foi.product_id = p.product_id
LEFT JOIN fact_reviews fr ON foi.order_id = fr.order_id
GROUP BY fo.purchase_date_key, p.category;

-- 4.2. Kiểm soát chất lượng đối tác bán hàng (Giữ nguyên cấu trúc chuẩn)
CREATE OR REPLACE VIEW vw_seller_quality_rating AS
SELECT 
    s.seller_id, -- Sẽ làm khóa chính nối vào hệ thống
    s.seller_city,
    s.seller_state,
    COUNT(DISTINCT foi.order_id) AS total_orders_handled,
    ROUND(SUM(foi.total_price), 2) AS total_sales,
    ROUND(AVG(fr.review_score), 2) AS avg_seller_rating
FROM dim_seller s
JOIN fact_order_items foi ON s.seller_id = foi.seller_id
LEFT JOIN fact_reviews fr ON foi.order_id = fr.order_id
GROUP BY s.seller_id, s.seller_city, s.seller_state;