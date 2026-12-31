# FinSight — Table-Aware Financial RAG MATLAB Prototype

## Run
### Option A: Web App (recommended)
Open `../web/index.html` directly in a browser, or run `python -m http.server 8765 --directory ../web` and visit `http://localhost:8765`. Includes an animated loading page, landing page, pastel bento Overview dashboard, Ask Financial Data, Evidence Explorer, and drag-and-drop CSV Dataset Manager.

### Option B: MATLAB Prototype
1. Extract the ZIP.
2. Open MATLAB.
3. Set MATLAB Current Folder to the extracted project directory.
4. Run `TableAwareRAGDashboard`.

## Vercel
Vercel serves `index.html` as a static project landing page with links to the MATLAB source, demo dataset, sample questions, and this README. The interactive dashboard itself requires MATLAB and does not run on Vercel.

## Included files
- `TableAwareRAGDashboard.m` — multi-tab MATLAB dashboard and query prototype.
- `financial_evidence_dataset.csv` — bundled multi-company, multi-year evidence table (160 rows).
- `sample_questions.csv` — example test prompts.

## Interactive UI modules
- **Overview**: interactive KPI action cards (click to jump/compare), customizable chart explorer (metric, company, year range, `Line Trend` / `Grouped Bar` / `YoY % Growth` / `Indexed = 100`, data labels & hover data tips, one-click **Ask this view**), and clickable pipeline stage inspector with live session stats.
- **Ask Financial Data**: Enter-to-submit question bar, **Live Parse** preview pills (Company, Metric, Years, Intent as you type), Quick Try chips + dropdown loaded from `sample_questions.csv`, multi-company comparison support, verification status badge (`VERIFIED` / `MULTI-COMPANY` / `ABSTAINED` / `FAIL`), **Calculation & Citations** + **Evidence Chart** sub-tabs, sortable **Retrieved Evidence** table with lexical match scores, **Query History** replay list, copy answer, and CSV export.
- **Evidence Explorer**: live multi-filter search (Company, Metric, Year, Statement, free-text), dynamic summary statistics (Min / Avg / Max / Sum when filtered to one metric), sortable table, persistent **Source Evidence Inspector** side panel with `row x year` coordinate grid preview and contextual trend sparkline, CSV export, and shortcuts to Ask / Overview.
- **Dataset Manager**: CSV/XLSX import, export active CSV, save blank template CSV, reset to bundled demo data, coverage bar chart (`Records by Company` / `Statement` / `Fiscal Year`), schema & data health validation table, and live-searchable sortable preview.

## Try these questions
- What was the revenue for Apex Technologies in 2025?
- What was the revenue growth for Apex Technologies from 2023 to 2025?
- Compare net income for Northstar Retail in 2022 and 2025.
- What was the difference in total assets for Crescent Energy from 2023 to 2025?
- What was operating cash flow for Vertex Healthcare in 2024?
- How much did research and development increase for Apex Technologies from 2022 to 2025?

## Dataset schema
`Company, FiscalYear, Section, TableTitle, Metric, RowLabel, ColumnHeader, Value, Unit, Currency, Page, Cell`

An optional `DataOrigin` column is supported. `Value`, `FiscalYear`, and `Page` must be numeric.

## Dataset provenance and research note
The bundled 160-row multi-company dataset is **synthetic demonstration data** generated for testing the interface, filtering, retrieval and deterministic calculations. It is not actual company financial disclosure and must not be presented as empirical financial results.

For research evaluation, use the official FinQA benchmark and preserve the original report context, tables, questions, answers and annotated reasoning programs. FinQA is an expert-annotated financial QA dataset with 8,281 question-answer pairs over financial reports and annotated reasoning programs. Official resources:
- https://finqasite.github.io/
- https://github.com/czyssrs/FinQA

## Model integration boundary
This MATLAB proof-of-concept provides structured table evidence retrieval, a transparent lexical ranker, deterministic arithmetic and source metadata verification. It does not yet execute LayoutLMv3, ColBERT, a hosted LLM, BM25, dense retrieval, RAGAs, or PDF visual table extraction. These should be integrated as separate model/service components for the full research system.
