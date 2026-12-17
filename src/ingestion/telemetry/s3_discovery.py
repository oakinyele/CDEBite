from typing import Any


def discover_parquet_objects(
    s3_client: Any,
    bucket: str,
    prefix: str,
) -> list[dict]:
    """
    Discover Parquet objects under an S3 prefix.

    Returns the object key, size, ETag and last-modified
    timestamp for each discovered Parquet file.
    """

    paginator = s3_client.get_paginator("list_objects_v2")

    objects = []

    pages = paginator.paginate(
        Bucket=bucket,
        Prefix=prefix,
    )

    for page in pages:
        for item in page.get("Contents", []):
            key = item["Key"]

            if not key.lower().endswith(".parquet"):
                continue

            objects.append(
                {
                    "key": key,
                    "size": item["Size"],
                    "etag": item["ETag"],
                    "last_modified": item["LastModified"],
                }
            )

    return objects
