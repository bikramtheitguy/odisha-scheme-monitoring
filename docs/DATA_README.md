# OISS practice dataset — multi-department, multi-level, 10 years

**SIMULATED VALUES. Real names.** Every number, date, ID and register record in these files is invented. Geography names, scheme names, scheme dates and scheme status are real and were checked on 28 Nov 2026 (sources in `06_dim_scheme.csv` and below). Do not present any figure from these files as official data.

Built for practising the Odisha Integrated Statistical System (OISS) style dashboard: district → sub-division → block / ULB → beneficiary, FY 2016-17 to FY 2025-26.

## Why these schemes
The World Bank's Odisha State Capability and Resilient Growth Program (P175811) has the development objective of protecting poor and vulnerable households in Odisha from economic and climate shocks; DE&S runs its statistical-system strengthening component. So the scheme set is the household safety net (pensions, food security, health assurance, housing, water, electricity, urban livelihoods) plus economic-activity series (trade licences, tourism), and the simulated series carry shock signatures: a COVID dip in FY 2020-21 and a cyclone-year dip for Puri tourism in FY 2019-20 (pattern inspired by Cyclone Fani, May 2019).

Sources: World Bank PAD page (documents.worldbank.org/…/099222003092324716), World Bank press release 28 Mar 2023, DE&S project page (des.odisha.gov.in/en/pages/projects).

## Files

| File | Rows | Grain / key |
|---|---|---|
| 01_dim_district | 30 | district_id; state-portal spelling |
| 02_dim_subdivision | 57 | subdivision_id (source says 58 — one not identified) |
| 03_dim_block | 314 | block_id; real names; simulated population |
| 04_dim_ulb | 118 | ulb_id; 113 base ULBs + Puri MC + 4 new NACs; valid_from / valid_to |
| 05_geo_alias | 61 | alias → canonical id (districts, ULBs, circles, tourist centres) |
| 06_dim_scheme | 19 | scheme registry: status, verification, sources |
| 07_scheme_version | 190 | scheme × FY: name as reported, status, months covered |
| 08_reporting_entity | 10 | DISCOM predecessors/successors, PHEO, WATCO |
| 09_bridge_circle_district | 34 | electrical circle ↔ district with weights (**illustrative, not official**) |
| 10_fact_local_annual | 46,137 | scheme × block/ULB/circle/district × FY, **as departments send it** |
| 11_fact_district_return | 4,149 | scheme × district × FY return, for reconciliation with file 10 |
| 20_ben_pension_register | 175,522 | MBPY + NSAP pensioners, pilot district Koraput |
| 21_ben_pension_ledger_FY2025-26 | 1,891,150 | monthly pension payments Apr 2025 – Mar 2026 |
| 22_ben_ration_card_register | 341,817 | NFSA (AAY/PHH) + SFSS cards, household level |
| 23_ben_jsy_register | 58,436 | JSY beneficiaries FY 2024-25 and 2025-26 |
| 24_ben_pmayu_register | 4,084 | PMAY-U / 2.0 houses in Koraput ULBs, sanction → completion |
| answer_key/25_reconciliation | 116 | register totals per unit (should equal the true values) |
| answer_key/90_answer_key | 10,388 | every planted problem: file, record, type, detail |
| answer_key/91_truth_local_annual | 46,424 | clean "true" values before problems were planted |

Fact rows per scheme: blocks + ULBs for HFW01-03, FSC01-03, SSE01-02 (~4,250 each); ULBs for HUD01-04 (~1,130 each); blocks for ENE02, ENE04 (~3,080); districts for ENE03, TOU01-03 (~290); 21 DISCOM circles for ENE01.

## Schemes (real lineage, simulated values)

