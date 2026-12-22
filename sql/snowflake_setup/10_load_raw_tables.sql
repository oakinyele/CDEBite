-- ============================================================
-- CDEBite Data Warehouse
-- Layer: RAW
-- Source: PostgreSQL
-- Dataset: USERS
-- Description: Load Parquet data from the S3 external stage.
-- ============================================================

COPY INTO CDEBITE_DW.RAW.USERS
FROM @CDEBITE_DW.RAW.CDEBITE_POSTGRES_STAGE/users/
FILE_FORMAT = (
    FORMAT_NAME = 'CDEBITE_DW.RAW.CDEBITE_PARQUET_FORMAT'
)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = ABORT_STATEMENT;

-- ============================================================
-- Source: PostgreSQL
-- Dataset: RESTAURANTS
-- Expected records: 120
-- ============================================================

COPY INTO CDEBITE_DW.RAW.RESTAURANTS
FROM @CDEBITE_DW.RAW.CDEBITE_POSTGRES_STAGE/restaurants/
FILE_FORMAT = (
    FORMAT_NAME = 'CDEBITE_DW.RAW.CDEBITE_PARQUET_FORMAT'
)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = ABORT_STATEMENT;

-- ============================================================
-- 3. LOAD ORDERS
-- Source: PostgreSQL
-- S3 path: postgres/orders/
-- ============================================================

COPY INTO CDEBITE_DW.RAW.ORDERS
FROM @CDEBITE_DW.RAW.CDEBITE_POSTGRES_STAGE/orders/
FILE_FORMAT = (
    FORMAT_NAME = 'CDEBITE_DW.RAW.CDEBITE_PARQUET_FORMAT'
)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = ABORT_STATEMENT;

-- ============================================================
-- 4. LOAD ORDER_ITEMS
-- Source: PostgreSQL
-- S3 path: postgres/order_items/
-- ============================================================

COPY INTO CDEBITE_DW.RAW.ORDER_ITEMS
FROM @CDEBITE_DW.RAW.CDEBITE_POSTGRES_STAGE/order_items/
FILE_FORMAT = (
    FORMAT_NAME = 'CDEBITE_DW.RAW.CDEBITE_PARQUET_FORMAT'
)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = ABORT_STATEMENT;

-- ============================================================
-- 5. LOAD PAYMENTS
-- Source: PostgreSQL
-- S3 path: postgres/payments/
-- ============================================================

COPY INTO CDEBITE_DW.RAW.PAYMENTS
FROM @CDEBITE_DW.RAW.CDEBITE_POSTGRES_STAGE/payments/
FILE_FORMAT = (
    FORMAT_NAME = 'CDEBITE_DW.RAW.CDEBITE_PARQUET_FORMAT'
)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = ABORT_STATEMENT;


-- ============================================================
-- 6. LOAD COURIERS
-- Source: PostgreSQL
-- S3 path: postgres/couriers/
-- ============================================================

COPY INTO CDEBITE_DW.RAW.COURIERS
FROM @CDEBITE_DW.RAW.CDEBITE_POSTGRES_STAGE/couriers/
FILE_FORMAT = (
    FORMAT_NAME = 'CDEBITE_DW.RAW.CDEBITE_PARQUET_FORMAT'
)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = ABORT_STATEMENT;

-- ============================================================
-- 7. LOAD COURIER_SHIFTS
-- Source: Google Sheets
-- ============================================================

COPY INTO CDEBITE_DW.RAW.COURIER_SHIFTS
FROM @CDEBITE_DW.RAW.CDEBITE_GOOGLE_SHEETS_STAGE/cdebite_google_sheets_courier_shifts/Sheet1/
FILE_FORMAT = (
    FORMAT_NAME = 'CDEBITE_DW.RAW.CDEBITE_PARQUET_FORMAT'
)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = ABORT_STATEMENT;

-- ============================================================
-- 8. LOAD MARKETING_PROMOS
-- Source: Google Sheets
-- ============================================================

COPY INTO CDEBITE_DW.RAW.MARKETING_PROMOS
FROM @CDEBITE_DW.RAW.CDEBITE_GOOGLE_SHEETS_STAGE/cdebite_google_sheets_marketing/Sheet1/
FILE_FORMAT = (
    FORMAT_NAME = 'CDEBITE_DW.RAW.CDEBITE_PARQUET_FORMAT'
)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = ABORT_STATEMENT;

-- ============================================================
-- 9. LOAD RESTAURANT_CONTRACTS
-- Source: Google Sheets
-- ============================================================

COPY INTO CDEBITE_DW.RAW.RESTAURANT_CONTRACTS
FROM @CDEBITE_DW.RAW.CDEBITE_GOOGLE_SHEETS_STAGE/cdebite_google_sheets_restaurant_contracts/Sheet1/
FILE_FORMAT = (
    FORMAT_NAME = 'CDEBITE_DW.RAW.CDEBITE_PARQUET_FORMAT'
)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = ABORT_STATEMENT;

-- ============================================================
-- 10. LOAD SUPPORT_REFUNDS
-- Source: Google Sheets
-- ============================================================

COPY INTO CDEBITE_DW.RAW.SUPPORT_REFUNDS
FROM @CDEBITE_DW.RAW.CDEBITE_GOOGLE_SHEETS_STAGE/cdebite_google_sheets_support_refunds/Sheet1/
FILE_FORMAT = (
    FORMAT_NAME = 'CDEBITE_DW.RAW.CDEBITE_PARQUET_FORMAT'
)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = ABORT_STATEMENT;

-- ============================================================
-- 11. LOAD APP_EVENTS
-- Source: S3 Bronze (Python/Boto3 ingestion)
-- S3 path: telemetry/app_events/
-- ============================================================

COPY INTO CDEBITE_DW.RAW.APP_EVENTS
FROM @CDEBITE_DW.RAW.CDEBITE_TELEMETRY_STAGE/app_events/
FILE_FORMAT = (
    FORMAT_NAME = 'CDEBITE_DW.RAW.CDEBITE_PARQUET_FORMAT'
)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = ABORT_STATEMENT;


-- ============================================================
-- 12. LOAD DRIVER_GPS_PINGS
-- Source: S3 Bronze (Python/Boto3 ingestion)
-- S3 path: telemetry/driver_gps_pings/
-- ============================================================

COPY INTO CDEBITE_DW.RAW.DRIVER_GPS_PINGS
FROM @CDEBITE_DW.RAW.CDEBITE_TELEMETRY_STAGE/driver_gps_pings/
FILE_FORMAT = (
    FORMAT_NAME = 'CDEBITE_DW.RAW.CDEBITE_PARQUET_FORMAT'
)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = ABORT_STATEMENT;