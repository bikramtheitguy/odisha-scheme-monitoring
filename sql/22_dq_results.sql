-- Step 22: one results view for all rules (C03)
USE OISS_Practice;
GO
-- 22a. DQ01 as flags: rows set aside by the latest-version rule (Step 7)
CREATE OR ALTER VIEW meta.v_dq01_set_aside AS
WITH ranked AS (
    SELECT record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported, release_status,
           ROW_NUMBER() OVER (
               PARTITION BY scheme_code, district_as_reported, geo_level_as_reported,
                            geo_name_as_reported, reporting_entity, financial_year
               ORDER BY CASE WHEN release_status = N'Revised' THEN 1 ELSE 2 END,
                        received_date DESC, record_id DESC) AS version_rank,
           MAX(CASE WHEN release_status = N'Revised' THEN 1 ELSE 0 END) OVER (
               PARTITION BY scheme_code, district_as_reported, geo_level_as_reported,
                            geo_name_as_reported, reporting_entity, financial_year) AS group_has_revised
    FROM stg.fact_local_annual
)
SELECT N'DQ01' AS rule_id, record_id, scheme_code, financial_year, geo_level_as_reported,
       district_as_reported, geo_name_as_reported,
       CASE WHEN group_has_revised = 1 AND release_status = N'Provisional'
            THEN N'Provisional replaced by Revised'
            ELSE N'Duplicate of a kept row' END AS detail
FROM ranked
WHERE version_rank > 1;
GO
-- 22b. All flags in one shape
CREATE OR ALTER VIEW meta.v_dq_results AS
WITH flags AS (
    SELECT rule_id, record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported, detail
    FROM meta.v_dq01_set_aside
    UNION ALL
    SELECT rule_id, record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported,
           N'Outlier: ' + method + N', modified z ' + CAST(modified_z AS NVARCHAR(30))
    FROM meta.v_dq02_outlier
    UNION ALL
    SELECT rc.rule_id, rc.record_id, rc.scheme_code, rc.financial_year, rc.geo_level_as_reported,
           g.district_as_reported, rc.geo_name_as_reported, rc.detail
    FROM meta.v_dq_row_checks AS rc
    LEFT JOIN stg.geo_resolved AS g ON g.record_id = rc.record_id
    UNION ALL
    SELECT rule_id, record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported, detail
    FROM meta.v_dq05_missing
    UNION ALL
    SELECT rule_id, record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported, detail
    FROM meta.v_dq_time_checks
    UNION ALL
    SELECT rule_id, record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported, detail
    FROM meta.v_dq08_geography
    UNION ALL
    SELECT rule_id, record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported, detail
    FROM meta.v_dq_validity_checks
    UNION ALL
    SELECT rule_id, record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported, detail
    FROM meta.v_dq11_urban_in_block
    UNION ALL
    SELECT rule_id, record_id, scheme_code, financial_year, geo_level_as_reported,
           district_as_reported, geo_name_as_reported, detail
    FROM meta.v_dq12_district_return
),
district_names AS (
    SELECT district_id, district_name AS name FROM stg.district
    UNION
    SELECT canonical_id, alias FROM stg.geo_alias WHERE entity_type = N'District'
)
SELECT f.rule_id, r.rule_name, r.dimension, r.severity,
       f.record_id, f.scheme_code, s.department, f.financial_year,
       f.geo_level_as_reported, f.district_as_reported,
       (SELECT MAX(dn.district_id) FROM district_names AS dn
        WHERE dn.name = f.district_as_reported) AS district_id,
       f.geo_name_as_reported, f.detail
FROM flags AS f
JOIN meta.dq_rule AS r ON r.rule_id = f.rule_id
LEFT JOIN stg.scheme AS s ON s.scheme_code = f.scheme_code;
GO
-- Check 1: flags per rule (expected values in the message)
SELECT rule_id, severity, COUNT(*) AS flags
FROM meta.v_dq_results GROUP BY rule_id, severity ORDER BY rule_id;

-- Check 2: expect Error 1327, Warning 3211
SELECT severity, COUNT(*) AS flags FROM meta.v_dq_results GROUP BY severity;

-- Check 3: expect Accuracy 883, Completeness 810, Consistency 1695,
--          Timeliness 83, Uniqueness 191, Validity 876
SELECT dimension, COUNT(*) AS flags FROM meta.v_dq_results GROUP BY dimension ORDER BY dimension;

-- Check 4: expect 0 rows without a department
SELECT COUNT(*) AS no_department FROM meta.v_dq_results WHERE department IS NULL;