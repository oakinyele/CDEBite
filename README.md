# CDEBite: Unified Multi-Source Data Platform for an On-Demand Food Delivery Business

CDEBite is a food-delivery platform operating in Lisbon, Porto, Braga and Coimbra. This repository contains a production-style data platform that brings its fragmented operational data into one governed, tested and orchestrated Snowflake warehouse, and uses it to answer a first business question: **is each delivered order actually profitable once courier labour is counted?**

**Headline result.** On the 9,191 delivered orders where courier cost can be attributed, courier labour costs more than the platform earns: contribution margin is **-EUR 128,701.64, about -EUR 14 per order**. Courier utilisation is about 0.6 deliveries per courier-hour against roughly 0.9 needed to break even. This comes from the data and is not a modelling error.

---

## Contents

1. [Project overview and background](#1-project-overview-and-background)
2. [Architecture](#2-architecture)
3. [Data sources](#3-data-sources)
4. [Choice of tools and technology](#4-choice-of-tools-and-technology)
5. [Repository structure](#5-repository-structure)
6. [Data layers and modelling rules](#6-data-layers-and-modelling-rules)
7. [Key findings](#7-key-findings)
8. [Orchestration with Airflow](#8-orchestration-with-airflow)
9. [CI/CD and container image](#9-cicd-and-container-image)
10. [Infrastructure as code (Terraform)](#10-infrastructure-as-code-terraform)
11. [How to set up the project](#11-how-to-set-up-the-project)
12. [Data quality and testing](#12-data-quality-and-testing)
13. [Security](#13-security)
14. [Assumptions](#14-assumptions)
15. [Known limitations](#15-known-limitations)

---

## 1. Project overview and background

CDEBite connects customers with local restaurants and couriers. Its data lives in disconnected tools, which hides four things the business needs to see:

| Blind spot | What was missing |
|---|---|
| Order profitability | Net contribution margin per order, once payment retries, discounts, changing restaurant commission rates, courier shift and bonus rates and refunds are combined |
| Delivery delays | Whether delays come from restaurant preparation, courier transit, shift coverage or peak-hour congestion |
| Marketing and funnel performance | Which promo codes work, and where users drop out of the app-to-checkout funnel |
| Data reliability | Inconsistent spreadsheet formats, duplicate GPS and payment retries, late-arriving partitions, changing contract terms |

The platform ingests every source into a raw Parquet data lake, loads it into a cloud warehouse, cleans and models it in layers with dbt, and runs the whole flow on a schedule with Airflow. Infrastructure is defined in Terraform, the code is packaged as a Docker image, and GitHub Actions lints the code and publishes the image.

Scope covers 15,500 orders placed between 1 and 31 October 2026, worth EUR 1,188,873.57 in total order value. Kafka, Debezium, Databricks and Power BI were outside the brief and are not used.

---

## 2. Architecture

![CDEBite data platform architecture](docs/architecture.png)

Read the diagram left to right: sources, ingestion, the S3 Bronze lake, Snowflake with dbt, and the business outcomes. Along the bottom: the control plane (Airflow, Terraform, GitHub Actions, GHCR) and the AWS infrastructure underneath.

**How data moves.**

1. **Airbyte** copies the PostgreSQL tables and Google Sheets into S3 Bronze as Parquet. It runs on its own schedule and is **not** part of the Airflow DAG. It must have finished before the DAG starts.
2. **Python/Boto3** copies the two telemetry datasets from the bootcamp bucket (a different AWS account) into Bronze, keeping the original partitions.
3. **Snowflake** reads Bronze through a storage integration and external stages, and `COPY INTO` loads 12 RAW tables. RAW is never edited.
4. **dbt** builds STAGING (clean and rename), SILVER (business logic) and GOLD (analytics tables).
5. **Airflow** runs steps 2 to 4 in order, with retries and e-mail alerts.

---

## 3. Data sources

| Source | Content | Volume | Ingested by |
|---|---|---|---|
| Supabase PostgreSQL | users, restaurants, orders, order_items, payments, couriers | 73,851 rows | Airbyte |
| Google Sheets (4 trackers) | courier shifts, marketing promos, restaurant commission contracts, support refunds | 4,379 rows | Airbyte |
| S3 Parquet telemetry | App_Events, Driver_GPS_Pings (year/month/day partitions) | 157,563 rows | Python/Boto3 |
| **Total** | 12 datasets | **235,793 rows** | |

The brief calls these "eleven entities"; this project counts 12 datasets because the four trackers are separate sheets (6 + 2 + 4).

---

## 4. Choice of tools and technology

| Need | Tool | Why |
|---|---|---|
| Warehouse | **Snowflake** (AWS eu-central-1) | Redshift is not on the free plan; Snowflake trial credits cover the project. Reads Parquet directly from S3 through external stages. |
| Data lake | **AWS S3** (`cdebite-bronze`) | The brief requires raw Parquet in object storage. Bronze is a replayable copy of every source: versioned, encrypted, public access blocked. |
| Database and Sheets ingestion | **Airbyte** | Maintained connectors for PostgreSQL and Google Sheets, with incremental reads from PostgreSQL. |
| Telemetry ingestion | **Python + Boto3** | The source bucket is in another AWS account, so a small streaming copy with metadata and idempotency is simpler and easier to test than a connector. |
| Transformation and tests | **dbt** (dbt-core 1.12.8, dbt-snowflake 1.12.6) | SQL-based, version-controlled models with built-in tests, in clear layers. |
| Orchestration | **Apache Airflow 3** | Retries, task-level monitoring, explicit dependencies, e-mail alerts. |
| Infrastructure | **Terraform** with S3 remote state | Bucket, IAM and the Snowflake read role are reproducible and reviewable. |
| Packaging | **Docker** | One image holds the DAG, the Python code, the SQL and dbt. |
| CI/CD | **GitHub Actions** and GitHub Container Registry | Lint on every push; build and push the image from `main`. GitHub's built-in token avoids storing registry keys. |
| Linting | **Ruff** | Fast, one configuration file (`ruff.toml`). |
| Testing | **unittest** | Python's built-in test runner; the ingestion tests mock AWS, so they run anywhere without credentials. |

Airbyte is an ingestion helper. It does not replace Airflow (orchestration) or dbt (transformation).

---

## 5. Repository structure

```
capstone_project/
├── .github/workflows/
│   ├── ci.yml                  Lint with Ruff on every push and pull request
│   └── cd.yml                  Build the Docker image and push it to GHCR from main
├── dags/
│   └── cdebite_pipeline.py     The Airflow DAG
├── src/ingestion/
│   ├── common/aws_clients.py   Source and destination S3 clients from AWS profiles
│   └── telemetry/              Telemetry discovery, transfer and runner scripts
├── sql/snowflake_setup/        Numbered scripts 01 to 10: warehouse, database, schemas,
│                               role, grants, storage integration, file format, stages,
│                               RAW tables, COPY INTO loads
├── dbt_cdebite/
│   ├── models/
│   │   ├── staging/            12 stg_ views
│   │   ├── silver/             4 int_ tables
│   │   └── gold/               3 fct_ tables
│   ├── macros/                 generate_schema_name override
│   └── ci/profiles.yml         Environment-variable dbt profile used in the container
├── terraform/                  S3 Bronze bucket, IAM users and policies, Snowflake read role
├── tests/                      11 unit tests for the telemetry ingestion (unittest, mocked AWS)
│   ├── test_s3_discovery.py
│   ├── test_s3_transfer.py
│   └── test_run_telemetry_ingestion.py
├── validate_support_refunds.py One-off check of the Airbyte support-refunds load: expects 662 rows
│                               and Airbyte's metadata columns. Reads a local copy of the Parquet
│                               files under data/validation (not in Git), so it cannot be run from a clone.
├── Dockerfile                  Airflow image with dbt in its own virtual environment
├── .dockerignore
├── ruff.toml
├── requirements.txt            Python packages for ingestion and the tests (boto3, pyarrow)
└── requirements-dbt.txt        Python requirements for dbt
```

Local-only and never committed: `terraform/terraform.tfvars`, the dbt `profiles.yml` kept in `~/.dbt-cdebite`, `.env` files, key files, `logs/`, dbt `target/`.

---

## 6. Data layers and modelling rules

### Layers

| Layer | Schema | Objects | Purpose |
|---|---|---|---|
| RAW | `RAW` | 12 tables | Exact copy of Bronze. Never edited. Cleaned values are kept beside the source value in later layers. |
| Staging | `STAGING` | 12 views (`stg_`) | Rename, cast types, normalise text, remove duplicate GPS pings. One view per source table. |
| Silver | `SILVER` | 4 tables (`int_`) | Business logic: one row per order, per payment outcome, per shift, per delivered order with courier cost. |
| Gold | `GOLD` | 3 tables (`fct_`) | Analytics tables: daily performance per Lisbon day, restaurant performance, courier utilisation. |

Staging models are views (no storage, always current). Silver and gold are tables because they hold the logic and are queried by users. A custom `generate_schema_name` macro makes dbt use `STAGING`, `SILVER` and `GOLD` exactly, instead of prefixing the target schema.

**Silver models**

| Model | Grain | What it adds |
|---|---|---|
| `int_order_payments` | one row per order | Final payment status and method from the last attempt; paid = at least one successful attempt |
| `int_courier_shifts` | one row per shift | Shift hours, midnight crossing, base labour cost |
| `int_order_courier_cost` | one row per delivered order with a courier | Courier cost allocated from the courier's shifts that day |
| `int_orders` | one row per order | Lifecycle group, Lisbon and UTC dates, commission, refunds, courier cost, contribution margin |

`dim_restaurants` was deliberately not built: restaurant attributes are read straight from staging, and a separate dimension would add no logic at this scale.

### Rules the models follow

- **RAW is never edited.** A cleaned value sits next to the original (for example `PROMO_CODE_RAW` and `PROMO_CODE`).
- **Time.** Original UTC timestamps are kept. A separate Europe/Lisbon business date is derived with `convert_timezone` explicitly. Casting a timestamp straight to a date is avoided, because the Snowflake session time zone is America/Los_Angeles and would give the wrong date.
- **Revenue and margin use delivered orders only.** Orders that are `picked_up`, `preparing` or `placed` are not counted as complete.
- **Commission** = `subtotal_amount x commission_pct / 100`, using the restaurant contract effective on the Lisbon order date. Contracts change on 17 October for 75 of 120 restaurants, so the join is effective-dated.
- **Discounts.** The order-level `discount_amount` is the source of truth. The marketing tracker is a reference only.
- **Refunds.** Approved refunds are deducted from margin. Pending refunds are reported as exposure and not deducted.
- **Payments** have one row per order in silver. Attempts stay in staging.
- **Courier cost, four steps.**
  1. Base labour per shift = shift hours x base hourly rate.
  2. A courier's labour for a Lisbon day is divided over that courier's delivered orders that day.
  3. A peak bonus is added for deliveries in peak hours (Lisbon 12:00-15:00 and 19:00-22:00).
  4. A delivered order whose courier has no shift that day gets a `NULL` cost and the status `no_shift_that_day`. It is never counted as zero.

  Orders and shifts share no ID, so cost can only be attributed by courier and day.

```
contribution_margin = commission + delivery_fee - discount - approved_refund - courier_cost
```

Contribution margin is calculated only where a courier cost exists (9,191 orders). The `margin_complete` flag marks them.

---

## 7. Key findings

| ID | Finding | Evidence |
|---|---|---|
| **F-01** | **Courier labour costs more than the platform earns.** | Base labour EUR 291,888.00 (3,472 shifts, 20,868 hours) against commission plus delivery fees of EUR 228,022.52 on all 12,402 completed orders. On the 9,191 orders where cost can be attributed, contribution margin is -EUR 128,701.64. Utilisation is about 0.6 deliveries per courier-hour against about 0.9 needed to break even. Payment fees and restaurant-borne refund shares are not in the data, so the real result is slightly worse. |
| F-02 | 2,000 orders look paid but never complete. | 819 `picked_up`, 744 `preparing`, 437 `placed`, spread over every day of October, so they are stuck statuses and not simply in progress. Excluded from revenue and margin. |
| F-03 | Promo codes do not predict the discount actually charged. | All five codes average roughly 10 to 10.5% with a range of about 3 to 15%, while the tracker lists, for example, 15% for some codes. |
| F-04 | Order timestamps look randomly generated. | No lunch or dinner peaks. Only about 19% of orders fall inside a shift window, which equals chance (18.7%). Hour-of-day analysis should not be over-interpreted. |
| F-05 | 26% of delivered orders have no courier shift on the delivery day. | 12,402 delivered orders with a courier; 9,191 have a shift that day, 3,211 do not. |
| F-06 | No double payments; every unpaid order is cancelled. | 17,327 attempts on 15,500 orders; no order has more than one success; all 1,098 unpaid orders are cancelled. |
| F-07 | Refunds: 662 tickets, half approved. | 336 approved (EUR 13,592.46), 326 pending (EUR 13,540.63). |
| F-08 | Sheet timestamps were loaded in the Snowflake session time zone. | Wall-clock columns are rebuilt in staging. Refund times also need zero-padding before parsing. |
| F-09 | 832 GPS ping IDs appear twice. | 80,073 raw rows, 79,241 distinct. Removed in staging. |
| F-10 | Commission contract coverage is complete. | No order is without a contract, including orders either side of the 16/17 October rate change. |

**Where management should look first.** The data points at courier cost: utilisation of about 0.6 deliveries per courier-hour against about 0.9 needed to break even, and 26% of deliveries made by couriers with no recorded shift that day (F-05). Shift scheduling and base hourly rates are the levers to examine before discounts or commission. Because order times look synthetic (F-04), this is a finding about the data as supplied, and it should be re-checked on live data.

---

## 8. Orchestration with Airflow

The DAG `cdebite_pipeline` (`dags/cdebite_pipeline.py`) runs daily at 06:00 UTC, one run at a time, with no catch-up.

```mermaid
flowchart LR
    S["start_pipeline"] --> T["telemetry_ingestion<br/>BashOperator"]
    T --> V["validate_bronze<br/>PythonOperator"]
    V --> L["load_raw<br/>SQLExecuteQueryOperator"]
    L --> VR["validate_raw<br/>SQLCheckOperator"]
    VR --> D["dbt_build<br/>BashOperator"]
    D --> OK["send_success_email<br/>EmailOperator"]
    OK --> E["end_pipeline"]
    T -.-> F["send_failure_email<br/>runs if any task fails"]
    V -.-> F
    L -.-> F
    VR -.-> F
    D -.-> F
```

| Task | Operator | What it does |
|---|---|---|
| `telemetry_ingestion` | `BashOperator` | Runs the Python telemetry copy from the source bucket into Bronze |
| `validate_bronze` | `PythonOperator` | Lists each of the 12 Bronze folders and fails if any has no Parquet file |
| `load_raw` | `SQLExecuteQueryOperator` | Runs `10_load_raw_tables.sql` (`COPY INTO` for all RAW tables) |
| `validate_raw` | `SQLCheckOperator` | Fails if any of the 12 RAW tables is empty |
| `dbt_build` | `BashOperator` | Runs `dbt build`: models and tests, in dependency order |
| `send_success_email` / `send_failure_email` | `EmailOperator` | Success summary, or alert when any upstream task fails (`one_failed`) |

**Reliability settings.** Each task retries twice with a two-minute delay. Each has an execution timeout. Only one run is active at a time. Tasks are separate, so a failure is visible at task level in the Airflow UI.

**Idempotency.** Re-running the DAG does not duplicate data:
- The telemetry copy checks each destination file first and skips it only if its size and source ETag match. A mismatch stops with an error instead of overwriting.
- Snowflake `COPY INTO` keeps load history per file and does not reload a file it has already loaded.
- dbt rebuilds views and tables from RAW, so the same RAW data gives the same result.

**Incremental processing.** Airbyte reads PostgreSQL incrementally. Telemetry and `COPY INTO` only process files they have not seen. The dbt models are rebuilt in full each run, which is quick at this data size (about 235,000 source rows). Incremental dbt models would be the next step as data grows.

**Airbyte is not in the DAG.** It runs independently and must finish before the DAG starts.

---

## 9. CI/CD and container image

**CI** (`.github/workflows/ci.yml`) runs on every push and pull request, as two jobs that run side by side:

- `lint` installs Ruff 0.17.8 and runs `ruff check dags src tests`. The rules are set in `ruff.toml` (error, pyflakes, import-order and upgrade rule groups).
- `test` installs `requirements.txt` and runs the 11 unit tests with `python -m unittest discover -s tests -t .`. The tests mock AWS, so they need no credentials.

A typical CI run takes about 20 seconds.

**CD** (`.github/workflows/cd.yml`) runs on every push to `main`, or manually. It logs in to GitHub Container Registry with the workflow's own `GITHUB_TOKEN` (no stored keys), builds the image and pushes it as:

```
ghcr.io/oakinyele/cdebite:latest
ghcr.io/oakinyele/cdebite:sha-<commit>
```

**The image** is built on `apache/airflow:3.3.2`. It adds the Airflow providers the DAG needs (standard, common-sql, Snowflake, SMTP), `boto3` and `pyarrow`, the DAG, the ingestion code, the SQL scripts and the dbt project. dbt is installed in its own virtual environment (`/home/airflow/dbt-venv`) so its dependencies cannot clash with Airflow's, and the DAG calls it by full path.

No credentials are baked into the image. Connections and keys are supplied when the container runs (section 11, step 7).

---

## 10. Infrastructure as code (Terraform)

Terraform (`terraform/`) provisions:

- the Bronze bucket `cdebite-bronze`: versioning, AES256 encryption, all public access blocked, `prevent_destroy`;
- one IAM user per ingestion tool with least privilege: Airbyte writes only `postgres/` and `google_sheets/`; the Python user writes only `telemetry/`, and has list-only access to the other two prefixes so the DAG can check them;
- the IAM role Snowflake assumes to read Bronze, read-only on the three prefixes.

State is stored remotely in an S3 bucket with native locking (`use_lockfile = true`). The state bucket was created by hand first, because Terraform cannot create its own backend. Real account IDs and Snowflake trust values live in a git-ignored `terraform.tfvars`.

Changes are applied only from a reviewed plan, with explicit approval.

---

## 11. How to set up the project

**Prerequisites:** an AWS account (region eu-central-1), a Snowflake account, a Supabase PostgreSQL source, the four Google Sheets shared with a service account, Terraform 1.10 or later, Docker, Python 3.12, and an Airbyte installation.

1. **Clone and keep secrets out of Git.**
   ```
   git clone https://github.com/oakinyele/CDEBite.git
   cd CDEBite
   ```
   Create `terraform/terraform.tfvars` with the variables declared in `terraform/variables.tf`. It is git-ignored.

2. **Create the Terraform state bucket by hand**, then set its name in the backend block of `terraform/providers.tf`.

3. **Provision AWS.**
   ```
   cd terraform
   terraform init
   terraform plan -out=tfplan
   ```
   Read the plan. Apply the saved plan only after reviewing it:
   ```
   terraform apply tfplan
   ```

4. **Ingest to Bronze.**
   - In Airbyte, create the PostgreSQL and Google Sheets sources and an S3 destination (`cdebite-bronze`, Parquet), then run the syncs.
   - Telemetry is copied by the Python script, which the DAG also runs. Set `CDEBITE_SOURCE_PROFILE` and `CDEBITE_DESTINATION_PROFILE` to the names of your two AWS profiles.

5. **Set up Snowflake.** Run `sql/snowflake_setup/01_...` to `10_...` in order. Script 06 contains a placeholder for the AWS account ID, which you replace locally and never commit. After script 06, give Snowflake's principal and external ID to Terraform through `terraform.tfvars` and apply.

6. **Run dbt locally** (optional, outside Airflow). Create a profile (key-pair authentication) outside the repository, then:
   ```
   cd dbt_cdebite
   dbt debug --profiles-dir <your profiles folder>
   dbt build --profiles-dir <your profiles folder>
   ```

7. **Run the pipeline in the container.** This runs the real pipeline against your own S3 buckets and Snowflake account, so it only works once steps 1 to 5 are done and Airbyte has synced. A reviewer without those accounts can pull the image and open the Airflow page, but cannot load data.

   You need Docker Desktop running, your Snowflake key file, and the two AWS profiles from step 4. First set these in your terminal. The values stay on your machine:
   ```
   export SNOWFLAKE_ACCOUNT=<ORGNAME-ACCOUNTNAME>
   export SNOWFLAKE_PRIVATE_KEY_PATH=<full path to your private key file>
   export CDEBITE_SOURCE_PROFILE=<source AWS profile>
   export CDEBITE_DESTINATION_PROFILE=<destination AWS profile>
   ```

   **7a. Start a mail catcher.** The DAG sends an e-mail on success and on failure. Mailpit receives them locally, so no mailbox password is needed. The inbox is at http://localhost:8025.
   ```
   docker run -d --name cdebite-mailpit -p 1025:1025 -p 8025:8025 axllent/mailpit
   ```

   **7b. Pull the image.** It is built on GitHub's x86 runners. On an Apple chip it runs under emulation, so it is slower but works.
   ```
   docker pull --platform linux/amd64 ghcr.io/oakinyele/cdebite:latest
   ```
   To build it yourself instead, run `docker build -t cdebite-pipeline:local .` from the repository root.

   **7c. Start the container.** Nothing below is stored in the image or in Git:
   ```
   docker run -d --name cdebite-airflow --platform linux/amd64 -p 8080:8080 \
     -e AIRFLOW__CORE__LOAD_EXAMPLES=false \
     -e SNOWFLAKE_ACCOUNT \
     -e SNOWFLAKE_USER=<your Snowflake user> \
     -e SNOWFLAKE_PRIVATE_KEY_PATH=/keys/snowflake_key.p8 \
     -e CDEBITE_SOURCE_PROFILE \
     -e CDEBITE_DESTINATION_PROFILE \
     -e ALERT_EMAIL_TO=alerts@cdebite.local \
     -v "$HOME/.aws":/home/airflow/.aws:ro \
     -v "$SNOWFLAKE_PRIVATE_KEY_PATH":/keys/snowflake_key.p8:ro \
     ghcr.io/oakinyele/cdebite:latest standalone
   ```

   | Input | Purpose |
   |---|---|
   | `SNOWFLAKE_ACCOUNT`, `SNOWFLAKE_USER`, key path | Used by dbt through `dbt_cdebite/ci/profiles.yml` and by the Snowflake connection |
   | `CDEBITE_SOURCE_PROFILE`, `CDEBITE_DESTINATION_PROFILE` | AWS profile names for the telemetry copy and the Bronze check |
   | `~/.aws`, mounted read-only | AWS credentials for those profiles |
   | Private key file, mounted read-only | Key-pair login to Snowflake |
   | `ALERT_EMAIL_TO` | Address that receives the alert e-mails (any address works with Mailpit) |

   Wait about a minute, then read the generated admin password from the log. It only works for this local container:
   ```
   docker logs cdebite-airflow 2>&1 | grep -i password
   ```
   Open http://localhost:8080 and log in as `admin`.

   **7d. Create the two Airflow connections.** The Snowflake one takes the account from the container's own settings, so you do not type it:
   ```
   docker exec cdebite-airflow bash -c 'airflow connections add snowflake_cdebite --conn-type snowflake --conn-login <your Snowflake user> --conn-schema RAW --conn-extra "{\"account\": \"$SNOWFLAKE_ACCOUNT\", \"warehouse\": \"CDEBITE_WH\", \"database\": \"CDEBITE_DW\", \"role\": \"CDEBITE_ROLE\", \"private_key_file\": \"/keys/snowflake_key.p8\"}"'
   ```
   ```
   docker exec cdebite-airflow airflow connections add email_conn --conn-type smtp --conn-host host.docker.internal --conn-port 1025 --conn-extra '{"disable_ssl": true, "disable_tls": true, "from_email": "cdebite@cdebite.local"}'
   ```
   The `email_conn` settings switch off encryption because Mailpit does not use it. Do not do that for a real mail server.

   **7e. Run the DAG.** In the Airflow page open `cdebite_pipeline`, click Trigger, choose Single Run and confirm. The pipeline unpauses on trigger.

   A good run looks like this:
   - All tasks turn green in about one to two minutes. The first run took 1 minute 1 second on an Apple chip.
   - `send_failure_email` shows as Skipped. It only runs when a task fails.
   - Mailpit holds an e-mail titled "CDEBite pipeline succeeded".
   - The `dbt_build` log ends with `Done. PASS=139 WARN=0 ERROR=0 SKIP=0 NO-OP=0 TOTAL=139`.

   The checks inside the DAG are the verification: `validate_bronze` (a Parquet file for each of the 12 datasets), `validate_raw` (rows in every RAW table) and the 120 dbt tests.

   **7f. Stop and clean up.** The DAG runs daily at 06:00 UTC while it is unpaused and the container is running, so stop the containers when you have finished:
   ```
   docker stop cdebite-airflow cdebite-mailpit
   docker rm cdebite-airflow cdebite-mailpit
   ```

   **Evidence from the run on 23 December 2026:**

   ![Airflow run succeeded](docs/evidence/01-airflow-run-success.png)
   ![Airflow graph view, all tasks green](docs/evidence/02-airflow-graph.png)
   ![Success e-mail received in Mailpit](docs/evidence/03-mailpit-email.png)
   ![dbt build log inside the container, PASS=139](docs/evidence/04-airflow-dbt-build-log-139.png)
   ![CI passing](docs/evidence/05-ci-green.png)
   ![CD passing](docs/evidence/06-cd-green.png)
   ![CD log: image manifest pushed to GHCR with latest and commit tags](docs/evidence/15-cd-push-to-ghcr-log.png)
   ![CI and CD passing together](docs/evidence/07-ci-cd-green.png)
   ![Image published to GHCR](docs/evidence/08-ghcr-package-published.png)
   ![Terraform remote state in S3](docs/evidence/09-terraform-state-in-s3.png)
   ![Airbyte PostgreSQL sync](docs/evidence/14-airbyte-postgres.png)
   ![Airbyte Google Sheets sync, courier shifts](docs/evidence/10-airbyte-courier-shifts.png)
   ![Airbyte Google Sheets sync, marketing](docs/evidence/11-airbyte-marketing.png)
   ![Airbyte Google Sheets sync, restaurant contracts](docs/evidence/12-airbyte-restaurant-contracts.png)
   ![Airbyte Google Sheets sync, support and refunds](docs/evidence/13-airbyte-support-refunds.png)

---

## 12. Data quality and testing

- **Source tests on RAW (23):** `not_null` and `unique` on every key, so a bad load is caught before dbt builds on it. `ping_id` gets only `not_null` on RAW because RAW legitimately contains duplicate pings.
- **Model tests** on staging, silver and gold: keys, relationships, accepted values, and not-null checks on the business-critical fields.
- **Reconciliation:** row counts were checked end to end: Bronze files, RAW tables and staging (for example 80,073 GPS rows in RAW and 79,241 distinct pings in staging, which equals the 832 duplicates removed).
- **Unit tests:** 11 `unittest` tests cover the telemetry discovery, transfer and runner code, with AWS mocked. They run in CI on every push.
- **Pipeline checks:** the Bronze and RAW validation tasks in the DAG (section 8).
- **Latest full `dbt build`:** 139 steps passed (19 models and 120 data tests), no failures. The same result came from the container run on 23 December 2026.

---

## 13. Security

- No keys, passwords, tokens, account IDs or key files are committed. Staged changes were scanned for AWS key patterns and 12-digit account numbers before each commit.
- Snowflake uses **key-pair authentication**. The dbt profile and the key stay outside the repository.
- Each ingestion tool has its own IAM identity with the smallest permission it needs.
- The Bronze bucket blocks all public access, is versioned and encrypted.
- The Docker build excludes secrets (`.dockerignore`), and the image contains no credentials.
- The container registry push uses the workflow's short-lived `GITHUB_TOKEN`.
- Terraform state is remote and encrypted.

---

## 14. Assumptions

| ID | Assumption |
|---|---|
| A-01 | Commission is earned on the recorded subtotal (before discount) at the contract rate effective on the Lisbon order date. |
| A-02 | CDEBite keeps the delivery fee and funds all discounts and approved refunds. |
| A-03 | Shift times typed in the Sheet are Lisbon local time. This cannot be proved from the data. |
| A-04 | Peak windows are Lisbon 12:00-15:00 and 19:00-22:00. The brief gives none. |
| A-05 | Courier cost is labour only (hourly rate x hours plus peak bonus); no fuel, insurance or equipment. |
| A-06 | Payment-processing fees and restaurant-borne refund shares are not in the data and are excluded, so real margin is slightly lower than reported. |
| A-07 | A shift that crosses midnight belongs wholly to its start date (565 of 3,472 shifts). |
| A-08 | A delivered order's courier is the one recorded on the order. A courier with no shift that day has unknown cost, not zero cost. |

---

## 15. Known limitations

- **The validation checks prove existence, not freshness.** The Bronze check proves that each folder holds at least one Parquet file, not that the files are recent or complete. The RAW check proves each table has rows, not that they are today's rows.
- **Airbyte is not orchestrated by Airflow** and must be run first.
- **The published image is x86 only.** It is built on GitHub's x86 runners, so on an Apple chip it runs under emulation. Building for both architectures is a possible refinement.
- **dbt models are rebuilt in full** on every run rather than incrementally.
- **`dim_restaurants` was not built** (see section 6).
- **The telemetry script catches errors per file** with a broad exception handler, so that one bad file does not stop the others, and reports failures at the end. Narrowing it to specific exceptions is a possible refinement. This is why the Ruff broad-exception rule is not enabled.
- **Stray objects in Bronze:** `postgres/testing/` (a connection-test object) and legacy `google_sheets/Sheet1/` files exist and are excluded from production loads.
- **The Python IAM user's access key was created outside Terraform.**
- **Order timestamps appear synthetic** (F-04), so time-of-day patterns cannot be trusted; peak windows are an assumption.
- `boto3` and `pyarrow` are not version-pinned in the image.
- dbt prints a notice that a newer major version is available; the project is pinned to 1.12 on purpose.
- Payment-processing fees, fuel and restaurant-borne refunds are not in the data, so reported margin is an upper bound.
