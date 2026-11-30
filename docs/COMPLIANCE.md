# Compliance traceability matrix

> **Version 0.1 (end of Phase 1). Status as of 30 Nov 2026.**
> This is a learning project on simulated data, so no law binds it. The matrix shows that each requirement a real deployment would face has a matching control, a test and evidence. It is not legal advice: a lawyer should confirm the legal points before any real deployment.

## How to read this

- **Requirement**: the duty and where it comes from.
- **Control**: the feature that meets it (C01 to C18).
- **Evidence**: the script, the check it runs, and the expected result.
- **Status**: Built, Partly built, Planned (with phase), or Production-only.

## Legal and policy basis

| Instrument | Status on 30 Nov 2026 | Duties used in this matrix |
|---|---|---|
| Digital Personal Data Protection (DPDP) Act 2023 and DPDP Rules 2025 (G.S.R. 846(E), 13 Nov 2025) | Most duties apply from 13 May 2027 | Second Schedule standards (a) to (h), which apply both to State benefits under section 7(b) with Rule 5 and to statistics under section 17(2)(b) with Rule 16; Rule 6 security safeguards; Rule 7 breach intimation |
| CERT-In Directions, 28 Apr 2022 | In force | Report incidents within 6 hours; keep ICT logs 180 days in India; sync clocks |
| CERT-In guidelines for government entities (30 Jun 2023) and Audit Policy Guidelines (25 Jul 2025) | In force | CISO, regular security audits, software bill of materials from vendors |
| UIDAI Aadhaar Data Vault, Circular 8 of 2025 | In force | Aadhaar numbers only in a vault; masked display |
| Collection of Statistics Act 2008, section 9 | In force | Statistical use only |
| GIGW 3.0 | In force | WCAG 2.1 Level AA accessibility |
| Odisha State Data Policy 2.0 (OSDP 2026) | Cabinet approved 22 Apr 2026; details from press reports, official text not yet checked | Open, registered and restricted tiers; department ownership; AES-256; multi-factor sign-in; audit logs; open data within 30 days |
| NDSAP 2012 and GODL-India; MoSPI NMDS 2.0 and SQAF; UN Fundamental Principles of Official Statistics | Standards | Open data with attribution; metadata; quality; confidentiality |

## Traceability matrix

| ID | Control | Requirement (source) | Evidence: script, check, expected result | Status |
|---|---|---|---|---|
| C01 | Data classification register | OSDP 2026 tiers; Second Schedule (c) | `09_meta_data_classification.sql`: Open 76, Restricted 74, personal data 0. New columns start as Restricted | Built |
| C02 | Processing register: purpose, legal route, owner, retention | Second Schedule (a), (b), (h) | `10_meta_processing_register.sql`: 12 datasets, all "Not personal data"; 0 datasets missing | Built |
| C03 | Data quality rules, saved results per run, department scorecard | Second Schedule (d); MoSPI SQAF; UN Principle 6 | `11` to `23`: 14 rules built; run 1 gave 4,538 flags (1,327 errors, 3,211 warnings) | Built |
| C04 | Encryption at rest (TDE, AES-256); certificate backed up; secrets kept out of Git | Rule 6(1)(a), (d); OSDP AES-256 | `24_security_tde.sql`: OISS_Practice encryption_state 3, AES 256, certificate backup date present; `.gitignore` blocks `*.cer` and `*.pvk` | Built |
| C05 | Roles and row-level security by district and department | Rule 6(1)(b); OSDP role-based access | To be built | Planned (Phase 2) |
| C06 | Append-only audit log kept at least 1 year | Rule 6(1)(c), (e); CERT-In 180 days; OSDP audit logs | Partly: `meta.dq_run` records who ran each quality run and when | Planned (Phase 2) |
| C07 | Maker-checker approval with version history | Second Schedule (d), (h); OSDP dataset versions | Partly: `07` keeps Provisional and Revised history | Planned (Phase 2) |
| C08 | Access review report | Rule 6(1)(b) | To be built | Planned (Phase 2) |
| C09 | Separate beneficiary zone and statistics zone | Section 17(2)(b); UN Principle 6; Collection of Statistics Act section 9 | To be built | Planned (Phase 3) |
| C10 | Tokenised beneficiary IDs, masked display, no Aadhaar field | Rule 6(1)(a); UIDAI vault and masking | To be built | Planned (Phase 3) |
| C11 | Retention and disposal job with a disposal log | Second Schedule (e); Rule 6(1)(e) | To be built | Planned (Phase 3) |
| C12 | Small-cell and secondary suppression on public outputs (threshold 10, example/assumed) | UN Principle 6; section 17(2)(b); OSDP re-identification audits | To be built | Planned (Phase 4) |
| C13 | Separate public report holding only suppressed aggregates; licence and attribution; NMDS metadata; release calendar | Publish to web limits; NDSAP and GODL; NMDS 2.0; OSDP 30-day release | To be built | Planned (Phase 4) |
| C14 | Accessibility check | GIGW 3.0; WCAG 2.1 AA | To be built | Planned (Phase 4) |
| C15 | Privacy notice and rights template | Rule 5; Second Schedule (g) | To be built | Planned (Phase 4) |
| C16 | Breach runbook and tabletop exercise record | CERT-In 6 hours; Rule 7 | To be built | Planned (Phase 4) |
| C17 | This traceability matrix | Second Schedule (h) | `docs/COMPLIANCE.md` | In progress |
| C18 | Simulated-data notice | Credibility | README disclaimer; `is_simulated = TRUE` on every row; `25_meta_dataset_notice.sql`: 1 notice, 0 unmarked rows | Partly built (report banner in Phase 4) |

