# RFM Project — Gap & Improvement Summary for Harsh

Your original project was already strong: real SQL (joins, CTEs, NTILE window function), a correct customer_unique_id catch, honest RFM logic for a 97% one-time-buyer base, and clear recommendations. Compared with your CRM and Fraud projects, what was missing was packaging, not analysis.

## What was missing
1. README had findings but no data section, no segment table with exact numbers, no project structure, no limitations.
2. SQL lived only inside the notebook — a recruiter skimming GitHub could not see your queries without opening it.
3. No Excel workbook, no written report, no Power BI/dashboard guide (CRM and Fraud both have these).
4. Raw data not in repo and notebook paths point to your Google Drive, so nobody can re-run it.
5. One logic weakness: the delivery query takes MIN(first order date) but the delivery status is not guaranteed to come from that first order row.

## What was added (locally, not pushed)
- `README.md` — rewritten: problem, data, method, exact findings + segment table, recommendations, structure, limitations. Your findings and charts kept.
- `sql/rfm_retention_analysis.sql` — all 10 notebook queries in one commented file, plus query 11: an improved first-order delivery query using ROW_NUMBER().
- `excel/RFM_Retention_Summary.xlsx` — KPI Summary, Buyer Type, RFM Segments, Delivery vs Retention, Monthly Trend, Top States, Notes. Only verified notebook numbers.
- `report/RFM_Retention_Report.pdf` + `.docx` — short report with your 3 charts embedded.
- `powerbi/PowerBI_Build_Guide.md` — 3 dashboard pages + DAX measures with check values.
- `data/README.md` — explains the missing raw data honestly.
- Original notebook and 3 charts unchanged.

## Still needs your input
1. Raw data: add the Olist source link (Kaggle) or the CSVs/sample, and change notebook paths from Drive to `data/`.
2. Re-run the improved delivery query (query 11) in Colab and confirm the 2.52% vs 3.04% numbers still hold.
3. Optional: build the Power BI dashboard from the guide and add a screenshot/link to the README.
