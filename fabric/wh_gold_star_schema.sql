-- Gold: star schema in wh_gold, built from lh_silver

-- 1) Brand dimension: one row per brand across both sources
DROP TABLE IF EXISTS dbo.dim_brand;
CREATE TABLE dbo.dim_brand AS
WITH brands AS (
    SELECT UPPER(TRIM(make)) AS brand, 1 AS in_tr, 0 AS in_us
    FROM lh_silver.dbo.tuik_car_registrations
    UNION ALL
    SELECT make, 0, 1
    FROM lh_silver.dbo.nhtsa_recalls
)
SELECT
    ROW_NUMBER() OVER (ORDER BY brand) AS brand_key,
    brand,
    MAX(in_tr) AS in_turkey_market,
    MAX(in_us) AS in_us_recalls
FROM brands
WHERE brand IS NOT NULL
GROUP BY brand;

-- 2) Date dimension: 2005-01-01 .. 2027-12-31
DROP TABLE IF EXISTS dbo.dim_date;
CREATE TABLE dbo.dim_date AS
WITH d AS (
    SELECT 0 AS n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
    UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9
),
days AS (
    SELECT DATEADD(day, a.n + 10 * b.n + 100 * c.n + 1000 * e.n, CAST('2005-01-01' AS date)) AS [date]
    FROM d AS a CROSS JOIN d AS b CROSS JOIN d AS c CROSS JOIN d AS e
)
SELECT
    [date],
    YEAR([date]) AS [year],
    MONTH([date]) AS month_number,
    CAST(DATENAME(month, [date]) AS varchar(20)) AS month_name
FROM days
WHERE [date] <= '2027-12-31';

-- 3) Registrations fact. Grain: brand x month
DROP TABLE IF EXISTS dbo.fact_registration;
CREATE TABLE dbo.fact_registration AS
SELECT
    b.brand_key,
    DATEFROMPARTS(t.[year], CASE WHEN t.[year] = 2026 THEN 10 ELSE 12 END, 1) AS [date],
    t.registrations
FROM lh_silver.dbo.tuik_car_registrations AS t
JOIN dbo.dim_brand AS b ON b.brand = UPPER(TRIM(t.make));

-- 4) Recall fact. Grain: campaign x model x model year x component
--    Count campaigns with DISTINCT campaign_id, never COUNT(*)
DROP TABLE IF EXISTS dbo.fact_recall;
CREATE TABLE dbo.fact_recall AS
SELECT
    b.brand_key,
    r.report_date AS [date],
    r.campaign_id,
    r.model,
    r.model_year,
    r.component_category
FROM lh_silver.dbo.nhtsa_recalls AS r
JOIN dbo.dim_brand AS b ON b.brand = r.make;

-- 5) Check: brands present in both markets
SELECT brand
FROM dbo.dim_brand
WHERE in_turkey_market = 1 AND in_us_recalls = 1
ORDER BY brand;
