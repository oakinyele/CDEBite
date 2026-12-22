
# CDEBite - Bronze Ingestion IAM Configuration


# 1. Airbyte S3 Ingestion Policy

resource "aws_iam_policy" "airbyte_bronze_write" {
  name        = "CDEBiteAirbyteBronzeWrite"
  description = "Allows Airbyte to list and write PostgreSQL and Google Sheets data to designated Bronze prefixes."

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid      = "ListAirbytePrefixes"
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
              "google_sheets/*"
            ]
          }
        }
      },
      {
        Sid    = "ManageAirbyteObjects"
        Effect = "Allow"

        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:DeleteObject",
          "s3:AbortMultipartUpload",
          "s3:ListMultipartUploadParts"
        ]

        Resource = [
          "${aws_s3_bucket.bronze.arn}/postgres/*",
          "${aws_s3_bucket.bronze.arn}/google_sheets/*"
        ]
      },
      {
        Sid    = "InspectAirbyteBucket"
        Effect = "Allow"

        Action = [
          "s3:GetBucketLocation",
          "s3:ListBucketMultipartUploads"
        ]

        Resource = aws_s3_bucket.bronze.arn
      }
    ]
  })

  tags = {
    Purpose = "Airbyte Bronze ingestion"
  }
}


# 2. Python Telemetry Ingestion Policy

resource "aws_iam_policy" "python_bronze_write" {
  name        = "CDEBitePythonBronzeWrite"
  description = "Allows Python telemetry ingestion jobs to list and write data to the designated Bronze telemetry prefix."

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid      = "ListBronzePrefixes"
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = aws_s3_bucket.bronze.arn

        Condition = {
          StringLike = {
            "s3:prefix" = [
              "telemetry",
              "telemetry/",
              "telemetry/*",
              "postgres",
              "postgres/",
              "postgres/*",
              "google_sheets",
              "google_sheets/",
              "google_sheets/*"
            ]
          }
        }
      },
      {
        Sid    = "WriteTelemetryData"
        Effect = "Allow"

        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:AbortMultipartUpload",
          "s3:ListMultipartUploadParts"
        ]

        Resource = [
          "${aws_s3_bucket.bronze.arn}/telemetry/*"
        ]
      }
    ]
  })

  tags = {
    Purpose = "Python telemetry ingestion"
  }
}


# 3. Dedicated Airbyte IAM User

resource "aws_iam_user" "airbyte" {
  name = "cdebite-airbyte"

  tags = {
    Purpose = "Airbyte data ingestion"
  }
}


# 4. Dedicated Python IAM User

resource "aws_iam_user" "python" {
  name = "cdebite-python"

  tags = {
    Purpose = "Python telemetry ingestion"
  }
}


# 5. Attach Airbyte S3 Policy

resource "aws_iam_user_policy_attachment" "airbyte_bronze" {
  user       = aws_iam_user.airbyte.name
  policy_arn = aws_iam_policy.airbyte_bronze_write.arn
}


# 6. Attach Python S3 Policy

resource "aws_iam_user_policy_attachment" "python_bronze" {
  user       = aws_iam_user.python.name
  policy_arn = aws_iam_policy.python_bronze_write.arn
}
