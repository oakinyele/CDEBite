import unittest
from datetime import datetime, timezone
from unittest.mock import MagicMock

from src.ingestion.telemetry.s3_discovery import (
    discover_parquet_objects,
)


class TestDiscoverParquetObjects(unittest.TestCase):

    def setUp(self):
        self.s3_client = MagicMock()
        self.paginator = MagicMock()

        self.s3_client.get_paginator.return_value = self.paginator

    def test_discovers_parquet_files(self):
        self.paginator.paginate.return_value = [
            {
                "Contents": [
                    {
                        "Key": "app_events/day=01/data.parquet",
                        "Size": 1024,
                        "ETag": '"abc123"',
                        "LastModified": datetime.now(timezone.utc),
                    }
                ]
            }
        ]

        result = discover_parquet_objects(
            self.s3_client,
            "test-bucket",
            "app_events/",
        )

        self.assertEqual(len(result), 1)
        self.assertEqual(
            result[0]["key"],
            "app_events/day=01/data.parquet",
        )
        self.assertEqual(result[0]["size"], 1024)

    def test_ignores_non_parquet_files(self):
        self.paginator.paginate.return_value = [
            {
                "Contents": [
                    {
                        "Key": "app_events/data.csv",
                        "Size": 100,
                        "ETag": '"csv123"',
                        "LastModified": datetime.now(timezone.utc),
                    },
                    {
                        "Key": "app_events/data.parquet",
                        "Size": 200,
                        "ETag": '"parquet123"',
                        "LastModified": datetime.now(timezone.utc),
                    },
                ]
            }
        ]

        result = discover_parquet_objects(
            self.s3_client,
            "test-bucket",
            "app_events/",
        )

        self.assertEqual(len(result), 1)
        self.assertTrue(result[0]["key"].endswith(".parquet"))

    def test_handles_multiple_pages(self):
        self.paginator.paginate.return_value = [
            {
                "Contents": [
                    {
                        "Key": "app_events/day=01/data.parquet",
                        "Size": 100,
                        "ETag": '"one"',
                        "LastModified": datetime.now(timezone.utc),
                    }
                ]
            },
            {
                "Contents": [
                    {
                        "Key": "app_events/day=02/data.parquet",
                        "Size": 200,
                        "ETag": '"two"',
                        "LastModified": datetime.now(timezone.utc),
                    }
                ]
            },
        ]

        result = discover_parquet_objects(
            self.s3_client,
            "test-bucket",
            "app_events/",
        )

        self.assertEqual(len(result), 2)

    def test_returns_empty_list_when_no_files_exist(self):
        self.paginator.paginate.return_value = [
            {"Contents": []}
        ]

        result = discover_parquet_objects(
            self.s3_client,
            "test-bucket",
            "app_events/",
        )

        self.assertEqual(result, [])


if __name__ == "__main__":
    unittest.main()
