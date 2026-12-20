-- ============================================================
-- CDEBite Data Warehouse
-- Layer: RAW
-- Source: PostgreSQL
-- Dataset: USERS
-- Description: Raw landing table for PostgreSQL users data.
-- Airbyte metadata is retained for ingestion lineage.
-- ============================================================

CREATE TABLE CDEBITE_DW.RAW.USERS (
    _AIRBYTE_RAW_ID VARCHAR NOT NULL,
    _AIRBYTE_EXTRACTED_AT TIMESTAMP_LTZ NOT NULL,
    _AIRBYTE_META VARIANT NOT NULL,
    _AIRBYTE_GENERATION_ID NUMBER(38,0) NOT NULL,
    CITY VARCHAR,
    EMAIL VARCHAR,
    USER_ID VARCHAR,
    FULL_NAME VARCHAR,
    SIGNUP_AT TIMESTAMP_LTZ,
    UPDATED_AT TIMESTAMP_LTZ,
    PHONE_NUMBER VARCHAR,
    ACCOUNT_STATUS VARCHAR
);


-- ============================================================
-- Source: PostgreSQL
-- Dataset: RESTAURANTS
-- Description: Raw landing table for restaurant records.
-- ============================================================

CREATE TABLE CDEBITE_DW.RAW.RESTAURANTS (
    _AIRBYTE_RAW_ID VARCHAR NOT NULL,
    _AIRBYTE_EXTRACTED_AT TIMESTAMP_LTZ NOT NULL,
    _AIRBYTE_META VARIANT NOT NULL,
    _AIRBYTE_GENERATION_ID NUMBER(38,0) NOT NULL,
    CITY VARCHAR,
    LATITUDE FLOAT,
    IS_ACTIVE BOOLEAN,
    LONGITUDE FLOAT,
    CREATED_AT TIMESTAMP_LTZ,
    UPDATED_AT TIMESTAMP_LTZ,
    CUISINE_TYPE VARCHAR,
    RESTAURANT_ID VARCHAR,
    STREET_ADDRESS VARCHAR,
    RESTAURANT_NAME VARCHAR,
    AVG_PREP_TIME_MINS NUMBER(38,0)
);

-- ============================================================
-- 3. ORDERS
-- Source: PostgreSQL
-- S3 path: postgres/orders/
-- ============================================================

CREATE TABLE CDEBITE_DW.RAW.ORDERS (
    _AIRBYTE_RAW_ID VARCHAR NOT NULL,
    _AIRBYTE_EXTRACTED_AT TIMESTAMP_LTZ NOT NULL,
    _AIRBYTE_META VARIANT NOT NULL,
    _AIRBYTE_GENERATION_ID NUMBER(38,0) NOT NULL,

    USER_ID VARCHAR,
    ORDER_ID VARCHAR,
    PLACED_AT TIMESTAMP_LTZ,
    COURIER_ID VARCHAR,
    PROMO_CODE VARCHAR,
    UPDATED_AT TIMESTAMP_LTZ,
    CANCELLED_AT TIMESTAMP_LTZ,
    DELIVERED_AT TIMESTAMP_LTZ,
    DELIVERY_FEE FLOAT,
    ORDER_STATUS VARCHAR,
    PICKED_UP_AT TIMESTAMP_LTZ,
    PREPARING_AT TIMESTAMP_LTZ,
    TOTAL_AMOUNT FLOAT,
    RESTAURANT_ID VARCHAR,
    DISCOUNT_AMOUNT FLOAT,
    SUBTOTAL_AMOUNT FLOAT,
    DELIVERY_LATITUDE FLOAT,
    DELIVERY_LONGITUDE FLOAT
);

-- ============================================================
-- 4. ORDER_ITEMS
-- Source: PostgreSQL
-- S3 path: postgres/order_items/
-- ============================================================

