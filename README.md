# 🚗 Automotive Market & Quality Analytics on Microsoft Fabric

*[Türkçe](README.tr.md)*

An end-to-end analytics solution on **Microsoft Fabric** that puts the Turkish passenger car market next to US vehicle recall data.

## Business questions

1. How are brand market shares changing in Turkey?
2. Which brands have the most recall campaigns in the US, and which components are involved most often?

## Architecture

```mermaid
flowchart LR
    N[NHTSA zip] --> P[Data Pipeline] --> B[(lh_bronze)]
    T[TÜİK Excel] -- manual upload --> B
    B -- PySpark --> S[(lh_silver)]
    B -- Dataflow Gen2 --> S
    S --> G[(wh_gold)] --> M[Direct Lake] --> R[Power BI]
```

| Layer | Fabric item | What it does |
|---|---|---|
| Ingestion | Data Pipeline | Downloads the NHTSA zip, then unzips it |
| Bronze | Lakehouse + PySpark | Raw recalls as a Delta table (249,324 rows) |
| Silver | PySpark, Dataflow Gen2 | Typed and cleaned data (110,363 vehicle recall rows) |
| Gold | Warehouse (T-SQL) | Star schema: `dim_brand`, `dim_date`, `fact_registration`, `fact_recall` |
| Serving | Direct Lake semantic model | DAX: Registrations, Market Share, Share Change pp, Recall Campaigns |
| Reporting | Power BI | Turkish market page, US quality page |

## Report

![Turkish market](images/turkiye_pazari.png)
![US recalls](images/kalite_us.png)

## Findings

- October 2026 car registrations in Turkey: Renault 14.5%, TOGG 11.7%, Volkswagen 11.1%.
- Among the 13 brands present in both datasets, Ford has the most recall campaigns since 2010 (about 850), followed by Mercedes-Benz (about 515) and BMW (about 355).
- For those brands, the electrical system (about 515) and air bags (about 460) are the most frequent component categories.
- Yearly campaigns for those brands rose from about 100 in 2010 to about 300 in 2025.

Recall counts are **not normalized by sales volume**, so they do not rank brand quality.

## Data sources and limitations

| Source | Content |
|---|---|
| [NHTSA](https://www.nhtsa.gov/nhtsa-datasets-and-apis) | US recalls, post-2010 flat file |
| [TÜİK](https://veriportali.tuik.gov.tr) | Car registrations by brand in Turkey |

- TÜİK data is a **single month per year**, not annual totals: December 2023, December 2024, December 2025 and October 2026. Brands are compared by market share; seasonality can still affect the comparison.
- TÜİK lists some brands under "Other" (Diğer). A blank brand-year in the report means it was not published separately, not that it had no registrations.
- US recalls do not describe the exact models sold in Turkey.

## Lessons learned

- The NHTSA server did not support random reads, so unzipping during download failed. Solution: binary copy first, unzip in a second Copy activity.
- One recall campaign spans many rows. Counting rows badly inflates some brands, so campaigns are counted with `DISTINCTCOUNT`.
- Potentially affected units repeat on every row of a campaign and must not be summed.
- A second source (EPA fuel economy) refused the connection and was dropped.
- GitHub integration was disabled in the tenant, so item code was added to this repo manually.

## Next steps

Row-level security, deployment pipeline (Dev → Prod), scheduled refresh.

## Author

Taylan Tanyeri · Microsoft Certified: Fabric Analytics Engineer Associate (DP-600)
