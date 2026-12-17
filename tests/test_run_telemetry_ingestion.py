import unittest
from unittest.mock import patch

from src.ingestion.telemetry.run_telemetry_ingestion import (
    run_telemetry_ingestion,
    DATASETS,
)


class TestRunTelemetryIngestion(unittest.TestCase):

    def setUp(self):
        self.source_client = object()
        self.destination_client = object()

        self.source_patch = patch(
            "src.ingestion.telemetry.run_telemetry_ingestion.get_source_s3_client",
            return_value=self.source_client,
        )
        self.destination_patch = patch(
            "src.ingestion.telemetry.run_telemetry_ingestion.get_destination_s3_client",
            return_value=self.destination_client,
        )

        self.source_patch.start()
        self.destination_patch.start()

        self.addCleanup(self.source_patch.stop)
        self.addCleanup(self.destination_patch.stop)

    def test_processes_both_datasets(self):
        with (
            patch(
                "src.ingestion.telemetry.run_telemetry_ingestion.discover_parquet_objects"
            ) as discovery,
            patch(
                "src.ingestion.telemetry.run_telemetry_ingestion.transfer_parquet_object"
            ) as transfer,
        ):
            discovery.return_value = [
                {
                    "key": "test/file.parquet",
                    "size": 100,
                    "etag": '"abc123"',
                }
            ]

            transfer.return_value = {
                "status": "dry_run",
                "size": 100,
            }

            summary = run_telemetry_ingestion(dry_run=True)

        self.assertEqual(discovery.call_count, 2)
        self.assertEqual(transfer.call_count, 2)
        self.assertEqual(summary["discovered"], 2)
        self.assertEqual(summary["processed"], 2)
        self.assertEqual(summary["failed"], 0)
        self.assertEqual(summary["execution_mode"], "DRY RUN")

    def test_records_discovery_failure(self):
        with (
            patch(
                "src.ingestion.telemetry.run_telemetry_ingestion.discover_parquet_objects"
            ) as discovery,
            patch(
                "src.ingestion.telemetry.run_telemetry_ingestion.transfer_parquet_object"
            ) as transfer,
        ):
            discovery.side_effect = [
                ConnectionError("Source unavailable"),
                [],
            ]

            summary = run_telemetry_ingestion(dry_run=True)

        self.assertEqual(summary["failed"], 1)
        self.assertEqual(summary["processed"], 0)
        self.assertEqual(summary["failures"][0]["stage"], "discovery")
        transfer.assert_not_called()

    def test_records_transfer_failure(self):
        with (
            patch(
                "src.ingestion.telemetry.run_telemetry_ingestion.discover_parquet_objects"
            ) as discovery,
            patch(
                "src.ingestion.telemetry.run_telemetry_ingestion.transfer_parquet_object"
            ) as transfer,
        ):
            discovery.return_value = [
                {
                    "key": "test/file.parquet",
                    "size": 100,
                    "etag": '"abc123"',
                }
            ]

            transfer.side_effect = RuntimeError("Destination conflict")

            summary = run_telemetry_ingestion(dry_run=True)

        self.assertEqual(summary["discovered"], 2)
        self.assertEqual(summary["processed"], 0)
        self.assertEqual(summary["failed"], 2)
        self.assertEqual(summary["failures"][0]["stage"], "transfer")


if __name__ == "__main__":
    unittest.main()
