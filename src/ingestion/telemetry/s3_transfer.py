
from typing import Any


def transfer_parquet_object(
    source_client: Any,
    destination_client: Any,
    source_bucket: str,
    destination_bucket: str,
    source_key: str,
    destination_key: str,
    source_size: int,
    source_etag: str,
    dry_run: bool = True,
) -> dict:
    """
    Transfer one Parquet object between two S3 buckets.

    The file is streamed rather than loaded entirely into memory.
    Source metadata is recorded on the destination object.

    Existing objects are skipped only when their recorded source
    ETag and size match. Conflicting objects are not overwritten.
    """

    source_etag = source_etag.strip('"')

    try:
        existing = destination_client.head_object(
            Bucket=destination_bucket,
            Key=destination_key,
        )

        existing_etag = existing.get("Metadata", {}).get(
            "source-etag"
        )

        if (
            existing["ContentLength"] == source_size
            and existing_etag == source_etag
        ):
            return {
                "status": "skipped",
                "source_key": source_key,
                "destination_key": destination_key,
                "reason": "Matching object already exists",
            }

        raise RuntimeError(
            f"Destination conflict: {destination_key} "
            "already exists with different metadata or size."
        )

    except destination_client.exceptions.NoSuchKey:
        pass
    except Exception as exc:
        error_code = (
            exc.response.get("Error", {}).get("Code")
            if hasattr(exc, "response")
            else None
        )

        if error_code not in ("404", "NoSuchKey", "NotFound"):
            raise

    if dry_run:
        return {
            "status": "dry_run",
            "source_key": source_key,
            "destination_key": destination_key,
            "size": source_size,
        }

    response = source_client.get_object(
        Bucket=source_bucket,
        Key=source_key,
    )

    body = response["Body"]

    try:
        if response["ContentLength"] != source_size:
            raise RuntimeError(
                f"Source size changed for {source_key}"
            )

        destination_client.upload_fileobj(
            Fileobj=body,
            Bucket=destination_bucket,
            Key=destination_key,
            ExtraArgs={
                "Metadata": {
                    "source-etag": source_etag,
                    "source-bucket": source_bucket,
                    "source-key": source_key,
                }
            },
        )
    finally:
        body.close()

    return {
        "status": "transferred",
        "source_key": source_key,
        "destination_key": destination_key,
        "size": source_size,
    }