| Code | Department | Lineage in the 10 years | Status 28 Nov 2026 |
|---|---|---|---|
| HFW01 | Health | NHM – JSY | Active |
| HFW02 | Health | BKKY/RSBY → BSKY (15 Aug 2018) → GJAY (renamed 2024-25) → AB PM-JAY–GJAY (11 Apr 2025) | Active, converged |
| HFW03 | Health | UIP / Mission Indradhanush | Active |
| FSC01 | Food Supplies | NFSA (from Nov–Dec 2015); free foodgrains from Jan 2024; e-KYC deletions from Aug 2024 | Active |
| FSC02 | Food Supplies | SFSS from 2 Oct 2018 (blank before) | Active |
| FSC03 | Food Supplies | Ration card applications (2025-26 special drive) | Active |
| SSE01 | Social Security | Madhu Babu Pension Yojana (quota-bound; cap removed 10 Nov 2026, after this data) | Active |
| SSE02 | Social Security | NSAP – IGNOAPS / IGNWPS / IGNDPS | Active |
| HUD01 | H&UD | PMAY-U → PMAY-U & 2.0 combined (2.0 approved 9 Aug 2024) | Active |
| HUD02 | H&UD | DAY-NULM, **ended 30 Sep 2024** — FY 2025-26 must be blank | Historical only |
| HUD03 | H&UD | Urban water: state plan/AMRUT → BASUDHA → Drink from Tap → AMRUT 2.0 | Active |
| HUD04 | H&UD | Trade licence: offline → e-Municipality → SUJOG (Bhubaneswar on its own system) | Active |
| ENE01 | Energy | LT consumers by circle: CESU→TPCODL (1 Jun 2020), WESCO→TPWODL & SOUTHCO→TPSODL (1 Jan 2021), NESCO→TPNODL (1 Apr 2021) | Active |
| ENE02 | Energy | DDUGJY → Saubhagya (Oct 2017) → closed 31 Mar 2022 → RDSS left-out households | RDSS active to Mar 2028 |
| ENE03 | Energy | Rooftop Phase I → Phase II (19 Feb 2019) → PM Surya Ghar (Feb 2024) | Active |
| ENE04 | Energy | PM-KUSUM from Mar 2019 (blank before) | Phase I ended Mar 2026 |
| TOU01 | Tourism | Tourist visits (statistical series, no target) | Active |
| TOU02 | Tourism | Tourism Policy 2016 → 2022 (Dec 2022) → Amendment 2026 (9 Jan 2026) | Active |
| TOU03 | Tourism | Hotel rooms (statistical series, no target) | Active |

## Problems planted (see answer_key/90_answer_key.csv)
- **Geography**: district spellings differ by department (Khurda/Khordha, Sundergarh, Nawarangpur, Baleshwar, Kendujhar…); ULB spellings differ by source (Jaypore/Jeypore, Berhampur/Brahmapur…); misspelt block/ULB names not in the master; same block name in several districts (Nuagaon ×3); a block named Rayagada in Gajapati; Energy reports by electrical circle, not district; tourism sometimes reports a tourist centre (Konark) instead of the district; Puri upgraded to MC on 31 Dec 2025 but still reported as "Puri Municipality"; 4 new NACs from 31 Dec 2025 also counted inside their parent block; urban figures added into the same-name block (double count).
- **Scheme lineage and status**: renamed and converged schemes, two versions in one return (PMAY-U + 2.0), pre-launch years (SFSS, PM-KUSUM) and an ended scheme (DAY-NULM) that must be blank — some rows wrongly show 0 or a carried-forward value; a definition break in health assurance in FY 2018-19.
- **Periods**: part-year coverage (months_covered < 12); calendar-year figures sent in a financial-year return (tourism).
- **Values**: blanks, an extra digit (×10), negatives, lakh instead of count, cumulative series that fall, completions above sanctions.
- **Duplicates and revisions**: exact duplicates; provisional + revised pairs for FY 2024-25; DISCOM predecessor part-year closing stock in FY 2020-21.
- **Timeliness**: due dates are **example/assumed** (unit returns 30 June, district returns 15 July after the FY); lateness varies by department; some FY 2025-26 returns not received by 28 Nov 2026; some missing received dates.
- **Reconciliation**: district returns that exclude ULBs, repeat last year, or differ from the block/ULB sum by 2–4%.
- **Beneficiary level (Koraput)**: same person twice in MBPY, same person in MBPY and NSAP (the convergence rule was not verified, so treat it as "check", not "fraud"), old-age pensioners under 60, male widow-pension holders, numeric legacy gender codes, DBT without bank seeding, payments after death, double payments, higher rate paid to under-80s, same head on two ration cards, SFSS card dated before launch, e-KYC count above members, JSY payment before delivery, PMAY-U completed without a date, a 1.0-only vertical (CLSS) under PMAY-U 2.0.

