
# CDEBite - Snowflake S3 Read Access

resource "aws_iam_policy" "snowflake_bronze_read" {
  name        = "CDEBiteSnowflakeBronzeRead"
  description = "Allows Snowflake to read CDEBite production data from the Bronze S3 bucket."

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid      = "ListProductionPrefixes"
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = aws_s3_bucket.bronze.arn

        Condition = {
          StringLike = {
            "s3:prefix" = [
              "postgres",
              "postgres/",
              "postgres/*",
              "google_sheets",
              "google_sheets/",
              "google_sheets/*",
              "telemetry",
              "telemetry/",
              "telemetry/*"
            ]
          }
        }
      },
      {
        Sid      = "GetBucketLocation"
        Effect   = "Allow"
        Action   = ["s3:GetBucketLocation"]
        Resource = aws_s3_bucket.bronze.arn
      },
      {
        Sid    = "ReadProductionObjects"
        Effect = "Allow"

        Action = [
          "s3:GetObject",
          "s3:GetObjectVersion"
        ]

        Resource = [
          "${aws_s3_bucket.bronze.arn}/postgres/*",
          "${aws_s3_bucket.bronze.arn}/google_sheets/*",
          "${aws_s3_bucket.bronze.arn}/telemetry/*"
        ]
      }
    ]
  })

  tags = {
    Purpose = "Snowflake Bronze read access"
  }
}


# 2. Snowflake IAM Role

# Identify the AWS account that owns this infrastructure.
data "aws_caller_identity" "current" {}

resource "aws_iam_role" "snowflake" {
  name = "CDEBiteSnowflakeReadRole"

  description = "Read-only access for Snowflake to CDEBite Bronze S3 data."

  # Temporary trust restriction.
  # Replace this with Snowflake's generated external ID
  # and IAM user ARN after creating the storage integration.

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          AWS = var.snowflake_iam_user_arn
        }

        Action = "sts:AssumeRole"

        Condition = {
          StringEquals = {
            "sts:ExternalId" = var.snowflake_external_id
          }
        }
      }
    ]
  })


  tags = {
    Purpose = "Snowflake S3 read access"
  }
}

# 3. Attach the read-only S3 policy to the role.

resource "aws_iam_role_policy_attachment" "snowflake_bronze_read" {
  role       = aws_iam_role.snowflake.name
  policy_arn = aws_iam_policy.snowflake_bronze_read.arn
}
