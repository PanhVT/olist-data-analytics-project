import pandas as pd
import numpy as np
import os
import warnings
warnings.filterwarnings("ignore")

# Config
DATA_DIR = "./data"
OUTPUT_DIR = "./data_cleaned"
os.makedirs(OUTPUT_DIR, exist_ok=True)

# Helper function
def load(filename: str) -> pd.DataFrame:
    path = os.path.join(DATA_DIR, filename)
    df = pd.read_csv(path)
    print(f" Loaded: {filename} -> Shape: {df.shape}")
    return df

def fix_zip(series: pd.Series, name: str) -> pd.Series:
    """Ép sang string và zfill(5) để khôi phục số 0 đầu bị mất do pandas đọc int."""
    fixed = series.astype(str).str.zfill(5)
    restored = (series.astype(str).str.len() < 5).sum()
    print(f"[{name}] zip khôi phục số 0 đầu: {restored} dòng")
    return fixed

def normalize_city(series: pd.Series) -> pd.Series:
    """Lowercase + strip + bỏ dấu accent."""
    return (series
            .str.strip()
            .str.lower()
            .str.normalize("NFKD")
            .str.encode("ascii", errors="ignore")
            .str.decode("ascii"))

def save(df: pd.DataFrame, filename: str) -> None:
    out = os.path.join(OUTPUT_DIR, filename)
    df.to_csv(out, index=False)
    print(f"  → Saved: {out}  shape {df.shape}")
 

# 1. ORDERS

def clean_orders() -> pd.DataFrame:
    df = load("olist_orders_dataset.csv")

    # Convert dates
    date_cols =  [
        "order_purchase_timestamp",
        "order_approved_at",
        "order_delivered_carrier_date",
        "order_delivered_customer_date",
        "order_estimated_delivery_date",
    ]

    for col in date_cols:
        df[col] = pd.to_datetime(df[col], errors="coerce")

    # Điền missing values cho các cột datetime không bắt buộc
    # order_approved_at & delivery dates có thể null khi đơn chưa hoàn thành
    # → Giữ NaT là hợp lý; không impute tuỳ tiện

    # Chuẩn hoá order_status về lowercase
    df["order_status"] = df["order_status"].str.strip().str.lower()

 
    # Tính thêm 2 cột thời gian
    df["delivery_days"] = (df["order_delivered_customer_date"] - df["order_purchase_timestamp"]).dt.days
    df["estimated_days"] = (df["order_estimated_delivery_date"] - df["order_purchase_timestamp"]).dt.days

    # Set NaN cho giá trị âm (logic sai: giao trước khi đặt)
    # EDA xác nhận: không có dòng nào vi phạm → print để xác minh
    for col in ["delivery_days", "estimated_days"]:
        neg = df[col] < 0
        print(f"[orders] {col} âm: {neg.sum()} dòng → set NaN")
        df.loc[neg, col] = np.nan
 
    save(df, "orders_cleaned.csv")
    return df

# 2. ORDERS ITEMS
def clean_order_items() -> pd.DataFrame:
    df = load("olist_order_items_dataset.csv")

    # shipping_limit_date -> datetime
    df["shipping_limit_date"] = pd.to_datetime(df["shipping_limit_date"], errors="coerce")

    # Tạo cột total_price
    df["total_price"] = (df["price"] + df["freight_value"]).round(2)

    save(df, "order_items_cleaned.csv")
    return df


# 3. ORDERS PAYMENTS

def clean_payments() -> pd.DataFrame:
    df = load("olist_order_payments_dataset.csv")
 
    # Xoá 3 dòng not_defined — EDA xác nhận có đúng 3 dòng
    before = len(df)
    df = df[df["payment_type"] != "not_defined"]
    print(f"[payments] Đã xoá {before - len(df)} dòng payment_type='not_defined'")
 
    save(df, "payments_cleaned.csv")
    return df

# 4.ORDERS REVIEWS

def clean_reviews() -> pd.DataFrame:
    df = load("olist_order_reviews_dataset.csv")
 
    # Parse datetime
    for col in ["review_creation_date", "review_answer_timestamp"]:
        df[col] = pd.to_datetime(df[col], errors="coerce")
 
    # 4-b. Điền chuỗi rỗng cho null text
    for col in ["review_comment_title", "review_comment_message"]:
        n_null = df[col].isnull().sum()
        df[col] = df[col].fillna("").str.strip()
        print(f"[reviews] Điền '' cho {n_null} null trong '{col}'")
 
    save(df, "reviews_cleaned.csv")
    return df

# 5.CUSTOMERS

def clean_customers() -> pd.DataFrame:
    df = load("olist_customers_dataset.csv")
 
    # Khôi phục số 0 đầu zip bị mất do pandas đọc int
    # EDA: 23995 dòng có zip 4 chữ số
    df["customer_zip_code_prefix"] = fix_zip(df["customer_zip_code_prefix"], "customers")
 
    # Chuẩn hoá state (uppercase) — EDA xác nhận state đã chuẩn
    df["customer_state"] = df["customer_state"].str.strip().str.upper()
 
    save(df, "customers_cleaned.csv")
    return df

