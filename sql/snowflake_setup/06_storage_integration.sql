-- NOTE: replace <AWS_ACCOUNT_ID> with your personal AWS account ID before running this script.
CREATE STORAGE INTEGRATION CDEBITE_S3_INT
    TYPE = EXTERNAL_STAGE
    STORAGE_PROVIDER = 'S3'
    ENABLED = TRUE
    STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::<AWS_ACCOUNT_ID>:role/CDEBiteSnowflakeReadRole'
    STORAGE_ALLOWED_LOCATIONS = (
        's3://cdebite-bronze/postgres/',
        's3://cdebite-bronze/google_sheets/',
        's3://cdebite-bronze/telemetry/'
    )
    COMMENT = 'Secure read-only access to CDEBite Bronze S3 production datasets';