CREATE TABLE CDEBITE_DW.RAW.ORDER_ITEMS (
    _AIRBYTE_RAW_ID VARCHAR NOT NULL,
    _AIRBYTE_EXTRACTED_AT TIMESTAMP_LTZ NOT NULL,
    _AIRBYTE_META VARIANT NOT NULL,
    _AIRBYTE_GENERATION_ID NUMBER(38,0) NOT NULL,

    ORDER_ID VARCHAR,
    QUANTITY NUMBER(38,0),
    ITEM_NAME VARCHAR,
    CREATED_AT TIMESTAMP_LTZ,
    LINE_TOTAL FLOAT,
    UNIT_PRICE FLOAT,
    ITEM_CATEGORY VARCHAR,
    ORDER_ITEM_ID VARCHAR
);

-- ============================================================
-- 5. PAYMENTS
-- Source: PostgreSQL
-- S3 path: postgres/payments/
-- ============================================================

CREATE TABLE CDEBITE_DW.RAW.PAYMENTS (
    _AIRBYTE_RAW_ID VARCHAR NOT NULL,
    _AIRBYTE_EXTRACTED_AT TIMESTAMP_LTZ NOT NULL,
    _AIRBYTE_META VARIANT NOT NULL,
    _AIRBYTE_GENERATION_ID NUMBER(38,0) NOT NULL,

    AMOUNT FLOAT,
    CURRENCY VARCHAR,
    ORDER_ID VARCHAR,
    CREATED_AT TIMESTAMP_LTZ,
    PAYMENT_ID VARCHAR,
    UPDATED_AT TIMESTAMP_LTZ,
    ATTEMPT_NUMBER NUMBER(38,0),
    PAYMENT_METHOD VARCHAR,
    PAYMENT_STATUS VARCHAR,
    PROVIDER_TXN_REF VARCHAR
);

-- ============================================================
-- 6. COURIERS
-- Source: PostgreSQL
-- S3 path: postgres/couriers/
-- ============================================================

CREATE TABLE CDEBITE_DW.RAW.COURIERS (
    _AIRBYTE_RAW_ID VARCHAR NOT NULL,
    _AIRBYTE_EXTRACTED_AT TIMESTAMP_LTZ NOT NULL,
    _AIRBYTE_META VARIANT NOT NULL,
    _AIRBYTE_GENERATION_ID NUMBER(38,0) NOT NULL,

    CITY VARCHAR,
    FULL_NAME VARCHAR,
    COURIER_ID VARCHAR,
    CREATED_AT TIMESTAMP_LTZ,
    PHONE_NUMBER VARCHAR,
    VEHICLE_TYPE VARCHAR
);


-- ============================================================
-- CDEBite Data Warehouse
-- Layer: RAW
-- Source: Google Sheets
-- S3 path: google_sheets/cdebite_google_sheets_courier_shifts/Sheet1/
-- Dataset: COURIER_SHIFTS
-- Description: Raw landing table for Google Sheets courier_shifts data.
-- Airbyte metadata is retained for ingestion lineage.
-- ============================================================

CREATE TABLE CDEBITE_DW.RAW.COURIER_SHIFTS (
    _AIRBYTE_RAW_ID VARCHAR NOT NULL,
    _AIRBYTE_EXTRACTED_AT TIMESTAMP_LTZ NOT NULL,
    _AIRBYTE_META VARIANT NOT NULL,
    _AIRBYTE_GENERATION_ID NUMBER(38,0) NOT NULL,

    CITY VARCHAR,
    SHIFT_ID VARCHAR,
    COURIER_ID VARCHAR,
    SHIFT_END_TS TIMESTAMP_LTZ,
    VEHICLE_TYPE VARCHAR,
    SHIFT_START_TS TIMESTAMP_LTZ,
    BASE_HOURLY_RATE FLOAT,
    PEAK_BONUS_PER_ORDER FLOAT
);

-- ============================================================
-- 8. MARKETING_PROMOS
-- Source: Google Sheets
-- S3 path: google_sheets/cdebite_google_sheets_marketing/Sheet1/
-- ============================================================

