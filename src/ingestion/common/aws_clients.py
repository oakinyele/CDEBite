import os

import boto3
from botocore.config import Config


AWS_REGION = "eu-central-1"

RETRY_CONFIG = Config(
    retries={
        "mode": "standard",
        "max_attempts": 5,
    }
)


def _create_s3_client(profile_env_var):
    """
    Create an S3 client using an optional named AWS profile.

    If no profile is specified, Boto3 uses its default
    credential provider chain.
    """

    profile_name = os.getenv(profile_env_var)

    session_kwargs = {
        "region_name": AWS_REGION,
    }

    if profile_name:
        session_kwargs["profile_name"] = profile_name

    session = boto3.Session(**session_kwargs)

    return session.client(
        "s3",
        config=RETRY_CONFIG,
    )


def get_source_s3_client():
    """Create the S3 client for the source AWS account."""
    return _create_s3_client("CDEBITE_SOURCE_PROFILE")


def get_destination_s3_client():
    """Create the S3 client for the destination AWS account."""
    return _create_s3_client("CDEBITE_DESTINATION_PROFILE")
