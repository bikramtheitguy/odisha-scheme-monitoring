# Architecture

> Version 0.1 (Phase 1). Status as of 30 Nov 2026. All data in this project is simulated.

## Flow at a glance

```mermaid
flowchart LR
    SRC["CSV returns, files 01-11"] --> STG["stg: tables as received, all text"]
    STG --> LAT["stg.v_fact_local_latest: one latest version"]
    LAT --> GEO["stg.geo_resolved: places matched to master IDs"]
    GEO --> DQ["meta: 14 rule views, DQ01-DQ14"]
    DQ --> RES["meta.dq_result: saved per run"]
    RES --> SC["Scorecard by department"]
    GEO --> CLEAN["dim and fact: clean layer (next)"]
    CLEAN --> WF["wf: approval workflow (Phase 2)"]
    WF --> INT["Power BI internal model with row-level security (Phase 4)"]
    WF --> PUB["Public model: suppressed aggregates only (Phase 4)"]
```

## Schemas

| Schema | Purpose | Status |
|---|---|---|
| `stg` | Data exactly as received (all text), plus the latest-version view and the geography resolver | Built |
| `meta` | Registers and rules: classification, processing purposes, data quality rules, run log, saved results, dataset notice | Built |
| `dim` | Clean reference tables: district, block, ULB, scheme, year | Next (Phase 1) |
| `fact` | Clean scheme figures, keyed to `dim`, each row carrying its quality status | Next (Phase 1) |
| `wf` | Approval workflow: submit, accept, approve, with history | Phase 2 |
| `audit` | Append-only log of every change and approval, kept at least one year | Phase 2 |

Separate schemas make permissions simple: for example, an analyst can read `fact` but never write to `audit`.

## Main objects

**stg (staging)**
- Masters: `district`, `subdivision`, `block`, `ulb`, `geo_alias`, `scheme`, `scheme_version`, `reporting_entity`, `bridge_circle_district`
- Returns: `fact_local_annual` (block, ULB, circle, district rows) and `fact_district_return`
- `v_fact_local_latest`: keeps one version per unit and year (Revised beats Provisional, then latest received)
- `v_geo_resolve_logic` → `usp_refresh_geo_resolved` → `geo_resolved` (indexed table) → `v_geo_resolved`

**meta (metadata and quality)**
- Registers: `data_classification` (C01), `processing_register` (C02), `dq_rule` (C03), `dataset_notice` (C18)
- Rule views: `v_dq01_set_aside`, `v_dq02_outlier`, `v_dq_row_checks`, `v_dq05_missing`, `v_dq_time_checks`, `v_dq08_geography`, `v_dq_validity_checks`, `v_dq11_urban_in_block`, `v_dq12_district_return`
- `v_dq_results`: all flags in one shape, with dimension and severity from the register
- `usp_run_dq` → `dq_run` (run log) and `dq_result` (saved flags) → `v_dq_result_latest` → `v_dq_scorecard_department`

## How a run works

1. Load the returns into `stg` (files 02 to 06).
2. Run `EXEC meta.usp_run_dq;`. It refreshes the geography resolver, runs all 14 rules, and saves every flag under a new run number with the time and user.
3. Read the scorecard and the latest results. In Phase 2 this step becomes the approval workflow.

## Mapping to GSBPM v5.1

The Generic Statistical Business Process Model (GSBPM) is the standard process model for official statistics.

| GSBPM phase or sub-process | Where it happens here |
|---|---|
| 1 Specify needs | Benchmark and compliance review; scheme selection |
| 2 Design | This document; rule register; classification and processing registers |
| 3 Build | Numbered SQL scripts; data generator; validator |
| 4.3 Run collection, 4.4 Finalise collection | Staging loads, files 02 to 06 (Phase 2: upload portal) |
| 5.1 Integrate data | Latest-version view; district returns joined with unit returns |
| 5.2 Classify and code | Geography resolver: places matched to master IDs through names and aliases |
| 5.3 Review and validate | Data quality rules DQ01 to DQ14 |
| 5.4 Edit and impute | Not automatic: problems are flagged, and corrections go through the approval workflow (Phase 2) |
| 5.7 Calculate aggregates, 5.8 Finalise data files | District reconciliation (DQ12); clean `fact` layer (next) |
| 6.2 Validate outputs | Department scorecard; reconciliation with district returns |
| 6.4 Apply disclosure control | Small-cell suppression on public outputs (Phase 4) |
| 7 Disseminate | Power BI report and open-data page (Phase 4) |
| 8 Evaluate | Answer-key score for every rule (next); run history in `meta.dq_run` |

## Design decisions

- **Staging is text only**, so a bad value never stops a load; problems are found by queries.
- **Flag, don't auto-correct.** Every flagged value is kept, so every change can be explained.
- **Rules as data.** Each rule's logic, threshold and the source of that threshold live in `meta.dq_rule`, so evidence-based thresholds and assumed ones are told apart.
- **Default deny.** New columns are classified Restricted until someone reviews them.
- **Name is not identity.** Units are keyed by district, level and name, because block names repeat across districts.
- **Views for logic, tables for heavy results.** The resolver is stored in an indexed table, which cut the missing-returns check from 3 min 57 s to 6 s.
- **Saved results per run** give speed for reports and an audit trail for approvals.

## Security

- Encryption at rest with TDE (AES-256); the certificate and private key are backed up outside the repository (C04).
- No secrets in Git: placeholders in scripts; `.gitignore` blocks certificate and key files.
- Schema separation now; roles and row-level security in Phase 2 (C05).
- The public report gets its own model with suppressed aggregates only, because Publish to web does not support row-level security and exposes the data behind visuals (C13).

See [`COMPLIANCE.md`](COMPLIANCE.md) for how each control maps to Indian and Odisha requirements.