# Odisha Scheme Monitoring: a practice project (SQL Server + Power BI)

> **Disclaimer.** This is an independent learning and portfolio project. **Every number, date, ID and beneficiary record in it is simulated.** Geography names and scheme names, dates and status are real and come from the public sources listed below. No confidential or personal data is used. The project is **not affiliated with, endorsed by or produced for** the Government of Odisha, the Directorate of Economics & Statistics (DE&S), the World Bank or any consulting firm. Do not quote any figure from this repository as official data.

## What this project is

Government departments send monitoring data in different shapes: the same place spelt three ways, different geography levels, provisional and revised versions of one figure, schemes that were renamed, merged or closed. Before a dashboard can be trusted, someone has to make those returns agree, and be able to explain every number.

This project practises that end to end for **6 departments, 19 schemes and 10 financial years (FY 2016-17 to FY 2025-26)**, at every level from **district → sub-division → block / urban local body (ULB) → beneficiary**:

1. **Simulate** realistic departmental returns with known, planted problems, and an answer key (Python, standard library only).
2. **Stage, reconcile and clean** them in SQL Server with numbered, re-runnable T-SQL (Transact-SQL) scripts.
3. **Model and report** in Power BI: coverage, timeliness, reconciliation and data-quality pages *(in progress)*.

### Why these departments and schemes

The design follows the publicly stated development objective of the World Bank-supported Odisha State Capability and Resilient Growth Program (P175811): protecting poor and vulnerable households in Odisha from the impact of economic and climate shocks. DE&S's public project page describes the programme's work on strengthening the state's statistical system.

So the scheme set is the household safety net (pensions, food security, health assurance, housing, water, electricity, urban livelihoods) plus two economic-activity series (trade licences, tourism). The simulated series include shock patterns: a COVID dip in FY 2020-21, and a cyclone-year dip in tourism.

| Department | Schemes (codes) |
|---|---|
| Health & Family Welfare | Janani Suraksha Yojana (HFW01), state health assurance lineage (HFW02), Universal Immunisation Programme (HFW03) |
| Food Supplies & Consumer Welfare | National Food Security Act (FSC01), State Food Security Scheme (FSC02), ration card applications (FSC03) |
| Social Security & Empowerment of Persons with Disabilities | Madhu Babu Pension Yojana (SSE01), National Social Assistance Programme pensions (SSE02) |
| Housing & Urban Development | PMAY-Urban (HUD01), DAY-NULM (HUD02, historical only), urban water supply (HUD03), trade licences (HUD04) |
| Energy | Low-tension (LT) domestic consumers by electrical circle (ENE01), household electrification (ENE02), rooftop solar (ENE03), PM-KUSUM solar pumps (ENE04) |
| Tourism | Tourist visits (TOU01), tourism policy incentives (TOU02), hotel rooms (TOU03) |

Scheme lineage handled in the data, for example: health assurance BSKY → GJAY → AB PM-JAY–GJAY (from 11 Apr 2025); DAY-NULM ended 30 Sep 2024, so later years must be blank; PMAY-U 2.0 approved 9 Aug 2024; four electricity DISCOMs (distribution companies) taken over by successor companies between Jun 2020 and Apr 2021; Puri upgraded to a Municipal Corporation and four new NACs (Notified Area Councils) created from 31 Dec 2025 (one source gives 1 Jan 2026 for Puri). The full lineage table, with sources, is in [`docs/DATA_README.md`](docs/DATA_README.md).

## The data problems built in

Every problem below is planted on purpose and listed row by row in `data/answer_key/90_answer_key.csv`, so each cleaning rule can be tested against a known answer.

- **Geography**: district and ULB spellings differ by department (Khurda/Khordha, Jaypore/Jeypore); misspelt names not in the master; the same block name in several districts; a block and a ULB with the same name (Jeypore, Koraput, Kotpad); electricity reported by electrical circle instead of district; new ULBs also counted inside their parent block.
- **Scheme status**: renamed and merged schemes; years before a scheme started, or after it ended, that should be blank but show 0.
- **Periods**: part-year coverage; calendar-year figures sent in a financial-year return.
- **Values**: blanks, an extra digit (×10), negatives, lakhs instead of counts, cumulative totals that fall.
- **Versions**: exact duplicates; provisional and revised rows for the same unit and year.
- **Timeliness and reconciliation**: late and missing returns; district totals that do not match the sum of their blocks and ULBs.
- **Beneficiary level** (pilot district Koraput): the same person twice, payments after death, missing bank seeding, eligibility mismatches.

## Progress

- [x] Simulated dataset, answer key and validator
- [x] **Steps 1-7**: database, staging of 11 files, first reconciliation, latest-version rule
- [ ] Next rules: flag outliers, fix period and geography issues, map to the master lists, build clean `dim` / `fact` tables
- [ ] Beneficiary registers (Koraput)
- [ ] Power BI model and report (saved as a Power BI Project, PBIP)
- [ ] Live report link

## SQL steps

Run in order in SSMS (SQL Server Management Studio). Each file can be re-run safely and ends with checks, with the expected results written in its comments.

