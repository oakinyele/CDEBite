import unittest
from io import BytesIO
from types import SimpleNamespace
from unittest.mock import MagicMock

from botocore.exceptions import ClientError

from src.ingestion.telemetry.s3_transfer import (
    transfer_parquet_object,
)


class TestTransferParquetObject(unittest.TestCase):

    def setUp(self):
        self.source_client = MagicMock()
        self.destination_client = MagicMock()

        self.destination_client.exceptions = SimpleNamespace(
            NoSuchKey=type("NoSuchKey", (Exception,), {})
        )

        self.source_bucket = "source-bucket"
        self.destination_bucket = "destination-bucket"

        self.source_key = "app_events/day=01/data.parquet"
        self.destination_key = "telemetry/app_events/day=01/data.parquet"

        self.source_size = 1024
        self.source_etag = '"abc123"'

    def missing_destination_error(self):
        return ClientError(
            {
                "Error": {
                    "Code": "404",
                    "Message": "Not Found",
                }
            },
            "HeadObject",
        )

    def test_skips_matching_existing_object(self):
        self.destination_client.head_object.return_value = {
            "ContentLength": self.source_size,
            "Metadata": {
                "source-etag": "abc123"
            },
        }

        result = transfer_parquet_object(
            self.source_client,
            self.destination_client,
            self.source_bucket,
            self.destination_bucket,
            self.source_key,
            self.destination_key,
            self.source_size,
            self.source_etag,
        )

        self.assertEqual(result["status"], "skipped")
        self.destination_client.upload_fileobj.assert_not_called()
        self.source_client.get_object.assert_not_called()

    def test_dry_run_does_not_upload_missing_object(self):
        self.destination_client.head_object.side_effect = (
            self.missing_destination_error()
        )

        result = transfer_parquet_object(
            self.source_client,
            self.destination_client,
            self.source_bucket,
            self.destination_bucket,
            self.source_key,
            self.destination_key,
            self.source_size,
            self.source_etag,
            dry_run=True,
        )

        self.assertEqual(result["status"], "dry_run")
        self.destination_client.upload_fileobj.assert_not_called()
        self.source_client.get_object.assert_not_called()

    def test_transfers_missing_object(self):
        self.destination_client.head_object.side_effect = (
            self.missing_destination_error()
        )

        self.source_client.get_object.return_value = {
            "ContentLength": self.source_size,
            "Body": BytesIO(b"test parquet data"),
        }

        result = transfer_parquet_object(
            self.source_client,
            self.destination_client,
            self.source_bucket,
            self.destination_bucket,
            self.source_key,
            self.destination_key,
            self.source_size,
            self.source_etag,
            dry_run=False,
        )

        self.assertEqual(result["status"], "transferred")
        self.source_client.get_object.assert_called_once()
        self.destination_client.upload_fileobj.assert_called_once()

        upload_args = (
            self.destination_client.upload_fileobj.call_args
        )

        self.assertEqual(
            upload_args.kwargs["Bucket"],
            self.destination_bucket,
        )
        self.assertEqual(
            upload_args.kwargs["Key"],
            self.destination_key,
        )

        self.assertEqual(
            upload_args.kwargs["ExtraArgs"]["Metadata"]["source-etag"],
            "abc123",
        )

    def test_refuses_to_overwrite_conflicting_object(self):
        self.destination_client.head_object.return_value = {
            "ContentLength": 999,
            "Metadata": {
                "source-etag": "different-etag"
            },
        }

        with self.assertRaises(RuntimeError):
            transfer_parquet_object(
                self.source_client,
                self.destination_client,
                self.source_bucket,
                self.destination_bucket,
                self.source_key,
                self.destination_key,
                self.source_size,
                self.source_etag,
            )

        self.destination_client.upload_fileobj.assert_not_called()
        self.source_client.get_object.assert_not_called()


if __name__ == "__main__":
    unittest.main()
