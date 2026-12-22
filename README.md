# PRISM KPI Performance Report

A KPI report for PRISM, a simulated e-commerce company, built on the IO-Sphere data bootcamp in February 2026. This was a team project.

Earlier reports for PRISM had shown conflicting figures, so the team agreed one definition for each KPI, documented the SQL behind it, and presented the results in a Power BI dashboard.

**Tools:** SQL (BigQuery), Power BI, PowerPoint

## Results

| | 2022 | 2023 | 2024 (Jan to Mar) |
|---|---|---|---|
| Average order value | £24.88 | £25.21 | £27.42 |
| Customer acquisition cost | £11.66 | £13.19 | £7.13 |
| Customer lifetime value | £22.72 | £22.85 | £25.55 |
| Lifetime value to acquisition cost | 1.95 | 1.73 | 3.58 |

Acquisition cost was 46% lower in 2024 than in 2023, while average order value rose. The 2024 data only covers January to March, so it isn't a like-for-like comparison with a full year.

## How the main KPIs are defined

- **Customer acquisition cost:** total spend across five ad platforms, divided by the number of customers who bought through paid clicks.
- **Average order value:** revenue divided by the number of orders.
- **Lifetime value:** average order value × orders per customer in the year × average customer lifespan in years.

## Files

- [`kpi_queries.sql`](kpi_queries.sql): three of the main queries
- `SQL Documentation.docx`: queries for the KPIs, with the tables each one uses
- `KPI Dashboard.pbix`: Power BI dashboard (needs Power BI Desktop)
- `KPI Presentation.pptx`: summary for the client

The follow-up project is the [PRISM marketing investigation](https://github.com/Mahir-100/PRISM_Marketing_Investigation).