| File | What it does | Expected check |
|---|---|---|
| `01_create_database_and_schemas.sql` | Creates the `OISS_Practice` database and the `stg`, `dim`, `fact` schemas | 3 schemas |
| `02_stage_district.sql` | Stages the district master | 30 rows |
| `03_stage_subdivision_block_ulb.sql` | Stages sub-divisions, blocks, ULBs | 57 / 314 / 118 |
| `04_stage_other_masters.sql` | Stages aliases, schemes, scheme versions, reporting entities, circle-district bridge | 61 / 19 / 190 / 10 / 34 |
| `05_stage_fact_local_annual.sql` | Stages block / ULB / circle / district returns as departments sent them | 46,137 rows |
| `06_stage_district_return_and_reconcile.sql` | Stages district returns and runs the first reconciliation | 4,149 rows; Koraput gap explained |
| `07_view_latest_version.sql` | View that keeps one latest version per unit and year | 45,946 rows (191 set aside) |

### First finding: Koraput, Madhu Babu Pension Yojana, FY 2024-25

The district return says **141,968** pensioners paid. The 20 block and ULB rows add up to **251,819**. The gap is fully explained:

1. Two blocks sent both a provisional and a revised figure, and both were counted: **−14,605**.
2. One block reported 105,750 instead of 10,575, an extra digit: **−95,175**.
3. The last **71** is timing: the district total used the provisional figures.

The three places that appear twice (Koraput, Kotpad, Jeypore) are a block and a ULB with the same name, not duplicates. So the geography key has to be district + level + name.

## Design choices

- **Staging is text only.** A bad value never stops a load; problems are found by queries, not by load errors.
- **Flag, don't auto-correct.** Suspicious values are flagged and kept, so every change can be explained.
- **Blank is not zero.** "Not reported" and "reported as 0" stay different all the way to the report.
- **Latest-version rule as a view.** Revised beats provisional, then the latest received date wins. The reporting entity is part of the key, so the old and new DISCOM rows in a takeover year are not merged.
- **Re-runnable scripts with expected results.** Anyone can rebuild the database and check they get the same numbers.

## How to reproduce

**You need:** SQL Server (the free Developer edition is enough) and SSMS; Python 3.9 or later to regenerate data; Power BI Desktop for the report.

1. **Data.** The CSV files used by Steps 1-7 are in `data/`. To regenerate everything, including the large beneficiary registers that are not stored here:
   ```
   python data_generator/gen_oiss_sim.py --out out
   python data_generator/validate.py out
   ```
   The validator prints `OK` when the registers agree with the "true" values. Same seed, same data.
2. **Database.** In SSMS, open the files in `sql/` in order. For files 02-06, turn on SQLCMD Mode (Query menu → SQLCMD Mode) and set the `DataFolder` line at the top to your data folder. Run each file (F5) and compare the results with the expected values in its comments.

`BULK INSERT` reads the CSV files from the computer where SQL Server runs. On a local install that is your own PC; with Windows sign-in, it reads them with your Windows account's permissions.

## Assumptions and limitations

- Due dates used for timeliness are **example/assumed**: unit returns 30 June and district returns 15 July after the financial year.
- The electrical circle → district weights, the water operator per ULB and the pension rates in the payment ledger are **illustrative**, not official.
- LGD (Local Government Directory) codes are not filled in yet. 57 of the 58 sub-divisions were identified, and the block → sub-division mapping is low confidence in Gajapati, Keonjhar, Mayurbhanj, Sambalpur and Sundargarh.
- Scheme names, dates and status were checked on 28 Nov 2026. Conflicting and unverified points are listed in the verification register in [`docs/DATA_README.md`](docs/DATA_README.md).

## Repository layout

```
├── README.md
├── .gitignore
├── sql/                 numbered T-SQL scripts, run in order
├── data_generator/      Python generator and validator (standard library only)
├── data/                CSV files 01-11 used by the SQL steps
│   └── answer_key/      planted problems and "true" values (files 25, 90, 91)
├── docs/
│   └── DATA_README.md   data dictionary, scheme lineage, verification register
└── powerbi/             Power BI Project files (coming)
```

## Built with

SQL Server 2025 (Developer edition) · SSMS 22 · Python 3.13 · Power BI Desktop · Git

## Data sources and attribution

All values are simulated. Names and facts come from:

- **Districts**: Government of Odisha, [list of districts](https://odisha.gov.in/about-us/districts)
- **Sub-divisions and blocks**: Information & Public Relations Department, [Odisha Reference Annual 2017, pp. 288-294](https://magazines.odisha.gov.in/orissaannualreference/ORA-2017/pdf/page-288-294.pdf)
- **Urban local bodies**: State Election Commission, Odisha, [district-wise list of Municipalities and NACs (2022)](https://jharsuguda.odisha.gov.in/sites/default/files/2023-06/2022013196.pdf), plus news reports for the changes from 31 Dec 2025
- **Programme context**: World Bank, [Program Appraisal Document, P175811](https://documents.worldbank.org/en/publication/documents-reports/documentdetail/099222003092324716) and [press release, 28 Mar 2023](https://www.worldbank.org/en/news/press-release/2023/03/28/world-bank-approves-100-million-to-increase-social-protection-and-disaster-resilience-in-odisha); DE&S Odisha, [projects page](https://des.odisha.gov.in/en/pages/projects)
- **Schemes**: official sources for each scheme are in the `sources` column of `data/06_dim_scheme.csv`

No dataset from data.gov.in is used, so the Government Open Data License – India (GODL) attribution does not apply yet. If real data.gov.in files are added later, their provider, source, licence and URL will be credited here and on the report's About page.

## Licence

Released under the [MIT License](LICENSE). It covers the code and the simulated data in this repository. Place names, scheme facts and the documents linked above belong to their original publishers.

## Author

Bikram Keshari Samal · [LinkedIn](https://www.linkedin.com/in/bksamal-consultant/) · [bkdigital.tech](https://bkdigital.tech)
