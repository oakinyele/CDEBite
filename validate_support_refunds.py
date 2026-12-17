from pathlib import Path
import pyarrow.parquet as pq

DATA_DIR = Path("data/validation/support_refunds")
EXPECTED_ROWS = 662

METADATA = [
    "_airbyte_raw_id",
    "_airbyte_extracted_at",
    "_airbyte_meta",
    "_airbyte_generation_id",
]

files = sorted(DATA_DIR.rglob("*.parquet"))

if not files:
    raise SystemExit("ERROR: No Parquet files found.")

total_rows = 0

for file in files:
    table = pq.read_table(file)
    total_rows += table.num_rows

    print("\n" + "=" * 60)
    print("FILE:", file)
    print("ROWS:", table.num_rows)
    print("COLUMNS:", len(table.column_names))
    print("SCHEMA:")
    print(table.schema)

    print("\nNULL COUNTS:")
    for column in table.column_names:
        print(f"{column}: {table.column(column).null_count}")

    print("\nAIRBYTE METADATA:")
    for column in METADATA:
        if column in table.column_names:
            print(f"{column}: present")
        else:
            print(f"{column}: MISSING")

print("\n" + "=" * 60)
print("FINAL SUMMARY")
print("Files:", len(files))
print("Total rows:", total_rows)
print("Expected rows:", EXPECTED_ROWS)
print("Row count matches:", total_rows == EXPECTED_ROWS)

all_metadata_present = all(
    all(column in pq.read_schema(file).names for column in METADATA)
    for file in files
)

print("All Airbyte metadata present:", all_metadata_present)

if total_rows == EXPECTED_ROWS and all_metadata_present:
    print("RESULT: BASIC VALIDATION PASSED")
else:
    print("RESULT: VALIDATION NEEDS REVIEW")