Lateness is not listed row by row in the answer key — compare received_date with due_date.

## Verification register (what conflicts or is not verified)
- **Sub-divisions**: the official PDF lists 58; tool extraction found 57, and block-to-sub-division mapping is low confidence for Gajapati, Keonjhar, Mayurbhanj, Sambalpur, Sundargarh. LGD codes are blank — fill them from LGD before any real use.
- **ULB count**: H&UD Activity Report 2025-26 says 115 (5 MC, 48 municipalities, 62 NACs); CAG (as of Mar 2023) says 5 / 47 / 63; Wikipedia says 143 after 2025 announcements. Only Puri MC and 4 new NACs (31 Dec 2025) are confirmed by multiple news reports. 2 of the 115 ULBs are not identified in this file. Puri MC effective date: 31 Dec 2025 (most reports) vs 1 Jan 2026 (Drishti IAS).
- **CESU circles**: Tata Power names Bhubaneswar I & II, Cuttack, Paradip, Dhenkanal; The Pioneer lists Bhubaneswar, Cuttack, Puri, Paradip, Dhenkanal. SOUTHCO circle names are as written in the Tata Power release ("Aksa", "Bhanjannagar", "Ganjam City").
- **Drink from Tap start**: 2017 (Down To Earth), Aug 2019 initiated by WATCO (H&UD), Oct 2020 launched by CM (Sujala brochure).
- **SFSS current coverage**: 4.20 lakh (Down To Earth) vs 6.48 lakh (OrissaPost).
- **Tourism published figures conflict** (e.g. 85,87,087 shown for 2022-23 in one official report and for 2023-24 in an Assembly reply).
- **Not verified**: SUJOG trade-licence module start date; PM-KUSUM component extensions (re-check MNRE); pension rates in the ledger (₹3,000 / ₹3,500 are **illustrative** — secondary sites quote them for 2026 but no primary source was checked); PHEO/WATCO split by ULB and the circle↔district bridge are **illustrative**; GP/ward codes, FPS codes and all IDs are synthetic.

## Licence and attribution
No data.gov.in dataset is used, so the GODL attribution is not required for these files. Geography names come from the Government of Odisha portal, Odisha Reference Annual 2017 (I&PR), the State Election Commission ULB list (2022) and news reports cited above. If you later swap in real data.gov.in files, add the GODL attribution (provider, source, licence, URL) to the About page and README.

## Scaling up
```
python gen_oiss_sim.py --out out                       # this package (pilot: Koraput)
python gen_oiss_sim.py --out big --pilot ALL           # registers for all 30 districts (tens of millions of rows)
python gen_oiss_sim.py --out out2 --pilot Koraput,Khordha --ledger-months 3
python validate.py out                                 # checks registers reconcile to the truth file
```
Same seed → same data. Python 3.9+, standard library only.

## Suggested model in Power BI
- Dimensions: DimDistrict, DimSubdivision, DimBlock, DimULB (with valid_from/valid_to), DimScheme, DimSchemeVersion (scheme × FY), DimDate (FY Apr–Mar), DimReportingEntity.
- Build **one geography key** first: map `district_as_reported` + `geo_name_as_reported` (+ `dept_geo_code`) to block_id / ulb_id using 05_geo_alias, and send anything unmatched to an "Unmapped" row. This is the core OISS problem.
- FactLocalAnnual (file 10) and FactDistrictReturn (file 11) → reconciliation page; registers (20–24) → beneficiary pages; ledger (21) → monthly payments.
- Never sum stock rows across years; take the latest status per unit/year (Revised beats Provisional); treat months_covered < 12 and blank targets with care.