## Production-only obligations

A portfolio cannot meet these. A real department would, so each has a named owner.

| Obligation | Source | Owner in production |
|---|---|---|
| Valid consent or a notified database, and notice at the point of collection | Section 7(b); Rule 5 | Scheme department |
| CISO; internal audit every 6 months; yearly third-party audit by a CERT-In empanelled auditor | CERT-In 2023 and 2025 | Department and E&IT Department |
| Incident report to CERT-In within 6 hours; breach intimation to the Board and affected persons | CERT-In 2022; Rule 7 | Department CISO |
| ICT logs for 180 days within India; clocks synced to NIC or NPL time servers | CERT-In 2022 | Hosting team |
| Hosting on the Odisha State Data Centre, GO Cloud or a MeitY-empanelled cloud | OSDP 2026; OCAC practice | E&IT Department and OCAC |
| Security terms in processor contracts; software bill of materials from vendors | Rule 6(1)(f); CERT-In 2023 | Department procurement |
| Multi-factor sign-in for all users | OSDP 2026 (as reported) | Tenant administrator |
| STQC certification of the public site | GIGW 3.0 | Department |
| Aadhaar Data Vault with a hardware security module, if Aadhaar authentication is ever used | UIDAI Circular 8 of 2025 | Department, as a requesting entity |

## Known limits of the data quality rules

- **DQ02 outliers** are flags for review, not rejections. About 300 of the 883 flags are not planted problems.
- **DQ07** does not catch 8 of the 37 planted drops in "as on 31 March" stocks, because those stocks can fall legitimately.
- **DQ11** catches 83% of material double counts (town figure at least 5% of the block target). Smaller ones cannot be told apart from normal variation.
- **DQ05** derives expected returns from reporting history, because there is no official list of which unit must report which scheme.
- Thresholds marked "example/assumed" in `meta.dq_rule.threshold_source` are design choices, not official standards.

## Verification notes

- OSDP 2026 provisions come from press reports, mainly Business Standard (20 May 2026). The official policy text has not yet been checked.
- The DPDP statistical exemption is Rule 16 in the gazette text; some secondary sources say Rule 15.
- Legal status was checked on 30 Nov 2026.

## How to re-check

1. Run `sql/01` to `sql/25` in order (see the README).
2. Run `EXEC meta.usp_run_dq;`
3. Compare each file's checks with the expected results above.

## Main sources

- [PIB: DPDP Rules 2025 notified](https://static.pib.gov.in/WriteReadData/specificdocs/documents/2025/nov/doc20251117695301.pdf)
- [CERT-In Directions, 28 Apr 2022](https://www.cert-in.org.in/PDF/CERT-In_Directions_70B_28.04.2022.pdf)
- [UIDAI Circular 8 of 2025, Aadhaar Data Vault](https://uidai.gov.in/images/Circular_8_of_2025-Revised_guidelines_for_ADV_HSM.pdf)
- [Business Standard: Odisha State Data Policy 2026](https://www.business-standard.com/economy/news/odisha-rolls-out-comprehensive-data-policy-to-drive-governance-reforms-126052001568_1.html)
- [Government Open Data License - India](https://data.gov.in/government-open-data-license-india)
- [MoSPI National Metadata Structure 2.0](https://mospi.gov.in/sites/default/files/NMDS%202.0_05122024.pdf)
- [UN Fundamental Principles of Official Statistics](https://unstats.un.org/UNSD/dnss/gp/FP-New-E.pdf)
- [Microsoft: Transparent data encryption](https://learn.microsoft.com/en-us/sql/relational-databases/security/encryption/transparent-data-encryption)