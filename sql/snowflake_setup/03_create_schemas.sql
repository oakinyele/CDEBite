USE DATABASE CDEBITE_DW;

CREATE SCHEMA IF NOT EXISTS RAW
    COMMENT = 'Source data loaded into the Snowflake warehouse';

CREATE SCHEMA IF NOT EXISTS STAGING
    COMMENT = 'Initial data cleaning and standardisation using dbt';

CREATE SCHEMA IF NOT EXISTS SILVER
    COMMENT = 'Cleaned, deduplicated and integrated datasets';

CREATE SCHEMA IF NOT EXISTS GOLD
    COMMENT = 'Business-ready dimensional models and analytical datasets';