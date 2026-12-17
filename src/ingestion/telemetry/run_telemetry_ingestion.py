import argparse
from collections import Counter

from src.ingestion.common.aws_clients import (
    get_source_s3_client,
    get_destination_s3_client,
)

from src.ingestion.telemetry.s3_discovery import (
    discover_parquet_objects,
)

from src.ingestion.telemetry.s3_transfer import (
    transfer_parquet_object,
)


SOURCE_BUCKET = "cde-capstone-project"
DESTINATION_BUCKET = "cdebite-bronze"

DATASETS = {
    "app_events": {
        "source_prefix": "cdebite/app_events/",
        "destination_prefix": "telemetry/app_events/",
    },
    "driver_gps_pings": {
        "source_prefix": "cdebite/driver_gps_pings/",
        "destination_prefix": "telemetry/driver_gps_pings/",
    },
}


def run_telemetry_ingestion(dry_run=True):
    """Discover and transfer configured telemetry datasets."""

    source_client = get_source_s3_client()
    destination_client = get_destination_s3_client()

    all_results = []
    failures = []
    total_discovered = 0

    for dataset_name, prefixes in DATASETS.items():

        print(f"\nProcessing dataset: {dataset_name}")

        # Discovery errors are handled separately from file errors.
        try:
            objects = discover_parquet_objects(
                s3_client=source_client,
                bucket=SOURCE_BUCKET,
                prefix=prefixes["source_prefix"],
            )

        except Exception as exc:
            failures.append({
                "dataset": dataset_name,
                "stage": "discovery",
                "error": str(exc),
            })

            print(f"DISCOVERY FAILED: {dataset_name} — {exc}")
            continue

        total_discovered += len(objects)

        print(f"Discovered {len(objects)} Parquet files.")

        for obj in objects:

            relative_key = obj["key"].removeprefix(
                prefixes["source_prefix"]
            )

            destination_key = (
                prefixes["destination_prefix"] + relative_key
            )

            try:
                result = transfer_parquet_object(
                    source_client=source_client,
                    destination_client=destination_client,
                    source_bucket=SOURCE_BUCKET,
                    destination_bucket=DESTINATION_BUCKET,
                    source_key=obj["key"],
                    destination_key=destination_key,
                    source_size=obj["size"],
                    source_etag=obj["etag"],
                    dry_run=dry_run,
                )

                result["dataset"] = dataset_name
                all_results.append(result)

                print(
                    f"{result['status'].upper()}: "
                    f"{obj['key']}"
                )

            except Exception as exc:
                failures.append({
                    "dataset": dataset_name,
                    "stage": "transfer",
                    "source_key": obj["key"],
                    "error": str(exc),
                })

                print(f"TRANSFER FAILED: {obj['key']} — {exc}")

    counts = Counter(
        result["status"] for result in all_results
    )

    summary = {
        "execution_mode": "DRY RUN" if dry_run else "EXECUTE",
        "discovered": total_discovered,
        "processed": len(all_results),
        "transferred": counts["transferred"],
        "skipped": counts["skipped"],
        "failed": len(failures),
        "bytes_transferred": sum(
            result["size"]
            for result in all_results
            if result["status"] == "transferred"
        ),
        "failures": failures,
    }

    print("\n========== INGESTION SUMMARY ==========")
    print(f"Execution mode: {summary['execution_mode']}")
    print(f"Discovered: {summary['discovered']}")
    print(f"Processed: {summary['processed']}")
    print(f"Transferred: {summary['transferred']}")
    print(f"Skipped: {summary['skipped']}")
    print(f"Failed: {summary['failed']}")
    print(
        f"Bytes transferred: "
        f"{summary['bytes_transferred']:,}"
    )

    return summary


def main():
    parser = argparse.ArgumentParser(
        description="CDEBite telemetry S3 ingestion"
    )

    execution_group = parser.add_mutually_exclusive_group()

    execution_group.add_argument(
        "--dry-run",
        action="store_true",
        help="Check files without uploading (the default)",
    )

    execution_group.add_argument(
        "--execute",
        action="store_true",
        help="Authorise actual uploads",
    )

    args = parser.parse_args()

    summary = run_telemetry_ingestion(
        dry_run=not args.execute
    )

    if summary["failed"] > 0:
        raise SystemExit(1)


if __name__ == "__main__":
    main()