CREATE TABLE CDEBITE_DW.RAW.MARKETING_PROMOS (
    _AIRBYTE_RAW_ID VARCHAR NOT NULL,
    _AIRBYTE_EXTRACTED_AT TIMESTAMP_LTZ NOT NULL,
    _AIRBYTE_META VARIANT NOT NULL,
    _AIRBYTE_GENERATION_ID NUMBER(38,0) NOT NULL,

    END_DATE VARCHAR,
    PROMO_CODE VARCHAR,
    START_DATE VARCHAR,
    TARGET_CITY VARCHAR,
    CAMPAIGN_NAME VARCHAR,
    DISCOUNT_TYPE VARCHAR,
    DISCOUNT_VALUE VARCHAR,
    CAMPAIGN_PROMO_ID VARCHAR,
    MIN_ORDER_SUBTOTAL VARCHAR
);

-- ============================================================
-- 9. RESTAURANT_CONTRACTS
-- Source: Google Sheets
-- S3 path: google_sheets/cdebite_google_sheets_restaurant_contracts/Sheet1/
-- ============================================================

CREATE TABLE CDEBITE_DW.RAW.RESTAURANT_CONTRACTS (
    _AIRBYTE_RAW_ID VARCHAR NOT NULL,
    _AIRBYTE_EXTRACTED_AT TIMESTAMP_LTZ NOT NULL,
    _AIRBYTE_META VARIANT NOT NULL,
    _AIRBYTE_GENERATION_ID NUMBER(38,0) NOT NULL,

    CONTRACT_ID VARCHAR,
    EFFECTIVE_TO VARCHAR,
    RESTAURANT_ID VARCHAR,
    COMMISSION_PCT VARCHAR,
    EFFECTIVE_FROM VARCHAR,
    ONBOARDING_FEE VARCHAR,
    RESTAURANT_NAME VARCHAR
);

-- ============================================================
-- 10. SUPPORT_REFUNDS
-- Source: Google Sheets
-- S3 path: google_sheets/cdebite_google_sheets_support_refunds/Sheet1/
-- ============================================================

CREATE TABLE CDEBITE_DW.RAW.SUPPORT_REFUNDS (
    _AIRBYTE_RAW_ID VARCHAR NOT NULL,
    _AIRBYTE_EXTRACTED_AT TIMESTAMP_LTZ NOT NULL,
    _AIRBYTE_META VARIANT NOT NULL,
    _AIRBYTE_GENERATION_ID NUMBER(38,0) NOT NULL,

    REASON VARCHAR,
    STATUS VARCHAR,
    ORDER_ID VARCHAR,
    TICKET_ID VARCHAR,
    CREATED_AT VARCHAR,
    REFUND_AMOUNT VARCHAR
);


-- ============================================================
-- 11. APP_EVENTS
-- Source: S3 Bronze (Python/Boto3 ingestion)
-- S3 path: telemetry/app_events/
-- ============================================================

CREATE TABLE CDEBITE_DW.RAW.APP_EVENTS (
    EVENT_ID VARCHAR,
    SESSION_ID VARCHAR,
    USER_ID VARCHAR,
    ORDER_ID VARCHAR,
    RESTAURANT_ID VARCHAR,
    EVENT_NAME VARCHAR,
    EVENT_TIMESTAMP TIMESTAMP_LTZ,
    INGESTED_AT TIMESTAMP_LTZ,
    PROMO_CODE VARCHAR,
    DEVICE_PLATFORM VARCHAR,
    APP_VERSION VARCHAR,
    CITY VARCHAR,
    EVENT_PROPERTIES VARCHAR
);


-- ============================================================
-- 12. DRIVER_GPS_PINGS
-- Source: S3 Bronze (Python/Boto3 ingestion)
-- S3 path: telemetry/driver_gps_pings/
-- ============================================================

CREATE TABLE CDEBITE_DW.RAW.DRIVER_GPS_PINGS (
    PING_ID VARCHAR,
    COURIER_ID VARCHAR,
    ORDER_ID VARCHAR,
    PING_TIMESTAMP TIMESTAMP_LTZ,
    RECEIVED_AT TIMESTAMP_LTZ,
    LATITUDE FLOAT,
    LONGITUDE FLOAT,
    SPEED_KMH FLOAT,
    HEADING_DEG FLOAT,
    ACCURACY_M FLOAT,
    COURIER_STATUS VARCHAR,
    BATTERY_PCT NUMBER(38,0)
);