# 6. SELLERS

def clean_sellers() -> pd.DataFrame:
    df = load("olist_sellers_dataset.csv")
 
    # Khôi phục số 0 đầu zip
    # EDA: 1027 dòng có zip 4 chữ số
    df["seller_zip_code_prefix"] = fix_zip(df["seller_zip_code_prefix"], "sellers")
 
    # Chuẩn hoá city — EDA: 611 → 609 (giảm 2 do viết khác nhau)
    before = df["seller_city"].nunique()
    df["seller_city"] = normalize_city(df["seller_city"])
    after = df["seller_city"].nunique()
    print(f"[sellers] seller_city: {before} → {after} unique (giảm {before - after})")
 
    # Chuẩn hoá state
    df["seller_state"] = df["seller_state"].str.strip().str.upper()
 
    save(df, "sellers_cleaned.csv")
    return df

# 7. PRODUCTS

def clean_products(category_translation: pd.DataFrame) -> pd.DataFrame:
    df = load("olist_products_dataset.csv")
 
    # Điền "unknown" cho null (product_category_name bị null)
    df["product_category_name"] = df["product_category_name"].fillna("unknown")
 
    # Điền median cho numeric cols null
    # EDA: product_name/description/photos/category null 610 (1.85%)
    #      product_weight/length/height/width null 2 (0.01%)
    numeric_cols = [
        "product_name_lenght",
        "product_description_lenght",
        "product_photos_qty",
        "product_weight_g",
        "product_length_cm",
        "product_height_cm",
        "product_width_cm",
    ]
    for col in numeric_cols:
        n_null = df[col].isnull().sum()
        if n_null > 0:
            median_val = df[col].median()
            df[col] = df[col].fillna(median_val)
            print(f"[products] Điền median={median_val:.2f} cho {n_null} null trong '{col}'")
 
    # 7-e. Tạo cột product_volume_cm3 (derived)
    df["product_volume_cm3"] = (
        df["product_length_cm"] * df["product_height_cm"] * df["product_width_cm"]
    )
 
    save(df, "products_cleaned.csv")
    return df


# 8. GEOLOCATION
def clean_geolocation() -> pd.DataFrame:
    df = load("olist_geolocation_dataset.csv")
 
    # Lọc 31 toạ độ ngoài Brazil bounding box
    # EDA xác nhận: 31 dòng (~0.003%) → lọc bỏ hoàn toàn
    before = len(df)
    df = df[
        df["geolocation_lat"].between(-33.75, 5.27) &
        df["geolocation_lng"].between(-73.99, -32.39)
    ]
    print(f"[geolocation] Xoá {before - len(df)} toạ độ ngoài Brazil")
 
    # Chuẩn hoá city
    #  EDA: 8011 → 5967 unique (giảm 2044 do viết khác nhau)
    before_city = df["geolocation_city"].nunique()
    df["geolocation_city"] = normalize_city(df["geolocation_city"])
    after_city = df["geolocation_city"].nunique()
    print(f"[geolocation] geolocation_city: {before_city} → {after_city} unique (giảm {before_city - after_city})")
 
    # Khôi phục số 0 đầu zip
    # EDA: 245733 dòng có zip 4 chữ số
    df["geolocation_zip_code_prefix"] = fix_zip(df["geolocation_zip_code_prefix"], "geolocation")
 
    # Drop duplicate zip+lat+lng
    before_dup = len(df)
    df = df.drop_duplicates(subset=["geolocation_zip_code_prefix",
                                    "geolocation_lat",
                                    "geolocation_lng"])
    print(f"[geolocation] Dropped {before_dup - len(df)} duplicate zip+lat+lng rows")
 
    save(df, "geolocation_cleaned.csv")
    return df

# 9. CATEGORY TRANSLATION
def clean_category_translation() -> pd.DataFrame:
    df = load("product_category_name_translation.csv")

    # EDA phát hiện 2 category trong products không có trong translation
    missing_cats = pd.DataFrame([
        {"product_category_name": "pc_gamer",
         "product_category_name_english": "pc gamer"},
        {"product_category_name": "portateis_cozinha_e_preparadores_de_alimentos",
         "product_category_name_english": "portable kitchen and food preparers"},
    ])
    df = pd.concat([df, missing_cats], ignore_index=True)
    print(f"[category_translation] Thêm 2 category thiếu → tổng {len(df)} categories")
 
    save(df, "category_translation_cleaned.csv")
    return df


# MAIN
if __name__ == "__main__":
    print("  OLIST DATA CLEANING PIPELINE — START")
 
    cat_trans = clean_category_translation()
    orders    = clean_orders()
    items     = clean_order_items()
    payments  = clean_payments()
    reviews   = clean_reviews()
    customers = clean_customers()
    sellers   = clean_sellers()
    products  = clean_products(cat_trans)
    geo       = clean_geolocation()

    print("  CLEANING COMPLETE — Files saved to:", OUTPUT_DIR)

 