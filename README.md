# Multi-department Scheme Monitoring: an independent practice build of an integrated statistics pipeline

*Simulated data · SQL Server · Python · Power BI*

> **Disclaimer.** This is an independent learning and portfolio project. **Every number, date, ID and beneficiary record in it is simulated.** Geography names and scheme names, dates and status are real and come from the public sources listed below. No confidential or personal data is used. The project is **not affiliated with, endorsed by or produced for** the Government of Odisha, the Directorate of Economics & Statistics (DE&S), the World Bank or any consulting firm. Do not quote any figure from this repository as official data.

## What this project is

Government departments send monitoring data in different shapes: the same place spelt three ways, different geography levels, provisional and revised versions of one figure, schemes that were renamed, merged or closed. Before a dashboard can be trusted, someone has to make those returns agree, and be able to explain every number.

This project practises that end to end for **6 departments, 19 schemes and 10 financial years (FY 2016-17 to FY 2025-26)**, at every level from **district → sub-division → block / urban local body (ULB) → beneficiary**:

1. **Simulate** realistic departmental returns with known, planted problems, and an answer key (Python, standard library only).
2. **Stage, check and clean** them in SQL Server with numbered, re-runnable T-SQL (Transact-SQL) scripts: 14 data quality rules, scored against the answer key.
3. **Model and report** in Power BI: coverage, timeliness, reconciliation and data-quality pages *(Phase 4)*.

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

Every problem below is planted on purpose and listed row by row in `data/answer_key/90_answer_key.csv`, so each rule can be tested against a known answer.

- **Geography**: district and ULB spellings differ by department (Khurda/Khordha, Jaypore/Jeypore); misspelt names not in the master; the same block name in several districts; a block and a ULB with the same name (Jeypore, Koraput, Kotpad); electricity reported by electrical circle instead of district; new ULBs also counted inside their parent block.
- **Scheme status**: renamed and merged schemes; years before a scheme started, or after it ended, that should be blank but show 0.
- **Periods**: part-year coverage; calendar-year figures sent in a financial-year return.
- **Values**: blanks, an extra digit (×10), negatives, lakhs instead of counts, cumulative totals that fall.
- **Versions**: exact duplicates; provisional and revised rows for the same unit and year.
- **Timeliness and reconciliation**: late and missing returns; district totals that do not match the sum of their blocks and ULBs.
- **Beneficiary level** (pilot district Koraput): the same person twice, payments after death, missing bank seeding, eligibility mismatches.

## Results so far (Phase 1)

**14 data quality rules** run with one command (`EXEC meta.usp_run_dq;`), and every flag is saved per run. Scored against the answer key (`sql/28_answer_key_score.sql`):

| Measure | Result |
|---|---|
| Planted problem types in the two fact files | 27 (25 scored; 2 are series notes, not row errors) |
| Types caught at least once | **25 of 25** |
| Planted problems caught | **2,498 of 2,685 (93.0%)** |
| Weakest areas (known limits) | Towns counted inside blocks 74% (small ones cannot be told apart from normal variation); drops in "as on 31 March" stocks 86%; repeated district returns 87% |

The clean layer (`fact.scheme_achievement`) holds 45,760 returns, each tagged with its quality status: 44,294 Clean, 1,157 Warning, 309 Error. Nothing is deleted or silently corrected.

**Koraput, Madhu Babu Pension Yojana, FY 2024-25.** The district return says **141,968** pensioners paid; the block and ULB rows add up to **251,819**. The gap is fully explained: two blocks sent provisional *and* revised figures (−14,605, removed by the latest-version rule); one block reported 105,750 instead of 10,575 (−95,175, flagged by the outlier rule with a modified z-score of 711.9); the last **71** is timing. The three places that appear twice (Koraput, Kotpad, Jeypore) are a block and a ULB with the same name, not duplicates.

## Progress

- [x] Simulated dataset, answer key and validator
- [x] **Phase 1, trusted numbers** (Steps 1-29): staging, governance registers, 14 data quality rules, saved runs and scorecard, encryption at rest, answer-key score, clean `dim` / `fact` layer
- [ ] **Phase 2, controlled process**: submit / accept / approve workflow, roles and row-level security, audit log, nightly job
- [ ] **Phase 3, scale and beneficiaries**: registers for all 30 districts, beneficiary checks, backup and restore drill
- [ ] **Phase 4, report and reach**: Power BI report (saved as a Power BI Project, PBIP), public page with suppressed aggregates, live link

## Documentation

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md): layers, schemas, how a run works, mapping to GSBPM v5.1
- [`docs/COMPLIANCE.md`](docs/COMPLIANCE.md): each control traced to Indian and Odisha requirements (DPDP Act and Rules, CERT-In, UIDAI, GIGW, Odisha State Data Policy 2026), with evidence and status
- [`docs/DATA_README.md`](docs/DATA_README.md): data dictionary, scheme lineage, verification register

## SQL steps

Run in order in SSMS (SQL Server Management Studio). Each file can be re-run safely and ends with checks, with the expected results written in its comments. Gaps in the numbering (14, 26, 27) are steps that changed an earlier file or added documentation.

