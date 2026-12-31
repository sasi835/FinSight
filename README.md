# FinSight — Financial Sales Analytics & RAG Web App

Interactive pastel bento web application for exploring financial transactions, computing deterministic Q&A aggregations, and auditing row-level profit equations.

## Run Locally
No build step or backend required. Open `web/index.html` directly in any modern browser, or serve locally:

```powershell
python -m http.server 8765 --directory web
```
Then visit `http://localhost:8765`.

## Included Dataset (`web/financial_sample.csv`)
- **700 cleaned transactions** (Sep 2013 – Dec 2014), normalized from currency strings, Indian-style commas, zero dashes (`$-`), and accounting negatives (`$(4,533.75)`).
- **Sales:** `$118,726,350.29` • **Profit:** `$16,893,702.29` (`58` negative-profit rows) • **COGS:** `$101,832,648.00` • **Discounts:** `$9,205,248.27` • **Units Sold:** `1,125,806`
- **0 equation mismatches** across all 700 rows (`Gross Sales - Discounts = Sales`, `Sales - COGS = Profit`).

## Features
- **Loading Page**: Animated pastel bar trio, brand mark, staged startup progress, Skip/Replay controls.
- **Landing Page**: Hero split with tilted live dashboard preview, feature cards, 5-way breakdown strip, and direct launch CTAs.
- **Overview**: 3 textured pastel KPI chart cards (Sales, Profit, Units Sold), switchable **Pastel Matrix** (`Segment × Country`, `Product × Country`, `Segment × Discount Band`, `Product × Segment`), **Monthly Timeline & Breakdown Explorer**, and right rail (`Product Insights`, `Quick Prompts`, `Selected Slice`).
- **Ask Financial Data**: Natural-language deterministic Q&A over all 700 rows with live parse pills, sample chips, calculation trace, row-ID citations, SVG chart, follow-up chips, history replay, Copy/Citations, Print, and CSV export.
- **Transaction Explorer**: Multi-filter search, **Losses only** toggle, paginated sortable table, and **Row Audit Inspector** with equation breakdown and mini `Segment × Country` sales matrix.
- **Dataset Manager**: Drag-and-drop CSV import (handles raw messy currency formatting), export clean CSV, template CSV, reset, coverage chart, schema health check, and searchable preview.

## Files
- `web/index.html` — Loading page, landing page, and 4-view app shell
- `web/styles.css` — Pastel bento theme, animations, responsive layout, and print styles
- `web/app.js` — Interactive charts, matrix slicing, deterministic Q&A engine, and CSV importer/exporter
- `web/data.js` — Pre-bundled 700-row cleaned dataset + sample prompts for offline zero-CORS loading
- `web/financial_sample.csv` — Cleaned normalized CSV copy

**Keyboard shortcuts:** `Ctrl+K` / `Cmd+K` or `/` focuses global search; `Esc` closes tooltips.
