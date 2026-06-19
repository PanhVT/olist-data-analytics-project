-- D:/Downloads/project_folder/data_cleaned/customers_cleaned.csv

CREATE TABLE customers_cleaned (
customer_id               VARCHAR(32)  NOT NULL,
    customer_unique_id        VARCHAR(32)  NOT NULL,
    customer_zip_code_prefix  CHAR(5)      NOT NULL,
    customer_city             VARCHAR(100) NOT NULL,
    customer_state            CHAR(2)      NOT NULL,

    PRIMARY KEY (customer_id)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/data_cleaned/customers_cleaned.csv'   
INTO TABLE customers_cleaned                          
FIELDS TERMINATED BY ','                        
ENCLOSED BY '"'                               
LINES TERMINATED BY '\r\n'                             
IGNORE 1 ROWS;                     

CREATE TABLE geolocation_cleaned (
    geolocation_zip_code_prefix   CHAR(5)        NOT NULL,
    geolocation_lat               DECIMAL(20,15)   NOT NULL,
    geolocation_lng               DECIMAL(20,15)   NOT NULL,
    geolocation_city              VARCHAR(100)   NOT NULL,
    geolocation_state             CHAR(2)        NOT NULL,

    PRIMARY KEY (geolocation_zip_code_prefix, geolocation_lat, geolocation_lng)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/data_cleaned/geolocation_cleaned.csv'   
INTO TABLE geolocation_cleaned                          
FIELDS TERMINATED BY ','                        
ENCLOSED BY '"'                               
LINES TERMINATED BY '\r\n'                             
IGNORE 1 ROWS;

CREATE TABLE sellers_cleaned (
    seller_id                 VARCHAR(32)    NOT NULL,
    seller_zip_code_prefix    CHAR(5)        NOT NULL,
    seller_city               VARCHAR(100)   NOT NULL,
    seller_state              CHAR(2)        NOT NULL,

    PRIMARY KEY (seller_id)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/data_cleaned/sellers_cleaned.csv'   
INTO TABLE sellers_cleaned                          
FIELDS TERMINATED BY ','                        
ENCLOSED BY '"'                               
LINES TERMINATED BY '\r\n'                             
IGNORE 1 ROWS;


-- 3. PRODUCTS
CREATE TABLE products_cleaned (
    product_id                        VARCHAR(32)    NOT NULL,
    product_category_name             VARCHAR(100),
    product_name_lenght               INT,
    product_description_lenght        INT,
    product_photos_qty                INT,
    product_weight_g                  DECIMAL(10,2),
    product_length_cm                 DECIMAL(10,2),
    product_height_cm                 DECIMAL(10,2),
    product_width_cm                  DECIMAL(10,2),
    product_volume_cm3                DECIMAL(15,2),

    PRIMARY KEY (product_id)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/data_cleaned/products_cleaned.csv'   
INTO TABLE products_cleaned                          
FIELDS TERMINATED BY ','                        
ENCLOSED BY '"'                               
LINES TERMINATED BY '\r\n'                             
IGNORE 1 ROWS;

-- 4. ORDERS
CREATE TABLE orders_cleaned (
    order_id                        VARCHAR(255)     NOT NULL,
    customer_id                     VARCHAR(255)     NOT NULL,
    order_status                    VARCHAR(20)     NOT NULL,
    order_purchase_timestamp        DATETIME        NOT NULL,
    order_approved_at               DATETIME,
    order_delivered_carrier_date    DATETIME,
    order_delivered_customer_date   DATETIME,
    order_estimated_delivery_date   DATETIME        NOT NULL,
    delivery_days                   INT,
    estimated_days                  INT,

    PRIMARY KEY (order_id),
    FOREIGN KEY (customer_id) REFERENCES customers_cleaned(customer_id)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/data_cleaned/orders_cleaned.csv'     
INTO TABLE orders_cleaned                             
FIELDS TERMINATED BY ','                           
ENCLOSED BY '"'                                 
LINES TERMINATED BY '\r\n'                                
IGNORE 1 ROWS
(      
    @v_order_id,       
    @v_customer_id,       
    @v_order_status,       
    @v_purchase_timestamp,       
    @v_approved_at,       
    @v_carrier_date,       
    @v_customer_date,       
    @v_estimated_delivery_date,      
    @v_delivery_days,      
    @v_estimated_days 
)  
SET       
    order_id = @v_order_id,      
    customer_id = @v_customer_id,      
    order_status = @v_order_status,      
    order_purchase_timestamp = @v_purchase_timestamp,           
    order_approved_at = IF(@v_approved_at = '', NULL, @v_approved_at),      
    order_delivered_carrier_date = IF(@v_carrier_date = '', NULL, @v_carrier_date),      
    order_delivered_customer_date = IF(@v_customer_date = '', NULL, @v_customer_date),           
    order_estimated_delivery_date = @v_estimated_delivery_date,           
    delivery_days = IF(@v_delivery_days = '', NULL, @v_delivery_days),      
    estimated_days = IF(@v_estimated_days = '', NULL, @v_estimated_days);
    

-- 5. ORDER ITEMS
CREATE TABLE order_items_cleaned (
    order_id              VARCHAR(32)    NOT NULL,
    order_item_id         INT            NOT NULL,
    product_id            VARCHAR(32)    NOT NULL,
    seller_id             VARCHAR(32)    NOT NULL,
    shipping_limit_date   DATETIME       NOT NULL,
    price                 DECIMAL(10,2)  NOT NULL,
    freight_value         DECIMAL(10,2)  NOT NULL,
    total_price           DECIMAL(10,2)  NOT NULL,

    PRIMARY KEY (order_id, order_item_id),
    FOREIGN KEY (order_id)   REFERENCES orders_cleaned(order_id),
    FOREIGN KEY (product_id) REFERENCES products_cleaned(product_id),
    FOREIGN KEY (seller_id)  REFERENCES sellers_cleaned(seller_id)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/data_cleaned/order_items_cleaned.csv'   
INTO TABLE order_items_cleaned                          
FIELDS TERMINATED BY ','                        
ENCLOSED BY '"'                               
LINES TERMINATED BY '\r\n'                             
IGNORE 1 ROWS;

-- 6. ORDER PAYMENTS
CREATE TABLE payments_cleaned (
    order_id                VARCHAR(32)    NOT NULL,
    payment_sequential      INT            NOT NULL,
    payment_type            VARCHAR(20)    NOT NULL,
    payment_installments    INT            NOT NULL,
    payment_value           DECIMAL(10,2)  NOT NULL,

    PRIMARY KEY (order_id, payment_sequential),
    FOREIGN KEY (order_id) REFERENCES orders_cleaned(order_id)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/data_cleaned/payments_cleaned.csv'   
INTO TABLE payments_cleaned                          
FIELDS TERMINATED BY ','                        
ENCLOSED BY '"'                               
LINES TERMINATED BY '\r\n'                             
IGNORE 1 ROWS;

-- 7. ORDER REVIEWS
CREATE TABLE reviews_cleaned (
    review_id                 VARCHAR(32)    NOT NULL,
    order_id                  VARCHAR(32)    NOT NULL,
    review_score              TINYINT        NOT NULL,
    review_comment_title      VARCHAR(255)   NOT NULL DEFAULT '',
    review_comment_message    TEXT,
    review_creation_date      DATETIME,
    review_answer_timestamp   DATETIME,

    PRIMARY KEY (review_id, order_id),
    FOREIGN KEY (order_id) REFERENCES orders_cleaned(order_id)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/data_cleaned/reviews_cleaned.csv'   
INTO TABLE reviews_cleaned                          
FIELDS TERMINATED BY ','                        
ENCLOSED BY '"'                               
LINES TERMINATED BY '\r\n'                             
IGNORE 1 ROWS;
    
