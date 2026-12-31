/* FinSight Web App — Interactive Analytics & Deterministic RAG over User Financial Sample CSV */
(() => {
  "use strict";

  const BASE_DATA = Array.isArray(window.FINSIGHT_SALES_DATA) ? window.FINSIGHT_SALES_DATA : [];
  const BASE_SAMPLES = Array.isArray(window.FINSIGHT_SAMPLE_QUESTIONS) ? window.FINSIGHT_SAMPLE_QUESTIONS : [];

  const ROW_THEMES = ["lav", "sky", "pink", "mint", "peach", "butter"];
  const SERIES_COLORS = ["#171a24", "#5564b3", "#2e84b5", "#a8569c", "#188a67", "#b87a24"];
  const PAGE_SIZE = 60;

  const METRIC_LABELS = {
    Sales: "Sales",
    Profit: "Profit",
    COGS: "COGS",
    UnitsSold: "Units Sold",
    Discounts: "Discounts",
    GrossSales: "Gross Sales"
  };

  const state = {
    data: cloneRows(BASE_DATA),
    samples: BASE_SAMPLES.slice(),
    fileName: "financial_sample.csv",
    isUserUpload: false,
    view: "overview",
    matrixLayout: "Segment|Country",
    matrixMetric: "Sales",
    selectedSlice: null,
    selectedRow: null,
    askResults: [],
    askSort: { col: "Sales", dir: "desc" },
    evFiltered: [],
    evSort: { col: "RowId", dir: "asc" },
    evPage: 1,
    history: [],
    loadingTimer: null
  };

  const $ = (id) => document.getElementById(id);
  const esc = (s) => String(s ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");

  function cloneRows(rows) { return rows.map((r) => ({ ...r })); }
  function uniq(arr) { return Array.from(new Set(arr)); }
  function sumField(rows, field) { return rows.reduce((s, r) => s + (Number(r[field]) || 0), 0); }

  function isCurrency(metric) {
    return metric !== "UnitsSold";
  }

  function fmtMoney(x, compact = false) {
    if (!Number.isFinite(x)) return "N/A";
    const neg = x < 0;
    const ax = Math.abs(x);
    let body;
    if (compact) {
      if (ax >= 1e6) body = `${(ax / 1e6).toFixed(2)}M`;
      else if (ax >= 1e3) body = `${(ax / 1e3).toFixed(1)}K`;
      else body = ax.toFixed(0);
    } else {
      body = ax.toLocaleString("en-US", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
    }
    return `${neg ? "-" : ""}$${body}`;
  }

  function fmtNum(x, compact = false) {
    if (!Number.isFinite(x)) return "N/A";
    if (compact) {
      const ax = Math.abs(x);
      if (ax >= 1e6) return `${(x / 1e6).toFixed(2)}M`;
      if (ax >= 1e3) return `${(x / 1e3).toFixed(1)}K`;
    }
    return x.toLocaleString("en-US", { maximumFractionDigits: 1 });
  }

  function fmtMetric(val, metric, compact = false) {
    return isCurrency(metric) ? fmtMoney(val, compact) : fmtNum(val, compact);
  }

  function showToast(msg) {
    const el = $("toast");
    el.textContent = msg;
    el.classList.add("show");
    clearTimeout(showToast._t);
    showToast._t = setTimeout(() => el.classList.remove("show"), 2500);
  }

  // ---------------- Tooltip ----------------
  const tooltip = $("chart-tooltip");
  function bindTooltips(container) {
    container.querySelectorAll("[data-tip]").forEach((el) => {
      el.addEventListener("mouseenter", (e) => {
        tooltip.innerHTML = el.getAttribute("data-tip");
        tooltip.classList.add("show");
        moveTooltip(e);
      });
      el.addEventListener("mousemove", moveTooltip);
      el.addEventListener("mouseleave", () => tooltip.classList.remove("show"));
    });
  }
  function moveTooltip(e) {
    const pad = 14;
    let x = e.clientX + pad;
    let y = e.clientY - 12;
    const rect = tooltip.getBoundingClientRect();
    if (x + rect.width > window.innerWidth - 10) x = e.clientX - rect.width - pad;
    if (y + rect.height > window.innerHeight - 10) y = window.innerHeight - rect.height - 10;
    if (y < 8) y = 8;
    tooltip.style.left = `${x}px`;
    tooltip.style.top = `${y}px`;
  }

  // ---------------- Screen / View Switching ----------------
  function showScreen(id) {
    document.querySelectorAll(".screen").forEach((s) => s.classList.remove("active"));
    $(id).classList.add("active");
    window.scrollTo({ top: 0, behavior: "instant" });
  }

  function switchView(viewName) {
    state.view = viewName;
    document.querySelectorAll(".nav-icon-btn[data-view]").forEach((b) => {
      b.classList.toggle("active", b.dataset.view === viewName);
    });
    document.querySelectorAll(".view").forEach((v) => v.classList.remove("active"));
    $(`view-${viewName}`).classList.add("active");
    updateGreeting();
    if (viewName === "overview") renderOverview();
    if (viewName === "evidence") renderEvidenceTable();
    if (viewName === "dataset") renderDatasetManager();
  }

  function updateGreeting() {
    const hr = new Date().getHours();
    const greet = hr < 12 ? "Good morning" : hr < 18 ? "Good afternoon" : "Good evening";
    const cos = uniq(state.data.map((r) => r.Country)).length;
    const prods = uniq(state.data.map((r) => r.Product)).length;
    const titles = {
      overview: `${greet}, FinSight`,
      ask: "Ask financial data",
      evidence: "Transaction explorer",
      dataset: "Dataset manager"
    };
    const subs = {
      overview: `${state.data.length} cleaned transactions across ${cos} countries & ${prods} products`,
      ask: "Deterministic aggregations, margin math, loss audits & CSV row citations",
      evidence: "Filter, sort, and verify Gross Sales − Discounts = Sales & Sales − COGS = Profit",
      dataset: `Active file: ${state.fileName} (${state.data.length} rows)`
    };
    $("page-greeting").textContent = titles[state.view];
    $("page-sub").textContent = subs[state.view];
    $("origin-pill").textContent = `${state.data.length} Rows`;
  }

  // ---------------- Loading Sequence ----------------
  function runLoadingSequence(onDone) {
    showScreen("loading-screen");
    const steps = [
      { pct: 20, status: "Loading financial sample CSV…", detail: `${state.data.length} transactions` },
      { pct: 48, status: "Normalizing currency & negative values…", detail: `${state.data.filter((r) => r.Profit < 0).length} loss rows audited` },
      { pct: 76, status: "Building pastel matrices & SVG textures…", detail: "Segments × Countries × Products" },
      { pct: 100, status: "Ready", detail: "Launching FinSight" }
    ];
    let i = 0;
    clearTimeout(state.loadingTimer);
    const step = () => {
      const s = steps[i];
      $("loading-fill").style.width = `${s.pct}%`;
      $("loading-pct").textContent = `${s.pct}%`;
      $("loading-status").textContent = s.status;
      $("loading-detail").textContent = s.detail;
      i += 1;
      if (i < steps.length) state.loadingTimer = setTimeout(step, 300);
      else state.loadingTimer = setTimeout(onDone, 260);
    };
    step();
  }

  // ---------------- Textured Signature SVG Bars ----------------
  function renderCardBarsSVG(items, styleType, metric) {
    const w = 264, h = 104, padB = 18, padT = 8;
    const vals = items.map((x) => Math.max(0, x.value));
    const maxV = Math.max(...vals, 1);
    const n = items.length;
    const gap = n > 6 ? 5 : 9;
    const bw = Math.max(6, (w - gap * (n - 1)) / n);
    let body = "";

    items.forEach((it, i) => {
      const x = i * (bw + gap);
      const barH = Math.max(10, (Math.max(0, it.value) / maxV) * (h - padB - padT));
      const y = h - padB - barH;
      const tip = esc(`<strong>${it.label}</strong><br>${fmtMetric(it.value, metric)}`);

      if (styleType === "stacked") {
        const b1 = Math.max(7, barH * 0.42);
        const b2 = Math.max(6, barH * 0.30);
        const b3 = Math.max(5, barH - b1 - b2 - 5);
        body += `<g data-tip="${tip}" style="cursor:pointer">
          <rect x="${x}" y="${h - padB - b1}" width="${bw}" height="${b1}" rx="6" fill="url(#barGradDark)" />
          <rect x="${x}" y="${h - padB - b1 - b2 - 2.5}" width="${bw}" height="${b2}" rx="5" fill="url(#patHatchLav)" />
          <rect x="${x}" y="${y}" width="${bw}" height="${b3}" rx="5" fill="url(#patDotsLav)" />
        </g>`;
      } else if (styleType === "solid") {
        body += `<g data-tip="${tip}" style="cursor:pointer">
          <rect x="${x}" y="${y}" width="${bw}" height="${barH}" rx="7" fill="url(#barGradDark)" />
        </g>`;
      } else {
        const base = Math.max(8, Math.min(22, barH * 0.28));
        const topH = Math.max(8, barH - base - 3);
        body += `<g data-tip="${tip}" style="cursor:pointer">
          <rect x="${x}" y="${h - padB - base}" width="${bw}" height="${base}" rx="6" fill="url(#barGradDark)" />
          <rect x="${x}" y="${y}" width="${bw}" height="${topH}" rx="6" fill="url(#patHatchPink)" />
        </g>`;
      }
      body += `<text x="${x + bw / 2}" y="${h - 4}" text-anchor="middle" font-size="8.5" fill="#59627a" font-family="JetBrains Mono, monospace">${esc(it.shortLabel)}</text>`;
    });

    return `<svg viewBox="0 0 ${w} ${h}" preserveAspectRatio="none">${body}</svg>`;
  }

  function groupTotals(rows, dim, metric) {
    return uniq(rows.map((r) => r[dim]))
      .map((k) => ({ label: String(k), value: sumField(rows.filter((r) => r[dim] === k), metric) }))
      .sort((a, b) => b.value - a.value);
  }

  function shortName(s) {
    const map = {
      "United States of America": "USA",
      "Channel Partners": "Chan",
      "Small Business": "SB",
      "Government": "Gov",
      "Enterprise": "Ent",
      "Midmarket": "Mid",
      "Carretera": "Car",
      "Amarilla": "Ama",
      "Montana": "Mon",
      "Paseo": "Pas",
      "Medium": "Med"
    };
    return map[s] || String(s).slice(0, 4);
  }

  // ---------------- Landing Preview ----------------
  function renderLandingPreview() {
    const segs = uniq(state.data.map((r) => r.Segment));
    const cos = uniq(state.data.map((r) => r.Country));
    const prods = uniq(state.data.map((r) => r.Product));
    $("hm-rows").textContent = state.data.length;
    $("hm-cos").textContent = cos.length;
    $("hm-segs").textContent = segs.length;
    $("hm-prods").textContent = prods.length;
    $("preview-sub").textContent = `${state.data.length} records • ${uniq(state.data.map((r) => r.Year)).sort().join("–")}`;

    const totalSales = sumField(state.data, "Sales");
    const totalProfit = sumField(state.data, "Profit");
    const totalUnits = sumField(state.data, "UnitsSold");

    const byProd = groupTotals(state.data, "Product", "Sales").slice(0, 5).map((x) => ({ ...x, shortLabel: shortName(x.label) }));
    const bySeg = groupTotals(state.data, "Segment", "Profit").slice(0, 5).map((x) => ({ ...x, shortLabel: shortName(x.label) }));
    const byCo = groupTotals(state.data, "Country", "UnitsSold").slice(0, 5).map((x) => ({ ...x, shortLabel: shortName(x.label) }));

    $("landing-preview-cards").innerHTML = `
      <div class="mini-kpi lav"><small>Sales</small><strong>${fmtMoney(totalSales, true)}</strong>${renderCardBarsSVG(byProd, "stacked", "Sales")}</div>
      <div class="mini-kpi sky"><small>Profit</small><strong>${fmtMoney(totalProfit, true)}</strong>${renderCardBarsSVG(bySeg, "solid", "Profit")}</div>
      <div class="mini-kpi pink"><small>Units</small><strong>${fmtNum(totalUnits, true)}</strong>${renderCardBarsSVG(byCo, "hatched", "UnitsSold")}</div>
    `;

    $("landing-preview-matrix").innerHTML = segs.slice(0, 3).map((seg, ri) => {
      const bg = `var(--${ROW_THEMES[ri % ROW_THEMES.length]}-cell)`;
      const cells = cos.slice(0, 5).map((co) => {
        const v = sumField(state.data.filter((r) => r.Segment === seg && r.Country === co), "Sales");
        return `<div class="pm-cell" style="background:${bg}">${fmtMoney(v, true)}</div>`;
      }).join("");
      return `<div class="pm-row"><span class="pm-label">${esc(shortName(seg))}</span>${cells}</div>`;
    }).join("");
  }

  // ---------------- Overview ----------------
  function renderOverview() {
    const cos = uniq(state.data.map((r) => r.Country)).sort();
    const segs = uniq(state.data.map((r) => r.Segment)).sort();
    syncSelect($("ov-country-filter"), ["All countries", ...cos], $("ov-country-filter").value || "All countries");
    syncSelect($("ov-segment-filter"), ["All segments", ...segs], $("ov-segment-filter").value || "All segments");

    const totalSales = sumField(state.data, "Sales");
    const totalGross = sumField(state.data, "GrossSales");
    const totalProfit = sumField(state.data, "Profit");
    const totalUnits = sumField(state.data, "UnitsSold");
    const totalDisc = sumField(state.data, "Discounts");
    const margin = totalSales ? (totalProfit / totalSales) * 100 : 0;
    const discRate = totalGross ? (totalDisc / totalGross) * 100 : 0;
    const lossCount = state.data.filter((r) => r.Profit < 0).length;

    const byProd = groupTotals(state.data, "Product", "Sales").map((x) => ({ ...x, shortLabel: shortName(x.label) }));
    const bySeg = groupTotals(state.data, "Segment", "Profit").map((x) => ({ ...x, shortLabel: shortName(x.label) }));
    const byCo = groupTotals(state.data, "Country", "UnitsSold").map((x) => ({ ...x, shortLabel: shortName(x.label) }));

    $("overview-kpi-bento").innerHTML = `
      <article class="kpi-card lav" data-metric="Sales" data-mode="Product">
        <div class="kpi-top">
          <span class="kpi-title">Total sales</span>
          <span class="kpi-icon"><svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2"><path d="M4 19h16M7 15v-4M12 15V7M17 15v-2"/></svg></span>
        </div>
        <div class="kpi-stat-row">
          <span class="kpi-big mono">${fmtMoney(totalSales, true)}</span>
          <div class="delta-wrap">
            <span class="delta-pill up">↗ ${margin.toFixed(1)}%</span>
            <span class="delta-sub">profit margin</span>
          </div>
        </div>
        <div class="kpi-chart">${renderCardBarsSVG(byProd, "stacked", "Sales")}</div>
      </article>

      <article class="kpi-card sky" data-metric="Profit" data-mode="Segment">
        <div class="kpi-top">
          <span class="kpi-title">Total profit</span>
          <span class="kpi-icon"><svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 17l6-6 4 4 7-8"/><path d="M14 7h6v6"/></svg></span>
        </div>
        <div class="kpi-stat-row">
          <span class="kpi-big mono">${fmtMoney(totalProfit, true)}</span>
          <div class="delta-wrap">
            <span class="delta-pill down">${lossCount} loss</span>
            <span class="delta-sub">negative rows</span>
          </div>
        </div>
        <div class="kpi-chart">${renderCardBarsSVG(bySeg, "solid", "Profit")}</div>
      </article>

      <article class="kpi-card pink" data-metric="UnitsSold" data-mode="Country">
        <div class="kpi-top">
          <span class="kpi-title">Units sold</span>
          <span class="kpi-icon"><svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="9"/><path d="M8 12h8M12 8v8"/></svg></span>
        </div>
        <div class="kpi-stat-row">
          <span class="kpi-big mono">${fmtNum(totalUnits, true)}</span>
          <div class="delta-wrap">
            <span class="delta-pill down">↘ ${discRate.toFixed(1)}%</span>
            <span class="delta-sub">avg discount</span>
          </div>
        </div>
        <div class="kpi-chart">${renderCardBarsSVG(byCo, "hatched", "UnitsSold")}</div>
      </article>
    `;

    $("overview-kpi-bento").querySelectorAll(".kpi-card").forEach((card) => {
      card.addEventListener("click", () => {
        $("ov-metric-select").value = card.dataset.metric;
        $("ov-mode-select").value = card.dataset.mode;
        $("matrix-metric-select").value = card.dataset.metric;
        state.matrixMetric = card.dataset.metric;
        renderMatrix();
        renderOverviewTrend();
      });
    });
    bindTooltips($("overview-kpi-bento"));

    renderMatrix();
    renderOverviewTrend();
    renderRightRail();
  }

  function renderMatrix() {
    const [rowDim, colDim] = ($("matrix-layout-select").value || state.matrixLayout).split("|");
    state.matrixLayout = `${rowDim}|${colDim}`;
    const metric = $("matrix-metric-select").value || state.matrixMetric;
    state.matrixMetric = metric;
    $("matrix-title").textContent = `${rowDim} × ${colDim} matrix (${METRIC_LABELS[metric]})`;

    const rowKeys = uniq(state.data.map((r) => r[rowDim])).sort();
    const colOrder = colDim === "DiscountBand"
      ? ["None", "Low", "Medium", "High"].filter((b) => state.data.some((r) => r.DiscountBand === b))
      : uniq(state.data.map((r) => r[colDim])).sort();

    const head = `<tr><th>${rowDim}</th>${colOrder.map((c) => `<th>${esc(c === "United States of America" ? "USA" : c)}</th>`).join("")}</tr>`;
    const body = rowKeys.map((rk, ri) => {
      const cls = `m-${ROW_THEMES[ri % ROW_THEMES.length]}`;
      const cells = colOrder.map((ck) => {
        const sub = state.data.filter((r) => r[rowDim] === rk && r[colDim] === ck);
        if (!sub.length) return `<td><div class="matrix-cell" style="opacity:.35;cursor:default">—</div></td>`;
        const val = sumField(sub, metric);
        const sVal = sumField(sub, "Sales");
        const pVal = sumField(sub, "Profit");
        const mPct = sVal ? (pVal / sVal) * 100 : 0;
        const losses = sub.filter((r) => r.Profit < 0).length;
        const isSel = state.selectedSlice &&
          state.selectedSlice.rowDim === rowDim &&
          state.selectedSlice.colDim === colDim &&
          state.selectedSlice.rowVal === rk &&
          state.selectedSlice.colVal === ck;
        const tip = esc(`<strong>${rk} • ${ck}</strong><br>${METRIC_LABELS[metric]}: ${fmtMetric(val, metric)}<br>Rows: ${sub.length} • Margin: ${mPct.toFixed(1)}%${losses ? ` • ${losses} loss` : ""}`);
        return `<td><button type="button" class="matrix-cell ${cls} ${val < 0 ? "neg-val" : ""} ${isSel ? "selected" : ""}"
          data-tip="${tip}" data-rdim="${esc(rowDim)}" data-cdim="${esc(colDim)}" data-rval="${esc(rk)}" data-cval="${esc(ck)}">${fmtMetric(val, metric, true)}</button></td>`;
      }).join("");
      return `<tr><td class="matrix-row-label">${esc(rk)}</td>${cells}</tr>`;
    }).join("");

    $("overview-matrix").innerHTML = `<table class="matrix-table"><thead>${head}</thead><tbody>${body}</tbody></table>`;
    $("overview-matrix").querySelectorAll(".matrix-cell[data-rval]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const slice = {
          rowDim: btn.dataset.rdim,
          colDim: btn.dataset.cdim,
          rowVal: btn.dataset.rval,
          colVal: btn.dataset.cval
        };
        selectSlice(slice);
        renderMatrix();
      });
    });
    bindTooltips($("overview-matrix"));
  }

  function selectSlice(slice) {
    state.selectedSlice = slice;
    const sub = state.data.filter((r) => r[slice.rowDim] === slice.rowVal && r[slice.colDim] === slice.colVal);
    const sales = sumField(sub, "Sales");
    const profit = sumField(sub, "Profit");
    const cogs = sumField(sub, "COGS");
    const margin = sales ? (profit / sales) * 100 : 0;
    const losses = sub.filter((r) => r.Profit < 0).length;

    $("rail-cell-content").innerHTML = `
      <div><strong>${esc(slice.rowVal)}</strong> × <strong>${esc(slice.colVal)}</strong></div>
      <div class="rail-cell-val">${fmtMoney(sales, true)} <span style="font-size:11px;color:var(--muted)">Sales</span></div>
      <div class="mono" style="font-size:11px">
        Profit: ${fmtMoney(profit, true)} (${margin.toFixed(1)}%)<br>
        COGS: ${fmtMoney(cogs, true)}<br>
        Rows: ${sub.length}${losses ? ` • <span style="color:var(--rose-fg)">${losses} loss</span>` : ""}
      </div>
      <div class="rail-cell-actions">
        <button type="button" class="pill-btn pill-btn-dark pill-btn-sm" id="rail-ask-slice">Ask →</button>
        <button type="button" class="pill-btn pill-btn-ghost pill-btn-sm" id="rail-ev-slice">Filter rows</button>
      </div>`;
    $("rail-ask-slice").addEventListener("click", () => {
      launchAsk(`What was profit for ${slice.rowVal} in ${slice.colVal}?`);
    });
    $("rail-ev-slice").addEventListener("click", () => {
      resetEvFilters();
      const map = { Segment: "ev-segment-filter", Country: "ev-country-filter", Product: "ev-product-filter", DiscountBand: "ev-band-filter" };
      if (map[slice.rowDim]) $(map[slice.rowDim]).value = slice.rowVal;
      if (map[slice.colDim]) $(map[slice.colDim]).value = slice.colVal;
      switchView("evidence");
    });
  }

  function renderOverviewTrend() {
    const metric = $("ov-metric-select").value || "Sales";
    const mode = $("ov-mode-select").value || "timeline";
    const coF = $("ov-country-filter").value || "All countries";
    const segF = $("ov-segment-filter").value || "All segments";
    const showLbl = $("ov-labels-toggle").checked;

    let rows = state.data;
    if (coF !== "All countries") rows = rows.filter((r) => r.Country === coF);
    if (segF !== "All segments") rows = rows.filter((r) => r.Segment === segF);

    const stage = $("overview-chart-stage");
    if (!rows.length) {
      stage.innerHTML = `<div class="chart-empty">No transactions match selected filters.</div>`;
      $("ov-insight-line").textContent = "Try resetting country or segment filter.";
      return;
    }

    if (mode === "timeline") {
      const monthKeys = uniq(rows.map((r) => `${r.Year}-${String(r.MonthNumber).padStart(2, "0")}`)).sort();
      const pts = monthKeys.map((mk) => {
        const [y, m] = mk.split("-").map(Number);
        const sub = rows.filter((r) => r.Year === y && r.MonthNumber === m);
        const mShort = sub[0] ? sub[0].MonthName.slice(0, 3) : String(m);
        return { label: `${mShort} '${String(y).slice(2)}`, value: sumField(sub, metric), count: sub.length };
      });
      const hi = pts.reduce((a, b) => (b.value > a.value ? b : a), pts[0]);
      $("ov-insight-line").textContent = `Peak month: ${hi.label} (${fmtMetric(hi.value, metric)}) • ${rows.length} rows`;
      stage.innerHTML = buildTimelineSVG(pts, metric, showLbl);
    } else {
      const items = groupTotals(rows, mode, metric).map((x) => ({
        label: x.label,
        shortLabel: shortName(x.label),
        value: x.value
      }));
      const top = items[0];
      $("ov-insight-line").textContent = `Top ${mode}: ${top.label} (${fmtMetric(top.value, metric)}) • ${rows.length} rows`;
      stage.innerHTML = buildBarSVG(items, metric, showLbl, mode === "Product" || mode === "Segment" || mode === "Country");
    }
    bindTooltips(stage);
  }

  function buildTimelineSVG(pts, metric, showLabels) {
    const W = 780, H = 264, pL = 62, pR = 24, pT = 26, pB = 40;
    const ys = pts.map((p) => p.value);
    let yMin = Math.min(...ys, 0);
    let yMax = Math.max(...ys, 1);
    const pad = (yMax - yMin) * 0.12 || 10;
    yMax += pad;
    if (yMin < 0) yMin -= pad * 0.5;

    const sx = (i) => pts.length === 1 ? (pL + W - pR) / 2 : pL + (i / (pts.length - 1)) * (W - pL - pR);
    const sy = (v) => pT + (1 - (v - yMin) / (yMax - yMin)) * (H - pT - pB);

    let grid = "";
    for (let i = 0; i <= 4; i++) {
      const val = yMin + ((yMax - yMin) * i) / 4;
      const y = sy(val);
      grid += `<line x1="${pL}" y1="${y}" x2="${W - pR}" y2="${y}" stroke="#e7eaf2" />`;
      grid += `<text x="${pL - 8}" y="${y + 4}" text-anchor="end" font-size="9.5" fill="#767f94" font-family="JetBrains Mono, monospace">${fmtMetric(val, metric, true)}</text>`;
    }

    const lineD = pts.map((p, i) => `${i === 0 ? "M" : "L"}${sx(i).toFixed(1)},${sy(p.value).toFixed(1)}`).join(" ");
    const areaD = `${lineD} L${sx(pts.length - 1).toFixed(1)},${sy(0).toFixed(1)} L${sx(0).toFixed(1)},${sy(0).toFixed(1)} Z`;

    let marks = `<path d="${areaD}" fill="#dce0f8" fill-opacity="0.45" />
      <path d="${lineD}" fill="none" stroke="#171a24" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" />`;

    pts.forEach((p, i) => {
      const cx = sx(i), cy = sy(p.value);
      const tip = esc(`<strong>${p.label}</strong><br>${METRIC_LABELS[metric]}: ${fmtMetric(p.value, metric)}<br>${p.count} rows`);
      marks += `<circle cx="${cx}" cy="${cy}" r="5" fill="#171a24" stroke="#fff" stroke-width="2" data-tip="${tip}" style="cursor:pointer" />`;
      if (i % 2 === 0 || pts.length <= 10 || i === pts.length - 1) {
        grid += `<text x="${cx}" y="${H - 12}" text-anchor="middle" font-size="9.5" fill="#767f94" font-family="JetBrains Mono, monospace">${esc(p.label)}</text>`;
      }
      if (showLabels && (i % 2 === 0 || p.value === Math.max(...ys))) {
        marks += `<text x="${cx}" y="${cy - 10}" text-anchor="middle" font-size="8.5" font-weight="600" fill="#3a4154" font-family="JetBrains Mono, monospace">${fmtMetric(p.value, metric, true)}</text>`;
      }
    });

    return `<svg viewBox="0 0 ${W} ${H}">${grid}${marks}</svg>`;
  }

  function buildBarSVG(items, metric, showLabels) {
    if (!items.length) return `<div class="chart-empty">No data</div>`;
    const W = 760, H = 250, pL = 62, pR = 20, pT = 28, pB = 42;
    const minV = Math.min(...items.map((x) => x.value), 0);
    const maxV = Math.max(...items.map((x) => x.value), 1) * 1.12;
    const sy = (v) => pT + (1 - (v - minV) / (maxV - minV || 1)) * (H - pT - pB);
    const zeroY = sy(0);

    let grid = "";
    for (let i = 0; i <= 4; i++) {
      const val = minV + ((maxV - minV) * i) / 4;
      const y = sy(val);
      grid += `<line x1="${pL}" y1="${y}" x2="${W - pR}" y2="${y}" stroke="#e7eaf2" />`;
      grid += `<text x="${pL - 8}" y="${y + 4}" text-anchor="end" font-size="9.5" fill="#767f94" font-family="JetBrains Mono, monospace">${fmtMetric(val, metric, true)}</text>`;
    }
    const gap = 18;
    const bw = Math.max(16, (W - pL - pR - gap * (items.length - 1)) / items.length);
    let bars = `<line x1="${pL}" y1="${zeroY}" x2="${W - pR}" y2="${zeroY}" stroke="#9aa4b8" stroke-width="1" />`;

    items.forEach((it, i) => {
      const x = pL + i * (bw + gap);
      const yVal = sy(it.value);
      const y = Math.min(yVal, zeroY);
      const bh = Math.max(3, Math.abs(zeroY - yVal));
      const fill = it.value < 0 ? "#c23b68" : SERIES_COLORS[i % SERIES_COLORS.length];
      const lbl = it.label === "United States of America" ? "USA" : it.label;
      const tip = esc(`<strong>${it.label}</strong><br>${METRIC_LABELS[metric]}: ${fmtMetric(it.value, metric)}`);
      bars += `<rect x="${x}" y="${y}" width="${bw}" height="${bh}" rx="8" fill="${fill}" data-tip="${tip}" style="cursor:pointer" />`;
      if (showLabels) {
        bars += `<text x="${x + bw / 2}" y="${it.value < 0 ? y + bh + 12 : y - 6}" text-anchor="middle" font-size="9.5" font-weight="700" fill="#171a24" font-family="JetBrains Mono, monospace">${fmtMetric(it.value, metric, true)}</text>`;
      }
      bars += `<text x="${x + bw / 2}" y="${H - 12}" text-anchor="middle" font-size="10" fill="#59627a">${esc(lbl)}</text>`;
    });

    return `<svg viewBox="0 0 ${W} ${H}">${grid}${bars}</svg>`;
  }

  // ---------------- Right Insight Rail ----------------
  function renderRightRail() {
    const prods = groupTotals(state.data, "Product", "Sales");
    const total = Math.max(sumField(state.data, "Sales"), 1);
    $("rail-insights").innerHTML = prods.map((p) => {
      const pct = Math.round((p.value / total) * 100);
      return `<div class="insight-item">
        <div class="insight-icon">${esc(p.label.slice(0, 2).toUpperCase())}</div>
        <div class="insight-body">
          <div class="insight-row"><span>${esc(p.label)}</span><span class="mono">${fmtMoney(p.value, true)}</span></div>
          <div class="insight-bar"><div class="insight-fill" style="width:${pct}%"></div></div>
        </div>
      </div>`;
    }).join("");

    $("rail-prompt-count").textContent = state.samples.length;
    $("rail-prompts").innerHTML = state.samples.slice(0, 5).map((s, i) => `
      <button type="button" class="prompt-item" data-idx="${i}">
        <span class="prompt-avatar av-${ROW_THEMES[i % ROW_THEMES.length]}">${esc(s.Tag.slice(0, 2).toUpperCase())}</span>
        <span class="prompt-text">
          <span class="prompt-q">${esc(s.Question)}</span>
          <span class="prompt-tag">${esc(s.Tag)}</span>
        </span>
      </button>
    `).join("");
    $("rail-prompts").querySelectorAll(".prompt-item").forEach((btn) => {
      btn.addEventListener("click", () => {
        const s = state.samples[Number(btn.dataset.idx)];
        launchAsk(s.Question);
      });
    });
  }

  // ---------------- Deterministic RAG Q&A Engine ----------------
  function parseQuery(q) {
    const ql = String(q || "").toLowerCase();

    let metric = "Sales";
    if (/(gross sales|gross)/.test(ql)) metric = "GrossSales";
    else if (/(unit|units sold|quantity|qty)/.test(ql)) metric = "UnitsSold";
    else if (/(discount|discounts)/.test(ql)) metric = "Discounts";
    else if (/(cogs|cost of goods|cost)/.test(ql)) metric = "COGS";
    else if (/(profit|loss|negative|margin|earn)/.test(ql)) metric = "Profit";
    else if (/(sales|revenue|turnover)/.test(ql)) metric = "Sales";
    else if (ql.trim().length > 0 && !/(government|enterprise|midmarket|small business|channel|canada|france|germany|mexico|usa|united states|paseo|vtt|velo|amarilla|montana|carretera|2013|2014)/.test(ql)) {
      metric = "";
    }

    const filters = {};
    const matchVal = (dim, aliases = {}) => {
      const vals = uniq(state.data.map((r) => r[dim]));
      for (const v of vals.sort((a, b) => b.length - a.length)) {
        if (ql.includes(v.toLowerCase())) { filters[dim] = v; return; }
      }
      for (const [k, v] of Object.entries(aliases)) {
        if (new RegExp(`\\b${k}\\b`).test(ql) && vals.includes(v)) { filters[dim] = v; return; }
      }
    };
    matchVal("Country", { usa: "United States of America", us: "United States of America", america: "United States of America" });
    matchVal("Segment", { gov: "Government", sb: "Small Business" });
    matchVal("Product");
    const bandMatch = ql.match(/\b(high|low|medium|none)\s*(discount|band)?\b/);
    if (bandMatch && /discount|band/.test(ql)) {
      const b = bandMatch[1][0].toUpperCase() + bandMatch[1].slice(1);
      if (state.data.some((r) => r.DiscountBand === b)) filters.DiscountBand = b;
    }

    const yrs = uniq((ql.match(/20\d{2}/g) || []).map(Number));
    const lossOnly = /(negative profit|loss|losses|unprofitable)/.test(ql);
    const compareCogsSales = /cogs/.test(ql) && /sales/.test(ql);

    let groupBy = "";
    if (/(by|across|each|per|which)\s+countr/.test(ql)) groupBy = "Country";
    else if (/(by|across|each|per|which)\s+segment/.test(ql)) groupBy = "Segment";
    else if (/(by|across|each|per|which)\s+product/.test(ql)) groupBy = "Product";
    else if (/(by|across|each|per|which)\s+(discount|band)/.test(ql)) groupBy = "DiscountBand";
    else if (/(2013.*2014|growth|yoy)/.test(ql)) groupBy = "Year";

    let intent = "total";
    if (lossOnly) intent = "loss";
    else if (compareCogsSales) intent = "compareMetrics";
    else if (/(growth|2013.*2014|yoy|increase)/.test(ql)) intent = "growth";
    else if (/(highest|top|best|most|largest|leading)/.test(ql)) intent = "rank";
    else if (groupBy || /(compare|breakdown|by )/.test(ql)) intent = "breakdown";

    return { metric, filters, years: yrs, groupBy, intent, lossOnly };
  }

  function updateParsePills() {
    const q = $("ask-input").value.trim();
    const yrScope = $("ask-year-select").value;
    if (!q) {
      $("pill-metric").className = "parse-pill"; $("pill-metric").textContent = "Metric: —";
      $("pill-filter").className = "parse-pill"; $("pill-filter").textContent = `Scope: ${yrScope === "All" ? "All rows" : yrScope}`;
      $("pill-group").className = "parse-pill"; $("pill-group").textContent = "Group: Auto";
      $("pill-intent").className = "parse-pill"; $("pill-intent").textContent = "Intent: —";
      return;
    }
    const p = parseQuery(q);
    $("pill-metric").textContent = `Metric: ${p.metric ? METRIC_LABELS[p.metric] : "Unknown"}`;
    $("pill-metric").className = `parse-pill ${p.metric ? "good" : "warn"}`;
    const fStr = Object.entries(p.filters).map(([k, v]) => `${v}`).concat(p.years.length ? p.years : (yrScope !== "All" ? [yrScope] : []));
    $("pill-filter").textContent = `Scope: ${fStr.length ? fStr.join(", ") : "All 700 rows"}`;
    $("pill-filter").className = `parse-pill ${fStr.length ? "matched" : ""}`;
    $("pill-group").textContent = `Group: ${p.groupBy || "Auto"}`;
    $("pill-group").className = `parse-pill ${p.groupBy ? "matched" : ""}`;
    $("pill-intent").textContent = `Intent: ${p.intent.toUpperCase()}`;
    $("pill-intent").className = "parse-pill matched";
  }

  function initAskControls() {
    $("sample-chips").innerHTML = state.samples.map((s, i) =>
      `<button type="button" class="chip-btn" data-idx="${i}">${esc(s.Question)}</button>`
    ).join("");
    $("sample-chips").querySelectorAll(".chip-btn").forEach((b) => {
      b.addEventListener("click", () => launchAsk(state.samples[Number(b.dataset.idx)].Question));
    });
  }

  function launchAsk(q) {
    switchView("ask");
    $("ask-input").value = q;
    updateParsePills();
    runAsk();
  }

  function runAsk() {
    const q = $("ask-input").value.trim();
    if (!q) {
      setStatusPill($("ask-status-badge"), "EMPTY", "warn");
      $("ask-meta").textContent = "Enter a question or click a sample chip.";
      return;
    }
    updateParsePills();
    const p = parseQuery(q);
    if (!p.metric) {
      setStatusPill($("ask-status-badge"), "ABSTAINED", "warn");
      $("ask-meta").textContent = "Metric not recognized";
      $("ask-answer-text").textContent = "Try asking about Sales, Gross Sales, Profit, COGS, Units Sold, Discounts, or negative-profit rows across any Country, Segment, Product, or Discount Band.";
      $("ask-calc-trace").textContent = "Skipped — unrecognized metric.";
      $("ask-cite-trace").textContent = "ABSTAINED — no aggregation run.";
      $("ask-chart-stage").innerHTML = `<div class="chart-empty">No chart available.</div>`;
      $("ask-followups").hidden = true;
      state.askResults = [];
      renderAskResultsTable();
      addHistory(q, "ABSTAINED");
      return;
    }

    let rows = cloneRows(state.data);
    for (const [k, v] of Object.entries(p.filters)) rows = rows.filter((r) => r[k] === v);
    const yrScope = $("ask-year-select").value;
    if (p.years.length) rows = rows.filter((r) => p.years.includes(r.Year));
    else if (yrScope !== "All") rows = rows.filter((r) => String(r.Year) === yrScope);
    if (p.lossOnly) rows = rows.filter((r) => r.Profit < 0);

    if (!rows.length) {
      setStatusPill($("ask-status-badge"), "NO DATA", "fail");
      $("ask-meta").textContent = "0 matching rows";
      $("ask-answer-text").textContent = "No transactions matched those filters.";
      $("ask-calc-trace").textContent = "Empty filtered slice.";
      $("ask-cite-trace").textContent = "FAIL — no matching row IDs.";
      $("ask-chart-stage").innerHTML = `<div class="chart-empty">No matching rows.</div>`;
      $("ask-followups").hidden = true;
      state.askResults = [];
      renderAskResultsTable();
      addHistory(q, "NO DATA");
      return;
    }

    state.askResults = rows;
    state.askSort = { col: p.lossOnly ? "Profit" : p.metric, dir: p.lossOnly ? "asc" : "desc" };
    renderAskResultsTable();

    const sSum = sumField(rows, "Sales");
    const pSum = sumField(rows, "Profit");
    const mSum = sumField(rows, p.metric);
    const margin = sSum ? (pSum / sSum) * 100 : 0;
    const sampleIds = rows.slice(0, 8).map((r) => `R${r.RowId} (${r.Country}, ${r.Product}, ${r.MonthName.slice(0, 3)} ${r.Year})`).join("\n");
    const citeTxt = `Matched ${rows.length} of ${state.data.length} CSV rows.\nSample rows:\n${sampleIds}${rows.length > 8 ? `\n… +${rows.length - 8} more rows (export CSV for full set)` : ""}`;

    let answer = "", calc = "", badge = "VERIFIED", kind = "pass", chartHtml = "";

    if (p.intent === "compareMetrics") {
      const cogsSum = sumField(rows, "COGS");
      answer = `For ${Object.values(p.filters).join(", ") || "all rows"}: Sales = ${fmtMoney(sSum)}, COGS = ${fmtMoney(cogsSum)}, Profit = ${fmtMoney(pSum)} (${margin.toFixed(2)}% margin).`;
      calc = `1. Rows matched = ${rows.length}\n2. Total Sales  = ${fmtMoney(sSum)}\n3. Total COGS   = ${fmtMoney(cogsSum)}\n4. Profit       = Sales - COGS = ${fmtMoney(pSum)} (${margin.toFixed(2)}%)`;
      badge = "COMPARED"; kind = "multi";
      chartHtml = buildBarSVG([
        { label: "Sales", value: sSum },
        { label: "COGS", value: cogsSum },
        { label: "Profit", value: pSum }
      ], "Sales", true);
    } else if (p.intent === "growth") {
      const s13 = sumField(rows.filter((r) => r.Year === 2013), p.metric);
      const s14 = sumField(rows.filter((r) => r.Year === 2014), p.metric);
      const delta = s14 - s13;
      const pct = s13 ? (delta / s13) * 100 : 0;
      answer = `${METRIC_LABELS[p.metric]} grew from ${fmtMetric(s13, p.metric)} (2013, 4 mos) to ${fmtMetric(s14, p.metric)} (2014, 12 mos) — change of ${delta >= 0 ? "+" : ""}${fmtMetric(delta, p.metric)} (${pct >= 0 ? "+" : ""}${pct.toFixed(1)}%).`;
      calc = `1. 2013 (${rows.filter((r) => r.Year === 2013).length} rows) = ${fmtMetric(s13, p.metric)}\n2. 2014 (${rows.filter((r) => r.Year === 2014).length} rows) = ${fmtMetric(s14, p.metric)}\n3. Delta = ${fmtMetric(delta, p.metric)} (${pct.toFixed(2)}%)\nNote: 2013 covers Sep–Dec (4 mos); 2014 covers Jan–Dec (12 mos).`;
      badge = "COMPARED"; kind = "multi";
      chartHtml = buildBarSVG([
        { label: "2013 (Sep–Dec)", value: s13 },
        { label: "2014 (Full yr)", value: s14 }
      ], p.metric, true);
    } else if (p.intent === "loss") {
      const bySeg = groupTotals(rows, "Segment", "Profit").sort((a, b) => a.value - b.value);
      const top = bySeg[0];
      answer = `${rows.length} transactions recorded negative profit totaling ${fmtMoney(pSum)}. Most affected segment: ${top.label} (${fmtMoney(top.value)}).`;
      calc = bySeg.map((b, i) => `${i + 1}. ${b.label}: ${fmtMoney(b.value)} (${rows.filter((r) => r.Segment === b.label).length} loss rows)`).join("\n");
      badge = "VERIFIED"; kind = "warn";
      chartHtml = buildBarSVG(bySeg, "Profit", true);
    } else if (p.groupBy || p.intent === "rank" || p.intent === "breakdown") {
      const dim = p.groupBy || (p.filters.Product ? "Country" : "Segment");
      const items = groupTotals(rows, dim, p.metric);
      const top = items[0];
      answer = `${METRIC_LABELS[p.metric]} by ${dim} — Top: ${top.label} (${fmtMetric(top.value, p.metric)}).\n` +
        items.map((x) => `• ${x.label}: ${fmtMetric(x.value, p.metric)}`).join("\n");
      calc = items.map((x, i) => `${i + 1}. ${x.label}: ${fmtMetric(x.value, p.metric)}`).join("\n") + `\nTotal (${rows.length} rows): ${fmtMetric(mSum, p.metric)}`;
      badge = "COMPARED"; kind = "multi";
      chartHtml = buildBarSVG(items, p.metric, true);
    } else {
      const avg = mSum / rows.length;
      answer = `Total ${METRIC_LABELS[p.metric]} (${Object.values(p.filters).join(", ") || "all rows"}${p.years.length ? ", " + p.years.join("/") : ""}): ${fmtMetric(mSum, p.metric)} across ${rows.length} rows (avg ${fmtMetric(avg, p.metric)} / row, margin ${margin.toFixed(1)}%).`;
      calc = `1. Matched rows  = ${rows.length}\n2. Total ${METRIC_LABELS[p.metric]} = ${fmtMetric(mSum, p.metric)}\n3. Average / row = ${fmtMetric(avg, p.metric)}\n4. Profit margin = ${margin.toFixed(2)}%`;
      const byCountry = groupTotals(rows, "Country", p.metric);
      chartHtml = buildBarSVG(byCountry, p.metric, true);
    }

    setStatusPill($("ask-status-badge"), badge, kind);
    $("ask-meta").textContent = `${METRIC_LABELS[p.metric]} • ${rows.length} rows`;
    $("ask-answer-text").textContent = answer;
    $("ask-calc-trace").textContent = calc;
    $("ask-cite-trace").textContent = citeTxt;
    $("ask-chart-stage").innerHTML = chartHtml;
    bindTooltips($("ask-chart-stage"));
    $("ask-copy-btn").disabled = false;
    $("ask-copy-cite-btn").disabled = false;
    $("ask-export-btn").disabled = false;

    const fu = $("ask-followups");
    const followups = [
      { label: `${METRIC_LABELS[p.metric]} by country`, q: `What are total ${METRIC_LABELS[p.metric].toLowerCase()} by country?` },
      { label: `${METRIC_LABELS[p.metric]} by product`, q: `Which product generated the highest ${METRIC_LABELS[p.metric].toLowerCase()}?` },
      { label: "Inspect negative profit", q: "Which segment had negative profit?" }
    ];
    fu.hidden = false;
    fu.innerHTML = followups.map((f, i) => `<button type="button" class="chip-btn" data-fi="${i}">${esc(f.label)}</button>`).join("");
    fu.querySelectorAll("[data-fi]").forEach((btn) => btn.addEventListener("click", () => launchAsk(followups[Number(btn.dataset.fi)].q)));

    addHistory(q, badge);
  }

  function renderAskResultsTable() {
    const cols = ["RowId", "Segment", "Country", "Product", "DiscountBand", "Sales", "COGS", "Profit", "Year"];
    const sorted = sortRows(state.askResults, state.askSort);
    renderTable($("ask-results-table"), cols, sorted.slice(0, 80), state.askSort, (col) => {
      toggleSort(state.askSort, col);
      renderAskResultsTable();
    }, (row) => {
      $("ask-row-detail").textContent = `Row ${row.RowId}: ${row.Segment} • ${row.Country} • ${row.Product} | Sales ${fmtMoney(row.Sales)} − COGS ${fmtMoney(row.COGS)} = Profit ${fmtMoney(row.Profit)}`;
      renderInspector(row);
    });
  }

  function addHistory(q, status) {
    const stamp = new Date().toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
    state.history.unshift({ stamp, q, status });
    state.history = state.history.slice(0, 20);
    $("history-tab-label").textContent = `History (${state.history.length})`;
    $("ask-history-list").innerHTML = state.history.map((h, i) => `
      <button type="button" class="history-item" data-idx="${i}">
        <div class="history-meta">${esc(h.stamp)} • ${esc(h.status)}</div>
        <div>${esc(h.q)}</div>
      </button>`).join("");
    $("ask-history-list").querySelectorAll(".history-item").forEach((b) => {
      b.addEventListener("click", () => launchAsk(state.history[Number(b.dataset.idx)].q));
    });
  }

  // ---------------- Transaction Explorer ----------------
  function initExplorerFilters() {
    syncSelect($("ev-segment-filter"), ["All segments", ...uniq(state.data.map((r) => r.Segment)).sort()], "All segments");
    syncSelect($("ev-country-filter"), ["All countries", ...uniq(state.data.map((r) => r.Country)).sort()], "All countries");
    syncSelect($("ev-product-filter"), ["All products", ...uniq(state.data.map((r) => r.Product)).sort()], "All products");
    syncSelect($("ev-band-filter"), ["All bands", "None", "Low", "Medium", "High"], "All bands");
    syncSelect($("ev-year-filter"), ["All years", ...uniq(state.data.map((r) => r.Year)).sort().map(String)], "All years");
  }

  function resetEvFilters() {
    $("ev-segment-filter").value = "All segments";
    $("ev-country-filter").value = "All countries";
    $("ev-product-filter").value = "All products";
    $("ev-band-filter").value = "All bands";
    $("ev-year-filter").value = "All years";
    $("ev-search-input").value = "";
    $("ev-loss-only").checked = false;
    state.evPage = 1;
    renderEvidenceTable();
  }

  function renderEvidenceTable() {
    const seg = $("ev-segment-filter").value;
    const co = $("ev-country-filter").value;
    const pr = $("ev-product-filter").value;
    const bd = $("ev-band-filter").value;
    const yr = $("ev-year-filter").value;
    const lossOnly = $("ev-loss-only").checked;
    const q = $("ev-search-input").value.trim().toLowerCase();

    const F = state.data.filter((r) => {
      if (seg !== "All segments" && r.Segment !== seg) return false;
      if (co !== "All countries" && r.Country !== co) return false;
      if (pr !== "All products" && r.Product !== pr) return false;
      if (bd !== "All bands" && r.DiscountBand !== bd) return false;
      if (yr !== "All years" && String(r.Year) !== yr) return false;
      if (lossOnly && r.Profit >= 0) return false;
      if (q && !`${r.Segment} ${r.Country} ${r.Product} ${r.DiscountBand} ${r.MonthName} ${r.Year} ${r.RowId}`.toLowerCase().includes(q)) return false;
      return true;
    });
    state.evFiltered = F;

    const totalSales = sumField(F, "Sales");
    const totalProfit = sumField(F, "Profit");
    const margin = totalSales ? (totalProfit / totalSales) * 100 : 0;
    const losses = F.filter((r) => r.Profit < 0).length;
    $("ev-summary-strip").textContent = `${F.length} rows • Sales ${fmtMoney(totalSales)} • Profit ${fmtMoney(totalProfit)} (${margin.toFixed(1)}%) • ${losses} loss rows`;

    const pages = Math.max(1, Math.ceil(F.length / PAGE_SIZE));
    if (state.evPage > pages) state.evPage = pages;
    const start = (state.evPage - 1) * PAGE_SIZE;
    const sorted = sortRows(F, state.evSort);
    const slice = sorted.slice(start, start + PAGE_SIZE);
    $("ev-page-info").textContent = `Page ${state.evPage}/${pages}`;
    $("ev-prev-btn").disabled = state.evPage <= 1;
    $("ev-next-btn").disabled = state.evPage >= pages;

    const cols = ["RowId", "Segment", "Country", "Product", "DiscountBand", "UnitsSold", "Sales", "COGS", "Profit", "Date"];
    renderTable($("ev-table"), cols, slice, state.evSort, (col) => {
      toggleSort(state.evSort, col);
      renderEvidenceTable();
    }, (row) => renderInspector(row));
  }

  function renderInspector(row) {
    state.selectedRow = row;
    setStatusPill($("insp-badge"), `ROW #${row.RowId}`, row.Profit < 0 ? "fail" : "pass");
    const margin = row.Sales ? (row.Profit / row.Sales) * 100 : 0;
    $("insp-meta").innerHTML = `
      <div><strong>${esc(row.Segment)}</strong> • ${esc(row.Country)} • <strong>${esc(row.Product)}</strong></div>
      <div>Discount Band: <strong>${esc(row.DiscountBand)}</strong> • Date: <span class="mono">${esc(row.Date)}</span></div>
      <div>Units: <strong class="mono">${fmtNum(row.UnitsSold)}</strong> • Mfg: ${fmtMoney(row.ManufacturingPrice)} • Sale Price: ${fmtMoney(row.SalePrice)}</div>`;
    $("insp-eq").textContent =
      `Gross Sales : ${fmtMoney(row.GrossSales)}  (${fmtNum(row.UnitsSold)} × ${fmtMoney(row.SalePrice)})\n` +
      `Discounts   : -${fmtMoney(row.Discounts)}\n` +
      `Net Sales   : ${fmtMoney(row.Sales)}\n` +
      `COGS        : -${fmtMoney(row.COGS)}\n` +
      `Profit      : ${fmtMoney(row.Profit)}  (${margin.toFixed(2)}% margin)`;
    $("insp-ask-btn").disabled = false;

    const sub = state.data.filter((r) => r.Product === row.Product);
    const cos = uniq(sub.map((r) => r.Country)).sort();
    const segs = uniq(sub.map((r) => r.Segment)).sort();
    const head = `<tr><th>Segment</th>${cos.map((c) => `<th>${esc(shortName(c))}</th>`).join("")}</tr>`;
    const body = segs.map((s) => {
      const cells = cos.map((c) => {
        const v = sumField(sub.filter((r) => r.Segment === s && r.Country === c), "Sales");
        const hi = s === row.Segment && c === row.Country ? "hi-cell" : "";
        return `<td class="${hi}">${v ? fmtMoney(v, true) : "—"}</td>`;
      }).join("");
      return `<tr><td>${esc(shortName(s))}</td>${cells}</tr>`;
    }).join("");
    $("insp-coord-grid").innerHTML = `<table class="mini-matrix"><thead>${head}</thead><tbody>${body}</tbody></table>`;
  }

  // ---------------- Dataset Manager ----------------
  function renderDatasetManager() {
    const cos = uniq(state.data.map((r) => r.Country)).length;
    const segs = uniq(state.data.map((r) => r.Segment)).length;
    const prods = uniq(state.data.map((r) => r.Product)).length;
    $("ds-name").textContent = state.fileName;
    $("ds-stats").textContent = `${state.data.length} rows • ${segs} segments • ${cos} countries • ${prods} products`;
    $("ds-origin-badge").textContent = state.isUserUpload ? "UPLOADED CSV" : "CLEANED USER CSV";
    renderCoverageChart();

    const cols = ["Segment", "Country", "Product", "DiscountBand", "UnitsSold", "GrossSales", "Discounts", "Sales", "COGS", "Profit", "Date", "Year"];
    $("ds-health-table").querySelector("tbody").innerHTML = cols.map((c) => {
      const valid = state.data.filter((r) => r[c] !== null && r[c] !== undefined && String(r[c]).trim() !== "" && !(typeof r[c] === "number" && !Number.isFinite(r[c]))).length;
      return `<tr><td>${c}</td><td><span class="status-pill ${valid === state.data.length ? "pass" : "warn"}">${valid === state.data.length ? "OK" : "Partial"}</span></td><td class="num">${valid}</td><td class="num">${uniq(state.data.map((r) => r[c])).length}</td></tr>`;
    }).join("");
    renderDatasetPreview();
  }

  function renderCoverageChart() {
    const mode = $("ds-cov-mode").value;
    const items = uniq(state.data.map((r) => r[mode]))
      .map((k) => ({ label: String(k), value: state.data.filter((r) => r[mode] === k).length }))
      .sort((a, b) => b.value - a.value);
    const stage = $("ds-cov-chart");
    stage.innerHTML = buildBarSVG(items, "UnitsSold", true);
    bindTooltips(stage);
  }

  function renderDatasetPreview() {
    const q = $("ds-search-input").value.trim().toLowerCase();
    const P = q ? state.data.filter((r) => Object.values(r).some((v) => String(v).toLowerCase().includes(q))) : state.data;
    $("ds-preview-count").textContent = `${Math.min(P.length, 100)} / ${P.length} rows`;
    renderTable($("ds-preview-table"), ["RowId", "Segment", "Country", "Product", "DiscountBand", "Sales", "COGS", "Profit", "Year"], P.slice(0, 100), { col: "", dir: "asc" }, null, (r) => renderInspector(r));
  }

  // ---------------- Shared Table / Sort / CSV Helpers ----------------
  function sortRows(rows, sortState) {
    if (!sortState.col) return rows;
    const c = sortState.col;
    const m = sortState.dir === "asc" ? 1 : -1;
    return [...rows].sort((a, b) => {
      if (typeof a[c] === "number" && typeof b[c] === "number") return (a[c] - b[c]) * m;
      return String(a[c] ?? "").localeCompare(String(b[c] ?? "")) * m;
    });
  }

  function toggleSort(s, col) {
    if (s.col === col) s.dir = s.dir === "asc" ? "desc" : "asc";
    else { s.col = col; s.dir = "asc"; }
  }

  function renderTable(tableEl, cols, rows, sortState, onSort, onSelect) {
    const moneyCols = new Set(["Sales", "COGS", "Profit", "GrossSales", "Discounts", "ManufacturingPrice", "SalePrice"]);
    const thead = tableEl.querySelector("thead");
    const tbody = tableEl.querySelector("tbody");
    thead.innerHTML = `<tr>${cols.map((c) => `<th data-col="${c}">${c}${sortState.col === c ? (sortState.dir === "asc" ? " ↑" : " ↓") : ""}</th>`).join("")}</tr>`;
    if (onSort) thead.querySelectorAll("th").forEach((th) => th.addEventListener("click", () => onSort(th.dataset.col)));

    if (!rows.length) {
      tbody.innerHTML = `<tr><td colspan="${cols.length}" style="text-align:center;padding:24px;color:var(--muted)">No matching records.</td></tr>`;
      return;
    }

    tbody.innerHTML = rows.map((r, i) => `<tr data-idx="${i}">${cols.map((c) => {
      const isNum = typeof r[c] === "number";
      const val = moneyCols.has(c) ? fmtMoney(r[c]) : c === "UnitsSold" ? fmtNum(r[c]) : r[c];
      const lossCls = c === "Profit" && r[c] < 0 ? "loss-num" : "";
      return `<td class="${isNum ? "num" : ""} ${lossCls}">${esc(val)}</td>`;
    }).join("")}</tr>`).join("");

    if (onSelect) {
      tbody.querySelectorAll("tr").forEach((tr) => {
        tr.addEventListener("click", () => {
          tbody.querySelectorAll("tr").forEach((x) => x.classList.remove("selected-row"));
          tr.classList.add("selected-row");
          onSelect(rows[Number(tr.dataset.idx)]);
        });
      });
    }
  }

  function setStatusPill(el, txt, kind) {
    el.textContent = txt;
    el.className = `status-pill ${kind || ""}`;
  }

  function syncSelect(sel, items, preferred) {
    const old = sel.value;
    sel.innerHTML = items.map((x) => `<option value="${esc(x)}">${esc(x)}</option>`).join("");
    if (items.includes(preferred)) sel.value = preferred;
    else if (items.includes(old)) sel.value = old;
    else if (items.length) sel.value = items[0];
  }

  function parseMoneyJS(val) {
    let s = String(val ?? "").trim();
    if (!s || s === "-" || /^\$\s*-+\s*$/.test(s)) return 0;
    const neg = s.includes("(") && s.includes(")");
    s = s.replace(/[$,()\s]/g, "");
    if (!s || s === "-") return 0;
    const n = Number(s);
    return Number.isFinite(n) ? (neg ? -n : n) : 0;
  }

  function parseUploadedCSV(text) {
    const lines = text.replace(/^\uFEFF/, "").replace(/\r\n/g, "\n").replace(/\r/g, "\n").split("\n").filter((l) => l.trim());
    if (lines.length < 2) throw new Error("CSV needs header + at least 1 data row.");
    const splitLine = (line) => {
      const out = []; let cur = "", inQ = false;
      for (let i = 0; i < line.length; i++) {
        const ch = line[i];
        if (inQ) {
          if (ch === '"' && line[i + 1] === '"') { cur += '"'; i++; }
          else if (ch === '"') inQ = false;
          else cur += ch;
        } else {
          if (ch === '"') inQ = true;
          else if (ch === ",") { out.push(cur.trim()); cur = ""; }
          else cur += ch;
        }
      }
      out.push(cur.trim());
      return out;
    };
    const headers = splitLine(lines[0]).map((h) => h.trim());
    const idxOf = (...names) => headers.findIndex((h) => names.includes(h.toLowerCase().replace(/\s+/g, "")));
    const map = {
      Segment: idxOf("segment"),
      Country: idxOf("country"),
      Product: idxOf("product"),
      DiscountBand: idxOf("discountband"),
      UnitsSold: idxOf("unitssold"),
      ManufacturingPrice: idxOf("manufacturingprice"),
      SalePrice: idxOf("saleprice"),
      GrossSales: idxOf("grosssales"),
      Discounts: idxOf("discounts"),
      Sales: idxOf("sales"),
      COGS: idxOf("cogs"),
      Profit: idxOf("profit"),
      Date: idxOf("date"),
      MonthNumber: idxOf("monthnumber"),
      MonthName: idxOf("monthname"),
      Year: idxOf("year")
    };
    if (map.Segment < 0 || map.Country < 0 || map.Sales < 0 || map.Profit < 0) {
      throw new Error("CSV must include Segment, Country, Sales, and Profit columns.");
    }
    return lines.slice(1).map((line, i) => {
      const c = splitLine(line);
      const get = (k) => (map[k] >= 0 ? (c[map[k]] || "").trim() : "");
      return {
        RowId: i + 1,
        Segment: get("Segment"),
        Country: get("Country"),
        Product: get("Product") || "General",
        DiscountBand: get("DiscountBand") || "None",
        UnitsSold: parseMoneyJS(get("UnitsSold")),
        ManufacturingPrice: parseMoneyJS(get("ManufacturingPrice")),
        SalePrice: parseMoneyJS(get("SalePrice")),
        GrossSales: parseMoneyJS(get("GrossSales")),
        Discounts: parseMoneyJS(get("Discounts")),
        Sales: parseMoneyJS(get("Sales")),
        COGS: parseMoneyJS(get("COGS")),
        Profit: parseMoneyJS(get("Profit")),
        Date: get("Date"),
        MonthNumber: parseInt(get("MonthNumber"), 10) || 1,
        MonthName: get("MonthName") || "Jan",
        Year: parseInt(get("Year"), 10) || 2014
      };
    }).filter((r) => r.Segment);
  }

  function exportCSV(rows, fileName) {
    if (!rows.length) { showToast("No rows to export."); return; }
    const cols = Object.keys(rows[0]);
    const escC = (v) => /[",\n]/.test(String(v ?? "")) ? `"${String(v).replace(/"/g, '""')}"` : String(v ?? "");
    const csv = [cols.join(","), ...rows.map((r) => cols.map((c) => escC(r[c])).join(","))].join("\n");
    const url = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8;" }));
    const a = document.createElement("a");
    a.href = url; a.download = fileName; a.click();
    URL.revokeObjectURL(url);
    showToast(`Exported ${rows.length} rows`);
  }

  function handleCSVFile(file) {
    const reader = new FileReader();
    reader.onload = () => {
      try {
        const parsed = parseUploadedCSV(String(reader.result));
        state.data = parsed;
        state.fileName = file.name;
        state.isUserUpload = true;
        state.selectedSlice = null;
        initExplorerFilters();
        renderLandingPreview();
        renderOverview();
        renderEvidenceTable();
        renderDatasetManager();
        showToast(`Loaded ${parsed.length} rows from ${file.name}`);
      } catch (err) {
        showToast(`Import failed: ${err.message}`);
      }
    };
    reader.readAsText(file);
  }

  // ---------------- Wire Up Events ----------------
  function initEvents() {
    $("skip-loading-btn").addEventListener("click", () => { clearTimeout(state.loadingTimer); showScreen("landing-page"); });
    const enterApp = () => { showScreen("app-shell"); switchView("overview"); };
    $("nav-launch-btn").addEventListener("click", enterApp);
    $("hero-launch-btn").addEventListener("click", enterApp);
    $("footer-launch-btn").addEventListener("click", enterApp);
    $("hero-preview-card").addEventListener("click", enterApp);
    $("hero-preview-card").addEventListener("keydown", (e) => { if (e.key === "Enter" || e.key === " ") enterApp(); });
    $("hero-sample-btn").addEventListener("click", () => { showScreen("app-shell"); launchAsk(state.samples[1]?.Question || "Compare profit across segments"); });
    $("sidebar-home-btn").addEventListener("click", () => showScreen("landing-page"));
    $("replay-loading-btn").addEventListener("click", () => runLoadingSequence(() => showScreen("app-shell")));

    document.querySelectorAll(".nav-icon-btn[data-view]").forEach((b) => b.addEventListener("click", () => switchView(b.dataset.view)));

    $("global-search-input").addEventListener("keydown", (e) => {
      if (e.key === "Enter") {
        resetEvFilters();
        $("ev-search-input").value = e.target.value.trim();
        switchView("evidence");
      }
    });

    // Overview
    $("matrix-layout-select").addEventListener("change", renderMatrix);
    $("matrix-metric-select").addEventListener("change", renderMatrix);
    $("matrix-ask-btn").addEventListener("click", () => {
      const m = $("matrix-metric-select").value;
      const [, col] = $("matrix-layout-select").value.split("|");
      launchAsk(`What are total ${METRIC_LABELS[m].toLowerCase()} by ${col.toLowerCase()}?`);
    });
    ["ov-metric-select", "ov-mode-select", "ov-country-filter", "ov-segment-filter", "ov-labels-toggle"].forEach((id) => {
      $(id).addEventListener("change", renderOverviewTrend);
    });

    // Ask
    $("ask-input").addEventListener("input", updateParsePills);
    $("ask-input").addEventListener("keydown", (e) => { if (e.key === "Enter") runAsk(); });
    $("ask-year-select").addEventListener("change", updateParsePills);
    $("ask-submit-btn").addEventListener("click", runAsk);
    $("ask-clear-btn").addEventListener("click", () => {
      $("ask-input").value = ""; updateParsePills();
      setStatusPill($("ask-status-badge"), "READY", "");
      $("ask-meta").textContent = "Enter a question or tap a sample chip";
      $("ask-answer-text").textContent = "Ask any question about sales, profit, COGS, units sold, discounts, margins, or negative-profit rows.";
      $("ask-calc-trace").textContent = "No calculation performed yet.";
      $("ask-cite-trace").textContent = "No citations checked yet.";
      $("ask-chart-stage").innerHTML = `<div class="chart-empty">Run a query to view chart.</div>`;
      $("ask-followups").hidden = true;
      $("ask-copy-btn").disabled = true;
      $("ask-copy-cite-btn").disabled = true;
      $("ask-export-btn").disabled = true;
      state.askResults = [];
      renderAskResultsTable();
    });
    document.querySelectorAll("[data-ask-left]").forEach((btn) => btn.addEventListener("click", () => {
      document.querySelectorAll("[data-ask-left]").forEach((b) => b.classList.remove("active"));
      btn.classList.add("active");
      $("ask-left-trace").classList.toggle("active", btn.dataset.askLeft === "trace");
      $("ask-left-chart").classList.toggle("active", btn.dataset.askLeft === "chart");
    }));
    document.querySelectorAll("[data-ask-right]").forEach((btn) => btn.addEventListener("click", () => {
      document.querySelectorAll("[data-ask-right]").forEach((b) => b.classList.remove("active"));
      btn.classList.add("active");
      $("ask-right-rows").classList.toggle("active", btn.dataset.askRight === "rows");
      $("ask-right-history").classList.toggle("active", btn.dataset.askRight === "history");
    }));
    $("ask-copy-btn").addEventListener("click", async () => {
      try { await navigator.clipboard.writeText($("ask-answer-text").textContent); showToast("Answer copied"); }
      catch { showToast("Clipboard unavailable"); }
    });
    $("ask-copy-cite-btn").addEventListener("click", async () => {
      try { await navigator.clipboard.writeText(`${$("ask-answer-text").textContent}\n\n${$("ask-calc-trace").textContent}\n\n${$("ask-cite-trace").textContent}`); showToast("Answer & citations copied"); }
      catch { showToast("Clipboard unavailable"); }
    });
    $("ask-print-btn").addEventListener("click", () => window.print());
    $("ask-export-btn").addEventListener("click", () => exportCSV(state.askResults, "finsight_query_rows.csv"));
    $("ask-clear-history-btn").addEventListener("click", () => {
      state.history = [];
      $("history-tab-label").textContent = "History (0)";
      $("ask-history-list").innerHTML = `<div class="muted-sm" style="padding:12px">No queries yet.</div>`;
    });

    // Explorer
    ["ev-segment-filter", "ev-country-filter", "ev-product-filter", "ev-band-filter", "ev-year-filter", "ev-loss-only"].forEach((id) => {
      $(id).addEventListener("change", () => { state.evPage = 1; renderEvidenceTable(); });
    });
    $("ev-search-input").addEventListener("input", () => { state.evPage = 1; renderEvidenceTable(); });
    $("ev-prev-btn").addEventListener("click", () => { if (state.evPage > 1) { state.evPage--; renderEvidenceTable(); } });
    $("ev-next-btn").addEventListener("click", () => { state.evPage++; renderEvidenceTable(); });
    $("ev-reset-btn").addEventListener("click", resetEvFilters);
    $("ev-export-btn").addEventListener("click", () => exportCSV(state.evFiltered, "finsight_filtered_transactions.csv"));
    $("insp-ask-btn").addEventListener("click", () => { if (state.selectedRow) launchAsk(`Compare COGS and sales for ${state.selectedRow.Product}`); });
    $("insp-filter-loss-btn").addEventListener("click", () => {
      resetEvFilters();
      $("ev-loss-only").checked = true;
      renderEvidenceTable();
    });

    // Dataset Manager
    const dz = $("csv-drop-zone"), fi = $("csv-file-input");
    dz.addEventListener("click", () => fi.click());
    fi.addEventListener("change", () => { if (fi.files[0]) handleCSVFile(fi.files[0]); fi.value = ""; });
    dz.addEventListener("dragover", (e) => { e.preventDefault(); dz.classList.add("dragover"); });
    dz.addEventListener("dragleave", () => dz.classList.remove("dragover"));
    dz.addEventListener("drop", (e) => { e.preventDefault(); dz.classList.remove("dragover"); if (e.dataTransfer.files[0]) handleCSVFile(e.dataTransfer.files[0]); });
    $("ds-cov-mode").addEventListener("change", renderCoverageChart);
    $("ds-search-input").addEventListener("input", renderDatasetPreview);
    $("ds-export-btn").addEventListener("click", () => exportCSV(state.data, "financial_sample_clean.csv"));
    $("ds-template-btn").addEventListener("click", () => exportCSV([{
      Segment: "Government", Country: "Canada", Product: "Paseo", DiscountBand: "None",
      UnitsSold: 1000, ManufacturingPrice: 10, SalePrice: 20, GrossSales: 20000, Discounts: 0,
      Sales: 20000, COGS: 10000, Profit: 10000, Date: "01/01/2014", MonthNumber: 1, MonthName: "January", Year: 2014
    }], "financial_sample_template.csv"));
    $("ds-reset-btn").addEventListener("click", () => {
      state.data = cloneRows(BASE_DATA);
      state.fileName = "financial_sample.csv";
      state.isUserUpload = false;
      state.selectedSlice = null;
      initExplorerFilters();
      renderLandingPreview();
      renderOverview();
      renderEvidenceTable();
      renderDatasetManager();
      showToast("Reset to 700-row Financial Sample dataset");
    });

    // Keyboard shortcuts
    document.addEventListener("keydown", (e) => {
      const tag = (e.target.tagName || "").toLowerCase();
      const typing = tag === "input" || tag === "textarea" || tag === "select";
      if (((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "k") || (e.key === "/" && !typing)) {
        if ($("app-shell").classList.contains("active")) {
          e.preventDefault();
          $("global-search-input").focus();
        }
      } else if (e.key === "Escape") {
        tooltip.classList.remove("show");
        if (document.activeElement) document.activeElement.blur();
      }
    });
  }

  initAskControls();
  initExplorerFilters();
  renderLandingPreview();
  renderOverview();
  renderEvidenceTable();
  renderDatasetManager();
  renderAskResultsTable();
  initEvents();
  runLoadingSequence(() => showScreen("landing-page"));
})();
