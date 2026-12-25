# Support data pipeline in dbt

**By [Tarifur Rahman](https://www.linkedin.com/in/tarifur/).** A dbt project that turns messy support and billing exports into tested, documented tables, and uses them to answer one business question: *do fast support replies keep customers?*

[![CI](https://github.com/tarifur904/analytics-engineering-portfolio/actions/workflows/ci.yml/badge.svg)](https://github.com/tarifur904/analytics-engineering-portfolio/actions/workflows/ci.yml)
![dbt](https://img.shields.io/badge/dbt-1.11-FF694B)
[![dbt docs](https://img.shields.io/badge/dbt_docs-live-2a78d6)](https://tarifur904.github.io/analytics-engineering-portfolio/)

| | |
|---|---|
| **Input** | 78,333 raw rows from 5 exports: four date formats, typos, placeholders, duplicates |
| **Output** | 3 public tables with locked column contracts and no personal data |
| **Checks** | 5 unit tests, 34 data tests, SQL linting, all run in CI on every pull request |
| **Answer** | A fast first reply goes with **about 3.5 points fewer cancellations**. The naive comparison says only 1.1. |

## The pipeline

```mermaid
flowchart LR
    subgraph seeds["Raw (seeds)"]
        r1[raw_tickets]
        r2[raw_ticket_events]
        r3[raw_csat_responses]
        r4[raw_customers]
        r5[raw_subscription_events]
    end
    subgraph staging["Staging 🔒"]
        s1[stg_tickets]
        s2[stg_ticket_events]
        s3[stg_csat_responses]
        s4[stg_customers]
        s5[stg_subscription_events]
    end
    subgraph marts["Marts 🔒"]
        f[fct_tickets]
        d[dim_customers]
        c[churn_cohort]
        e[churn_reply_effect]
        q[data_quality]
    end
    subgraph public["Public 🌐"]
        p1[tickets]
        p2[weekly_scorecard]
        p3[customers]
    end
    r1 --> s1; r2 --> s2; r3 --> s3; r4 --> s4; r5 --> s5
    s1 & s2 & s3 & s4 --> f
    s4 & s5 & f --> d
    f & d --> c --> e
    s1 & s2 & s3 & s4 --> q
    f --> p1 & p2
    d --> p3
```

| Layer | Folder | What it does | Access |
|---|---|---|---|
| **Raw** | [`seeds/`](seeds) | The exports exactly as received, loaded as text | |
| **Staging** | [`models/staging/`](models/staging) | One model per raw table: clean, type and **flag** every row that can't be used (`dq_issue`), never drop it silently | 🔒 private |
| **Marts** | [`models/marts/`](models/marts) | Business tables built only from clean rows: tickets, customers, the churn cohort and the answer | 🔒 private |
| **Public** | [`models/public/`](models/public) | The only tables other teams may use. Contracts lock every column's name and type; no emails or exact dates | 🌐 public |

Private models belong to the `customer_experience` [group](models/groups.yml). dbt refuses to build any model outside the group that refers to them, so other teams have to use the public tables.

## Cleaning: messy in, clean out

Reusable macros in [`macros/cleaning.sql`](macros/cleaning.sql) do the cleaning, so every staging model handles messy values the same way.

| Raw value | Becomes | |
|---|---|---|
| `08/31/2025 03:13:47`, `1756610027`, `2025-08-31T03:13:47Z` | `2025-08-31 03:13:47` | four date formats → one |
| `E-Mail`, ` live chat ` | `email`, `chat` | spellings → one label |
| `P1` | `urgent` | codes → words |
| `N/A`, `unknown`, `-` | `null` | placeholders → real blanks |
| `NA` | `NA` (North America) | not mistaken for "not available" |
| `31/02/2025 25:61` | flagged `unreadable_date` | reported, not guessed |

1,040 of 78,333 rows (1.3%) couldn't be used. The [`data_quality`](models/marts/data_quality.sql) table counts every one by reason.

## Testing

- **Unit tests** ([`models/unit_tests.yml`](models/unit_tests.yml)) feed a model a few hand-made rows and check the exact output. The test names say what they prove:
  - `dates_in_any_format_become_the_same_date`
  - `different_spellings_become_one_label`
  - `missing_values_become_null_but_NA_means_north_america`
  - `old_copies_and_duplicates_are_flagged_not_counted`
  - `churn_counts_cancellations_within_90_days_only`
- **Data tests** in each folder's `.yml` file: unique and not-null keys, relationships and accepted values.
- **Custom tests** ([`tests/`](tests)):
  - no public column looks like personal data;
  - no ticket is solved before its first reply;
  - a warning if more than 5% of a raw table gets flagged.
- **Contracts** on the 3 public tables: if the SQL changes a column's name or type, the build fails.

## The answer

[`churn_reply_effect`](models/marts/churn_reply_effect.sql) compares cancellations within 90 days between customers whose first ticket got a reply within an hour and customers whose reply was slower.

| Comparison | Effect on cancellations |
|---|---:|
| Naive: all fast vs all slow | −1.1 points |
| Like with like: fast vs slow within the same ticket priority | **−3.5 points** |

The naive number is misleading because urgent tickets get the fastest replies and come from customers who were already about to leave. Comparing tickets of the same priority removes most of that bias. The data is synthetic, built with a true effect of −4.1 points, so the like-with-like comparison lands close to the real answer.

## Run it

Needs Python 3.10 or newer. The warehouse is [DuckDB](https://duckdb.org), a single local file, so there's no account or setup.

```bash
pip install -r requirements.txt
dbt build --profiles-dir .         # load seeds, build every model, run every test
dbt docs generate --profiles-dir . && dbt docs serve --profiles-dir .
```

CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) runs `sqlfluff lint` and `dbt build` on every pull request. Each merge to `main` publishes the [dbt docs site](https://tarifur904.github.io/analytics-engineering-portfolio/).

<sub>All data is made up. It describes no real company or customer.</sub>