| File | What it does | Expected check |
|---|---|---|
| `01` | Creates the `OISS_Practice` database and the `stg`, `dim`, `fact` schemas | 3 schemas |
| `02`-`05` | Stage the masters and the local returns as departments sent them | 30 districts; 314 blocks; 118 ULBs; 46,137 returns |
| `06` | Stages district returns and runs the first reconciliation | 4,149 rows; Koraput gap explained |
| `07` | Latest-version rule (DQ01) | 45,946 rows kept, 191 set aside |
| `08` | Governance schemas `meta`, `wf`, `audit` | 6 schemas |
| `09` | Data classification register: open / registered / restricted, personal-data flag | Every column classified; new columns default to Restricted |
| `10` | Processing register: purpose, legal route, owner, retention | 12 datasets |
| `11` | Data quality rule register, with the source of every threshold | 14 rules, 6 dimensions |
| `12` | DQ02 outliers (modified z-score) | 883 flags; Laxmipur z = 711.92 |
| `13` | DQ03 negatives, DQ04 blanks, DQ06 above target | 77 / 170 / 486 |
| `15` | DQ07 cumulative falls, DQ09 wrong period, DQ10 undated | 39 / 43 / 83 |
| `16` | Geography resolver and DQ08 unknown places | 144 unresolved; 4,628 alternative spellings standardised |
| `17` | DQ13 zero for not applicable, DQ14 outside validity dates | 103 / 23 |
| `18` | DQ05 missing submissions | 640 gaps |
| `19` | Resolver stored in an indexed table (performance) | Missing-returns check from 3 min 57 s to 6 s |
| `20` | DQ11 towns counted inside blocks | 291 |
| `21` | DQ12 district return reconciliation | 1,365 |
| `22` | All flags in one results view | 4,538 flags |
| `23` | Saved runs (`meta.usp_run_dq`) and department scorecard | 1,327 errors, 3,211 warnings |
| `24` | Encryption at rest (TDE, AES-256) | encryption_state 3 |
| `25` | Simulated-data notice used by every report page | 1 notice; 0 unmarked rows |
| `28` | Answer-key score (Phase 1 exit check) | 2,498 of 2,685 caught |
| `29` | Clean `dim` / `fact` layer with quality status | 45,760 rows |

## Design choices

- **Staging is text only.** A bad value never stops a load; problems are found by queries, not by load errors.
- **Flag, don't auto-correct.** Suspicious values are flagged and kept, so every change can be explained.
- **Blank is not zero.** "Not reported" and "reported as 0" stay different all the way to the report.
- **Rules as data.** Each rule's logic, threshold and the source of that threshold live in a register, so evidence-based thresholds and assumed ones are told apart.
- **Measured, not claimed.** Every rule is scored against the answer key, and its known limits are written down.
- **Name is not identity.** Places are keyed by district, level and name, because block names repeat across districts.
- **Default deny.** New columns are classified Restricted until reviewed.
- **Views for logic, tables for heavy results.** Expensive steps are stored in indexed tables and refreshed by procedures.
- **Re-runnable scripts with expected results.** Anyone can rebuild the database and check they get the same numbers.

## How to reproduce

**You need:** SQL Server (the free Developer edition is enough) and SSMS; Python 3.9 or later to regenerate data; Power BI Desktop for the report.

1. **Data.** The CSV files used by the SQL steps are in `data/`. To regenerate everything, including the large beneficiary registers that are not stored here:
   ```
   python data_generator/gen_oiss_sim.py --out out
   python data_generator/validate.py out
   ```
   The validator prints `OK` when the registers agree with the "true" values. Same seed, same data.
2. **Database.** In SSMS, run the files in `sql/` in order. For files 02-06 and 28, turn on SQLCMD Mode (Query menu → SQLCMD Mode) and set the `DataFolder` line at the top to your `data` folder. For file 24, follow its comments: type your own passwords in an unsaved copy and keep the certificate backup outside the repository.
3. **Run the checks and build the clean layer:**
   ```
   EXEC meta.usp_run_dq;
   EXEC fact.usp_load_scheme_achievement;
   ```

`BULK INSERT` reads the CSV files from the computer where SQL Server runs. On a local install that is your own PC; with Windows sign-in, it reads them with your Windows account's permissions.

## Assumptions and limitations

- Due dates used for timeliness are **example/assumed**: unit returns 30 June and district returns 15 July after the financial year.
- Thresholds marked "example/assumed" in `meta.dq_rule` (for example the 1% district tolerance) are design choices, not official standards. The outlier cut-off of 3.5 follows Iglewicz and Hoaglin's published method.
- Expected returns are derived from reporting history, because there is no official list of which unit must report which scheme.
- The electrical circle → district weights, the water operator per ULB and the pension rates in the payment ledger are **illustrative**, not official.
- LGD (Local Government Directory) codes are not filled in yet. 57 of the 58 sub-divisions were identified, and the block → sub-division mapping is low confidence in Gajapati, Keonjhar, Mayurbhanj, Sambalpur and Sundargarh.
- Scheme names, dates and status were checked on 28 Nov 2026; legal and policy status on 30 Nov 2026. Conflicting and unverified points are listed in [`docs/DATA_README.md`](docs/DATA_README.md) and [`docs/COMPLIANCE.md`](docs/COMPLIANCE.md).

## Repository layout

```
├── README.md
├── LICENSE
├── .gitignore
├── sql/                 numbered T-SQL scripts, run in order
├── data_generator/      Python generator and validator (standard library only)
├── data/                CSV files 01-11 used by the SQL steps
│   └── answer_key/      planted problems and "true" values (files 25, 90, 91)
├── docs/
│   ├── ARCHITECTURE.md  layers, schemas, GSBPM mapping
│   ├── COMPLIANCE.md    compliance traceability matrix
│   └── DATA_README.md   data dictionary, scheme lineage, verification register
└── powerbi/             Power BI Project files (Phase 4)
```

## Built with

SQL Server 2025 (Enterprise Developer edition) · SSMS 22 · Python 3.13 · Power BI Desktop · Git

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