-- Tạo index cho bảng khách hàng
ALTER TABLE customers_cleaned 
ADD INDEX idx_cust_zip (customer_zip_code_prefix);

-- Tạo index cho bảng tọa độ 
ALTER TABLE geolocation_cleaned 
ADD INDEX idx_geo_zip (geolocation_zip_code_prefix);

CREATE TABLE dim_customer AS 
WITH geo_avg AS (
    SELECT 
        geolocation_zip_code_prefix,
        AVG(geolocation_lat) AS customer_lat,
        AVG(geolocation_lng) AS customer_lng
    FROM geolocation_cleaned
    GROUP BY geolocation_zip_code_prefix
)
SELECT 
    c.customer_id,
    c.customer_unique_id,
    c.customer_zip_code_prefix,
    c.customer_city,
    c.customer_state,
    g.customer_lat,
    g.customer_lng
FROM customers_cleaned c
LEFT JOIN geo_avg g 
    ON c.customer_zip_code_prefix = g.geolocation_zip_code_prefix;
    
ALTER TABLE dim_customer 
ADD PRIMARY KEY (customer_id);

ALTER TABLE sellers_cleaned ADD INDEX idx_sel_zip (seller_zip_code_prefix);

-- 1. Tạo bảng dim_seller tối ưu bằng CTE (Tính tọa độ trung bình trước khi JOIN)
CREATE TABLE dim_seller AS 
WITH geo_avg AS (
    SELECT 
        geolocation_zip_code_prefix,
        AVG(geolocation_lat) AS seller_lat,
        AVG(geolocation_lng) AS seller_lng
    FROM geolocation_cleaned
    GROUP BY geolocation_zip_code_prefix
)


SELECT 
    s.seller_id,
    s.seller_zip_code_prefix,
    s.seller_city,
    s.seller_state,
    g.seller_lat,
    g.seller_lng
FROM sellers_cleaned s
LEFT JOIN geo_avg g 
    ON s.seller_zip_code_prefix = g.geolocation_zip_code_prefix;


-- 2. Gán Primary Key cho bảng dim_seller
ALTER TABLE dim_seller 
ADD PRIMARY KEY (seller_id);

CREATE TABLE dim_product AS
SELECT
    p.product_id,
    t.product_category_name_english AS category,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm,
    p.product_volume_cm3,
    p.product_photos_qty
	
FROM products_cleaned p
LEFT JOIN category_translation_cleaned t
    ON p.product_category_name = t.product_category_name;
    
ALTER TABLE dim_product ADD PRIMARY KEY (product_id);

CREATE TABLE dim_date (
    date_key INT PRIMARY KEY,                  -- Ví dụ: 20160101
    full_date DATE NOT NULL,                   -- Ví dụ: 2016-01-01
    year INT NOT NULL,                         -- Ví dụ: 2016
    quarter INT NOT NULL,                      -- Số từ 1-4
    quarter_name CHAR(2) NOT NULL,             -- Q1, Q2, Q3, Q4
    month INT NOT NULL,                        -- Số từ 1-12
    month_name VARCHAR(15) NOT NULL,           -- January, February...
    week_of_year INT NOT NULL,                 -- Tuần thứ mười mấy trong năm
    day_of_month INT NOT NULL,                 -- Ngày trong tháng (1-31)
    day_of_week INT NOT NULL,                  -- 1 (Chủ Nhật) đến 7 (Thứ Bảy) theo chuẩn MySQL
    day_name VARCHAR(15) NOT NULL,             -- Sunday, Monday...
    is_weekend TINYINT(1) NOT NULL,            -- 1: Cuối tuần, 0: Ngày thường
    is_ecom_double_day TINYINT(1) DEFAULT 0    -- 1: Ngày đôi (11/11, 12/12...), 0: Ngày thường
);

DELIMITER $$

CREATE PROCEDURE PopulateDimDate(IN start_date DATE, IN end_date DATE)
BEGIN
    DECLARE current_dt DATE;
    SET current_dt = start_date;
    
    -- Vòng lặp chạy từ ngày bắt đầu đến ngày kết thúc
    WHILE current_dt <= end_date DO
        INSERT INTO dim_date (
            date_key,
            full_date,
            year,
            quarter,
            quarter_name,
            month,
            month_name,
            week_of_year,
            day_of_month,
            day_of_week,
            day_name,
            is_weekend,
            is_ecom_double_day
        ) VALUES (
            -- 1. date_key: Chuyển định dạng về dạng số YYYYMMDD
            CAST(DATE_FORMAT(current_dt, '%Y%m%d') AS UNSIGNED),
            -- 2. full_date
            current_dt,
            -- 3. year
            YEAR(current_dt),
            -- 4. quarter
            QUARTER(current_dt),
            -- 5. quarter_name
            CONCAT('Q', QUARTER(current_dt)),
            -- 6. month
            MONTH(current_dt),
            -- 7. month_name
            MONTHNAME(current_dt),
            -- 8. week_of_year
            WEEK(current_dt, 3), -- Chuẩn ISO week
            -- 9. day_of_month
            DAYOFMONTH(current_dt),
            -- 10. day_of_week
            DAYOFWEEK(current_dt),
            -- 11. day_name
            DAYNAME(current_dt),
            -- 12. is_weekend: Nếu là Thứ 7 (7) hoặc Chủ Nhật (1) thì ghi nhận là 1
            IF(DAYOFWEEK(current_dt) IN (1, 7), 1, 0),
            -- 13. is_ecom_double_day: Kiểm tra nếu Ngày trùng với Tháng (ví dụ: 11/11, 12/12)
            IF(DAYOFMONTH(current_dt) = MONTH(current_dt), 1, 0)
        );
        
        -- Nhảy sang ngày tiếp theo
        SET current_dt = DATE_ADD(current_dt, INTERVAL 1 DAY);
    END WHILE;
END$$

DELIMITER ;

-- Gọi thủ tục để đổ dữ liệu vào bảng
CALL PopulateDimDate('2016-01-01', '2018-12-31');
SELECT * FROM dim_date LIMIT 10;
DROP PROCEDURE IF EXISTS PopulateDimDate;


-- DIM ORDER STATUS
CREATE TABLE dim_order_status (
    status_id    TINYINT      NOT NULL AUTO_INCREMENT,
    status_name  VARCHAR(20)  NOT NULL,
    PRIMARY KEY (status_id)
);

INSERT INTO dim_order_status (status_name)
SELECT DISTINCT order_status
FROM orders_cleaned
ORDER BY order_status;
