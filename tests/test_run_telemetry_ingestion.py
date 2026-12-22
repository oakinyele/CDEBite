
import unittest
from unittest.mock import call, patch

from src.ingestion.telemetry.run_telemetry_ingestion import (
    DATASETS,
    DESTINATION_BUCKET,
    SOURCE_BUCKET,
    run_telemetry_ingestion,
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

    def test_processes_both_datasets_with_correct_prefixes(self):

        app_event_object = {
            "key": (
                "cdebite/app_events/2026/10/01/part-001.parquet"
            ),
            "size": 100,
            "etag": '"app123"',
        }

        gps_object = {
            "key": (
                "cdebite/driver_gps_pings/2026/10/01/part-001.parquet"
            ),
            "size": 200,
            "etag": '"gps456"',
        }

        with (
            patch(
                "src.ingestion.telemetry.run_telemetry_ingestion.discover_parquet_objects"
            ) as discovery,
            patch(
                "src.ingestion.telemetry.run_telemetry_ingestion.transfer_parquet_object"
            ) as transfer,
        ):

            discovery.side_effect = [
                [app_event_object],
                [gps_object],
            ]

            transfer.side_effect = [
                {"status": "dry_run", "size": 100},
                {"status": "dry_run", "size": 200},
            ]

            summary = run_telemetry_ingestion(dry_run=True)

        # Verify discovery uses the correct source prefixes.
        self.assertEqual(
            discovery.call_args_list,
            [
                call(
                    s3_client=self.source_client,
                    bucket=SOURCE_BUCKET,
                    prefix=DATASETS["app_events"]["source_prefix"],
                ),
                call(
                    s3_client=self.source_client,
                    bucket=SOURCE_BUCKET,
                    prefix=DATASETS["driver_gps_pings"]["source_prefix"],
                ),
            ],
        )

        # Verify the correct destination paths are constructed.
        transfer_calls = transfer.call_args_list

        self.assertEqual(len(transfer_calls), 2)

        expected_destinations = [
            (
                "cdebite/app_events/2026/10/01/part-001.parquet",
                "telemetry/app_events/2026/10/01/part-001.parquet",
            ),
            (
                "cdebite/driver_gps_pings/2026/10/01/part-001.parquet",
                "telemetry/driver_gps_pings/2026/10/01/part-001.parquet",
            ),
        ]

        for actual_call, expected in zip(
            transfer_calls, expected_destinations
        ):
            kwargs = actual_call.kwargs

            self.assertEqual(kwargs["source_key"], expected[0])
            self.assertEqual(kwargs["destination_key"], expected[1])
            self.assertEqual(
                kwargs["source_bucket"], SOURCE_BUCKET
            )
            self.assertEqual(
                kwargs["destination_bucket"], DESTINATION_BUCKET
            )
            self.assertTrue(kwargs["dry_run"])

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
        self.assertEqual(
            summary["failures"][0]["stage"], "discovery"
        )
        self.assertEqual(
            summary["failures"][0]["dataset"], "app_events"
        )
        transfer.assert_not_called()

    def test_records_transfer_failure(self):

        app_event_object = {
            "key": "cdebite/app_events/test/file.parquet",
            "size": 100,
            "etag": '"abc123"',
        }

        gps_object = {
            "key": "cdebite/driver_gps_pings/test/file.parquet",
            "size": 200,
            "etag": '"gps123"',
        }

        with (
            patch(
                "src.ingestion.telemetry.run_telemetry_ingestion.discover_parquet_objects"
            ) as discovery,
            patch(
                "src.ingestion.telemetry.run_telemetry_ingestion.transfer_parquet_object"
            ) as transfer,
        ):

            discovery.side_effect = [
                [app_event_object],
                [gps_object],
            ]

            transfer.side_effect = RuntimeError(
                "Destination conflict"
            )

            summary = run_telemetry_ingestion(dry_run=True)

        self.assertEqual(summary["discovered"], 2)
        self.assertEqual(summary["processed"], 0)
        self.assertEqual(summary["failed"], 2)

        self.assertEqual(
            summary["failures"][0]["stage"], "transfer"
        )
        self.assertEqual(
            summary["failures"][0]["dataset"], "app_events"
        )
        self.assertEqual(
            summary["failures"][1]["dataset"], "driver_gps_pings"
        )


if __name__ == "__main__":
    unittest.main()
