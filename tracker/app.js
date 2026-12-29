/* Packaging Waste Segregation & Cost-Savings Tracker — Validated Mass-Balance & Audit Engine */
(function () {
  "use strict";

  const STORAGE_MODEL_KEY = "pw_sustainability_model_v1";
  const STORAGE_AUDIT_KEY = "pw_sustainability_audit_v1";

  const AREA_LINES = {
    "Chilled RTE": [
      "Chilled Line 1",
      "Chilled Line 2",
      "Chilled Line 3"
    ],
    "Ambient": [
      "Ambient Line 1 (Sauces)",
      "Ambient Line 2 (Chutneys/Marinades)"
    ]
  };

  const NON_ACTION_PATTERNS = /^(none|none\s*required|n\/?a|nil|nothing|no\s*action|not\s*applicable|ok|okay|-+|\.+)$/i;

  const DEFAULT_MODEL = {
    // Baseline monthly tonnes
    c_gw: 8.5,
    c_cb: 3.5,
    c_fl: 1.2,
    c_pb: 1.8,
    a_gw: 5.5,
    a_cb: 3.0,
    a_fl: 0.8,
    a_pb: 0.7,
    // Post-implementation monthly tonnes diverted from general waste (totals 2.52 t/mo = 18.0% of 14.0 t/mo)
    div_c_cb: 0.65,
    div_c_fl: 0.42,
    div_c_pb: 0.4,
    div_a_cb: 0.55,
    div_a_fl: 0.3,
    div_a_pb: 0.2,
    // Hypothetical UK commercial rates (£/tonne; negative = rebate)
    rate_gw: 175,
    rate_cb: -20,
    rate_fl: 35,
    rate_pb: 25,
    // Hypothetical one-off implementation costs (£)
    capex_bins: 975,
    capex_signs: 225,
    capex_liners: 120,
    capex_train: 160,
    // Hypothetical lifecycle CO2e avoided factors (tCO2e per tonne diverted)
    co2_cb: 0.85,
    co2_fl: 1.1,
    co2_pb: 0.8
  };

  const NON_NEGATIVE_KEYS = new Set([
    "c_gw", "c_cb", "c_fl", "c_pb",
    "a_gw", "a_cb", "a_fl", "a_pb",
    "div_c_cb", "div_c_fl", "div_c_pb",
    "div_a_cb", "div_a_fl", "div_a_pb",
    "rate_gw",
    "capex_bins", "capex_signs", "capex_liners", "capex_train",
    "co2_cb", "co2_fl", "co2_pb"
  ]);

  const DEFAULT_AUDITS = [
    { id: 1, date: "2026-09-07", area: "Chilled RTE", line: "Chilled Line 1", stream: "Blue — Cardboard", status: "MINOR", notes: "2 clean meal sleeves mixed into cardboard bin", action: "Removed items; briefed line operator on Yellow bin", auditor: "Site Lead" },
    { id: 2, date: "2026-09-07", area: "Chilled RTE", line: "Chilled Line 2", stream: "Green — Plastic Film", status: "FAIL", notes: "Disposable gloves & blue roll in clear film liner", action: "Bag diverted to Black general waste; 5-min shift huddle held", auditor: "Site Lead" },
    { id: 3, date: "2026-09-07", area: "Ambient", line: "Ambient Line 1 (Sauces)", stream: "Blue — Cardboard", status: "PASS", notes: "All corrugated outer cases flattened, clean & dry", action: "None required", auditor: "Site Lead" },
    { id: 4, date: "2026-09-14", area: "Chilled RTE", line: "Chilled Line 3", stream: "Yellow — Paperboard", status: "PASS", notes: "Clean rejected meal sleeves segregated properly", action: "None required", auditor: "QA Auditor" },
    { id: 5, date: "2026-09-14", area: "Ambient", line: "Ambient Line 2 (Chutneys/Marinades)", stream: "Green — Plastic Film", status: "MINOR", notes: "1 clean cardboard tray insert placed beside shrink wrap", action: "Moved to Blue bin; signage raised to eye level", auditor: "QA Auditor" },
    { id: 6, date: "2026-09-21", area: "Chilled RTE", line: "Chilled Line 2", stream: "Green — Plastic Film", status: "PASS", notes: "Clear liner 100% clean pallet & shrink wrap", action: "Positive feedback shared at shift handover", auditor: "Site Lead" },
    { id: 7, date: "2026-09-21", area: "Ambient", line: "Ambient Line 1 (Sauces)", stream: "Yellow — Paperboard", status: "PASS", notes: "Clean jar divider boards dry and uncontaminated", action: "None required", auditor: "Site Lead" },
    { id: 8, date: "2026-09-28", area: "Chilled RTE", line: "Chilled Line 1", stream: "Blue — Cardboard", status: "PASS", notes: "Clean flattened outer cases; emptied at 75% capacity", action: "None required", auditor: "QA Auditor" },
    { id: 9, date: "2026-10-05", area: "Ambient", line: "Ambient Line 2 (Chutneys/Marinades)", stream: "Blue — Cardboard", status: "PASS", notes: "Soiled chutney box correctly placed in Black bin; Blue bin clean", action: "None required", auditor: "QA Auditor" },
    { id: 10, date: "2026-10-12", area: "Chilled RTE", line: "Chilled Line 3", stream: "Green — Plastic Film", status: "PASS", notes: "Zero PPE/food contamination; cleaning transfer verified", action: "None required", auditor: "Site Lead" },
    { id: 11, date: "2026-10-19", area: "Ambient", line: "Ambient Line 1 (Sauces)", stream: "Green — Plastic Film", status: "PASS", notes: "Clean stretch wrap baled cleanly with zero rejects", action: "None required", auditor: "QA Auditor" },
    { id: 12, date: "2026-10-26", area: "Chilled RTE", line: "Chilled Line 1", stream: "Yellow — Paperboard", status: "PASS", notes: "Month-2 compliance verified; SOP-ENV-014 embedded", action: "None required", auditor: "Site Lead" }
  ];

  const SORTING_ITEMS = [
    { item: "Flattened clean corrugated outer case", bin: "BLUE — Clean Cardboard", badge: "badge-blue", reason: "Clean, dry corrugated board goes into Blue bins (flattened to save space and maximise baling efficiency)." },
    { item: "Unused / rejected chilled RTE meal sleeve", bin: "YELLOW — Clean Paperboard", badge: "badge-yellow", reason: "Clean, dry paperboard meal sleeves are recycled via the Yellow paperboard stream." },
    { item: "Pallet stretch wrap / jar shrink film", bin: "GREEN — Clean Plastic Film", badge: "badge-green", reason: "Clean LDPE stretch and shrink wrap belongs in the Green bin with a clear liner for easy visual checks." },
    { item: "Cardboard box with chutney or sauce spill", bin: "BLACK — General Waste", badge: "badge-black", reason: "Food-soiled or wet cardboard contaminates clean paper bales and risks full load rejection. Always use Black." },
    { item: "Used disposable gloves, hairnets & blue roll", bin: "BLACK — General Waste", badge: "badge-black", reason: "PPE and blue roll are strictly prohibited in recycling streams — always place in the Black general waste bin." },
    { item: "Clean ambient jar/bottle divider board", bin: "YELLOW — Clean Paperboard", badge: "badge-yellow", reason: "Clean, unsoiled divider card from ambient sauce/marinade lines is high-grade paperboard for Yellow bins." },
    { item: "Marinade pouch with product residue", bin: "BLACK — General Waste", badge: "badge-black", reason: "Composite multi-layer pouches and any food-contaminated film cannot be recycled with clean LDPE film." },
    { item: "Clean outer polythene bag from dry ingredients", bin: "GREEN — Clean Plastic Film", badge: "badge-green", reason: "Shake clean and dry; uncontaminated outer LDPE polybags go in the Green plastic film bin." },
    { item: "Plastic strapping / sticky tape reels", bin: "BLACK — General Waste", badge: "badge-black", reason: "Rigid plastic strapping tangles film balers and contaminates clean LDPE loads — place in Black." }
  ];

  let model = loadModel();
  let audits = loadAudits();
  let pendingConfirmCallback = null;

  function sanitizeModelObject(raw) {
    const clean = Object.assign({}, DEFAULT_MODEL);
    Object.keys(DEFAULT_MODEL).forEach((k) => {
      if (raw && raw[k] !== undefined && raw[k] !== null && raw[k] !== "") {
        const num = Number(raw[k]);
        if (Number.isFinite(num)) {
          clean[k] = NON_NEGATIVE_KEYS.has(k) ? Math.max(0, num) : num;
        }
      }
    });
    return clean;
  }

  function loadModel() {
    try {
      const saved = localStorage.getItem(STORAGE_MODEL_KEY);
      if (saved) return sanitizeModelObject(JSON.parse(saved));
    } catch (e) {}
    return Object.assign({}, DEFAULT_MODEL);
  }

  function saveModel() {
    try {
      localStorage.setItem(STORAGE_MODEL_KEY, JSON.stringify(model));
    } catch (e) {}
  }

  function loadAudits() {
    try {
      const saved = localStorage.getItem(STORAGE_AUDIT_KEY);
      if (saved) {
        const parsed = JSON.parse(saved);
        if (Array.isArray(parsed)) return parsed;
      }
    } catch (e) {}
    return DEFAULT_AUDITS.map((a) => Object.assign({}, a));
  }

  function saveAudits() {
    try {
      localStorage.setItem(STORAGE_AUDIT_KEY, JSON.stringify(audits));
    } catch (e) {}
  }

  function fmtCurrency(val, decimals) {
    const d = decimals === undefined ? 0 : decimals;
    const sign = val < 0 ? "-" : "";
    return sign + "£" + Math.abs(val).toLocaleString("en-GB", { minimumFractionDigits: d, maximumFractionDigits: d });
  }

  function fmtNum(val, decimals) {
    const d = decimals === undefined ? 2 : decimals;
    return val.toLocaleString("en-GB", { minimumFractionDigits: d, maximumFractionDigits: d });
  }

  /**
   * Strict Per-Area Mass-Balance Calculation Engine
   * Guarantees:
   * 1. No negative tonnages, capex, or carbon factors.
   * 2. Effective Chilled diversion <= Chilled baseline general waste (0 when Chilled GW == 0).
   * 3. Effective Ambient diversion <= Ambient baseline general waste (0 when Ambient GW == 0).
   * 4. Total post-implementation packaging == Total baseline packaging (conservation of mass).
   * 5. Recycling rate is always in [0%, 100%].
   */
  function computeMetrics(raw) {
    const c_gw = Math.max(0, Number(raw.c_gw) || 0);
    const c_cb = Math.max(0, Number(raw.c_cb) || 0);
    const c_fl = Math.max(0, Number(raw.c_fl) || 0);
    const c_pb = Math.max(0, Number(raw.c_pb) || 0);

    const a_gw = Math.max(0, Number(raw.a_gw) || 0);
    const a_cb = Math.max(0, Number(raw.a_cb) || 0);
    const a_fl = Math.max(0, Number(raw.a_fl) || 0);
    const a_pb = Math.max(0, Number(raw.a_pb) || 0);

    const req_c_cb = Math.max(0, Number(raw.div_c_cb) || 0);
    const req_c_fl = Math.max(0, Number(raw.div_c_fl) || 0);
    const req_c_pb = Math.max(0, Number(raw.div_c_pb) || 0);
    const req_div_c = req_c_cb + req_c_fl + req_c_pb;

    const req_a_cb = Math.max(0, Number(raw.div_a_cb) || 0);
    const req_a_fl = Math.max(0, Number(raw.div_a_fl) || 0);
    const req_a_pb = Math.max(0, Number(raw.div_a_pb) || 0);
    const req_div_a = req_a_cb + req_a_fl + req_a_pb;

    // Per-area proportional mass-balance scaling
    const chilledExceeded = req_div_c > c_gw + 1e-9;
    const ambientExceeded = req_div_a > a_gw + 1e-9;

    const scale_c = (c_gw <= 0 || req_div_c <= 0) ? 0 : (req_div_c > c_gw ? c_gw / req_div_c : 1);
    const scale_a = (a_gw <= 0 || req_div_a <= 0) ? 0 : (req_div_a > a_gw ? a_gw / req_div_a : 1);

    const eff_c_cb = req_c_cb * scale_c;
    const eff_c_fl = req_c_fl * scale_c;
    const eff_c_pb = req_c_pb * scale_c;
    const div_c_total = eff_c_cb + eff_c_fl + eff_c_pb;

    const eff_a_cb = req_a_cb * scale_a;
    const eff_a_fl = req_a_fl * scale_a;
    const eff_a_pb = req_a_pb * scale_a;
    const div_a_total = eff_a_cb + eff_a_fl + eff_a_pb;

    const base_gw = c_gw + a_gw;
    const base_cb = c_cb + a_cb;
    const base_fl = c_fl + a_fl;
    const base_pb = c_pb + a_pb;
    const base_recycled = base_cb + base_fl + base_pb;
    const total_pkg = base_gw + base_recycled;

    const div_cb = eff_c_cb + eff_a_cb;
    const div_fl = eff_c_fl + eff_a_fl;
    const div_pb = eff_c_pb + eff_a_pb;
    const div_total = div_c_total + div_a_total;

    const post_gw = Math.max(0, base_gw - div_total);
    const post_cb = base_cb + div_cb;
    const post_fl = base_fl + div_fl;
    const post_pb = base_pb + div_pb;
    const post_recycled = post_cb + post_fl + post_pb;

    const gw_reduction_pct = base_gw > 0 ? (div_total / base_gw) * 100 : 0;
    const base_recycle_rate = total_pkg > 0 ? (base_recycled / total_pkg) * 100 : 0;
    const post_recycle_rate = total_pkg > 0 ? (post_recycled / total_pkg) * 100 : 0;

    const rate_gw = Math.max(0, Number(raw.rate_gw) || 0);
    const rate_cb = Number(raw.rate_cb) || 0;
    const rate_fl = Number(raw.rate_fl) || 0;
    const rate_pb = Number(raw.rate_pb) || 0;

    const base_cost_mo = base_gw * rate_gw + base_cb * rate_cb + base_fl * rate_fl + base_pb * rate_pb;
    const post_cost_mo = post_gw * rate_gw + post_cb * rate_cb + post_fl * rate_fl + post_pb * rate_pb;
    const savings_mo = base_cost_mo - post_cost_mo;
    const savings_yr = savings_mo * 12;
    const spend_cut_pct = base_cost_mo > 0 ? (savings_mo / base_cost_mo) * 100 : 0;

    const total_capex =
      Math.max(0, Number(raw.capex_bins) || 0) +
      Math.max(0, Number(raw.capex_signs) || 0) +
      Math.max(0, Number(raw.capex_liners) || 0) +
      Math.max(0, Number(raw.capex_train) || 0);

    const payback_mo = savings_mo > 0 ? total_capex / savings_mo : Infinity;
    const yr1_net = savings_yr - total_capex;
    const yr1_roi_pct = total_capex > 0 ? (yr1_net / total_capex) * 100 : 0;

    const co2_cb = Math.max(0, Number(raw.co2_cb) || 0);
    const co2_fl = Math.max(0, Number(raw.co2_fl) || 0);
    const co2_pb = Math.max(0, Number(raw.co2_pb) || 0);
    const co2_yr = div_cb * 12 * co2_cb + div_fl * 12 * co2_fl + div_pb * 12 * co2_pb;

    // Area summaries
    const c_total = c_gw + c_cb + c_fl + c_pb;
    const c_post_gw = Math.max(0, c_gw - div_c_total);
    const c_gw_cut = c_gw > 0 ? (div_c_total / c_gw) * 100 : 0;
    const c_new_rr = c_total > 0 ? ((c_total - c_post_gw) / c_total) * 100 : 0;

    const a_total = a_gw + a_cb + a_fl + a_pb;
    const a_post_gw = Math.max(0, a_gw - div_a_total);
    const a_gw_cut = a_gw > 0 ? (div_a_total / a_gw) * 100 : 0;
    const a_new_rr = a_total > 0 ? ((a_total - a_post_gw) / a_total) * 100 : 0;

    return {
      c_gw, a_gw,
      req_div_c, req_div_a,
      eff_c_cb, eff_c_fl, eff_c_pb,
      eff_a_cb, eff_a_fl, eff_a_pb,
      chilledExceeded, ambientExceeded,
      base_gw, base_cb, base_fl, base_pb, base_recycled, total_pkg,
      div_cb, div_fl, div_pb, div_total, div_c_total, div_a_total,
      post_gw, post_cb, post_fl, post_pb, post_recycled,
      gw_reduction_pct, base_recycle_rate, post_recycle_rate,
      rate_gw, rate_cb, rate_fl, rate_pb,
      base_cost_mo, post_cost_mo, savings_mo, savings_yr, spend_cut_pct,
      total_capex, payback_mo, yr1_net, yr1_roi_pct, co2_yr,
      c_total, c_post_gw, c_gw_cut, c_new_rr,
      a_total, a_post_gw, a_gw_cut, a_new_rr
    };
  }

  function updateValidationUI(r, hasNegativeRaw) {
    const messages = [];
    if (hasNegativeRaw) {
      messages.push("Negative values are not permitted for waste tonnages, general waste fee, capex, or carbon factors and are treated as 0.");
    }
    if (r.chilledExceeded) {
      messages.push(
        `Chilled RTE requested diversion (${fmtNum(r.req_div_c, 2)} t/mo) exceeds available Chilled general waste (${fmtNum(r.c_gw, 2)} t/mo) — effective Chilled diversion capped at ${fmtNum(r.c_gw, 2)} t/mo.`
      );
    }
    if (r.ambientExceeded) {
      messages.push(
        `Ambient requested diversion (${fmtNum(r.req_div_a, 2)} t/mo) exceeds available Ambient general waste (${fmtNum(r.a_gw, 2)} t/mo) — effective Ambient diversion capped at ${fmtNum(r.a_gw, 2)} t/mo.`
      );
    }

    const dashAlert = document.getElementById("dashboard-validation-alert");
    const calcAlert = document.getElementById("calc-validation-alert");
    const dashMsg = document.getElementById("dashboard-validation-msg");
    const calcMsg = document.getElementById("calc-validation-msg");

    if (messages.length > 0) {
      const html = "<strong>Mass-Balance Validation Active:</strong> " + messages.map(escapeHtml).join(" ");
      dashMsg.innerHTML = html;
      calcMsg.innerHTML = html;
      dashAlert.hidden = false;
      calcAlert.hidden = false;
    } else {
      dashAlert.hidden = true;
      calcAlert.hidden = true;
    }

    // Highlight exceeded area diversion fields
    ["in-div-c-cb", "in-div-c-fl", "in-div-c-pb"].forEach((id) => {
      const el = document.getElementById(id);
      if (!el) return;
      const bad = r.chilledExceeded || parseFloat(el.value) < 0;
      el.classList.toggle("input-invalid", bad);
      el.setAttribute("aria-invalid", bad ? "true" : "false");
      el.max = String(r.c_gw);
    });

    ["in-div-a-cb", "in-div-a-fl", "in-div-a-pb"].forEach((id) => {
      const el = document.getElementById(id);
      if (!el) return;
      const bad = r.ambientExceeded || parseFloat(el.value) < 0;
      el.classList.toggle("input-invalid", bad);
      el.setAttribute("aria-invalid", bad ? "true" : "false");
      el.max = String(r.a_gw);
    });

    document.getElementById("hint-div-c").textContent = `Chilled cap: ${fmtNum(r.c_gw, 2)} t/mo (requested: ${fmtNum(r.req_div_c, 2)} t)`;
    document.getElementById("hint-div-a").textContent = `Ambient cap: ${fmtNum(r.a_gw, 2)} t/mo (requested: ${fmtNum(r.req_div_a, 2)} t)`;

    // Disable reduction slider when no baseline general waste exists
    const slider = document.getElementById("input-reduction-slider");
    const helper = document.getElementById("slider-helper-text");
    if (r.base_gw <= 0) {
      slider.disabled = true;
      slider.value = 0;
      document.getElementById("slider-pct-label").textContent = "0.0%";
      helper.textContent = "Baseline general waste is 0.00 t/mo — no general waste is available to divert.";
    } else {
      slider.disabled = false;
      slider.value = Math.min(100, Math.max(0, Number(r.gw_reduction_pct.toFixed(1))));
      document.getElementById("slider-pct-label").textContent = fmtNum(r.gw_reduction_pct, 1) + "%";
      helper.textContent = "Drag to scale diversion proportionally within each area's available general waste (0%–100%).";
    }
  }

  function clampModelInputsToPhysicalLimits() {
    const r = computeMetrics(model);
    NON_NEGATIVE_KEYS.forEach((k) => {
      if (model[k] < 0 || !Number.isFinite(model[k])) model[k] = 0;
    });
    model.div_c_cb = Number(r.eff_c_cb.toFixed(2));
    model.div_c_fl = Number(r.eff_c_fl.toFixed(2));
    model.div_c_pb = Number(r.eff_c_pb.toFixed(2));
    model.div_a_cb = Number(r.eff_a_cb.toFixed(2));
    model.div_a_fl = Number(r.eff_a_fl.toFixed(2));
    model.div_a_pb = Number(r.eff_a_pb.toFixed(2));
    saveModel();
    populateInputs();
    renderDashboard();
  }

  function renderDashboard() {
    let hasNegativeRaw = false;
    INPUT_MAP.forEach(([elId, key]) => {
      const el = document.getElementById(elId);
      if (!el) return;
      const v = parseFloat(el.value);
      const negBad = NON_NEGATIVE_KEYS.has(key) && v < 0;
      if (negBad) hasNegativeRaw = true;
      if (!elId.startsWith("in-div-")) {
        el.classList.toggle("input-invalid", negBad);
        el.setAttribute("aria-invalid", negBad ? "true" : "false");
      }
    });

    const r = computeMetrics(model);
    updateValidationUI(r, hasNegativeRaw);

    // Note: Actual Site Outcome (~18% in 2 months) is intentionally static in HTML and NEVER modified here.
    const redPrefix = r.div_total > 0 ? "-" : "";
    document.getElementById("kpi-modelled-gw-reduction").textContent = redPrefix + fmtNum(r.gw_reduction_pct, 1) + "%";
    document.getElementById("kpi-modelled-gw-tonnes").textContent =
      redPrefix + fmtNum(r.div_total, 2) + " t/mo · " + redPrefix + fmtNum(r.div_total * 12, 2) + " t/yr diverted";
    document.getElementById("kpi-annual-savings").textContent = fmtCurrency(r.savings_yr, 2);
    document.getElementById("kpi-monthly-savings").textContent =
      fmtCurrency(r.savings_mo, 2) + " / mo (" + (r.spend_cut_pct > 0 ? "-" : "") + fmtNum(r.spend_cut_pct, 1) + "% spend) · Modelled";
    document.getElementById("kpi-recycling-rate").textContent = fmtNum(r.post_recycle_rate, 1) + "%";
    document.getElementById("kpi-recycling-delta").textContent =
      "Up +" + fmtNum(r.post_recycle_rate - r.base_recycle_rate, 1) + " pts from " + fmtNum(r.base_recycle_rate, 1) + "% modelled baseline";
    document.getElementById("kpi-payback").textContent = Number.isFinite(r.payback_mo) ? fmtNum(r.payback_mo, 2) + " mo" : "N/A";
    document.getElementById("kpi-roi").textContent =
      fmtNum(r.yr1_roi_pct, 1) + "% Year-1 ROI (" + fmtCurrency(r.total_capex, 0) + " modelled setup)";
    document.getElementById("kpi-co2").textContent = fmtNum(r.co2_yr, 2) + " tCO₂e";

    renderTrendChart(r);
    renderStreamsChart(r);

    // Stream breakdown table (uses strictly mass-balanced effective shifts)
    const rows = [
      { label: "General Waste (Black Bin)", badge: "badge-black", base: r.base_gw, post: r.post_gw, shift: -r.div_total, rate: r.rate_gw },
      { label: "Clean Cardboard (Blue Bin)", badge: "badge-blue", base: r.base_cb, post: r.post_cb, shift: r.div_cb, rate: r.rate_cb },
      { label: "Clean Plastic Film (Green Bin)", badge: "badge-green", base: r.base_fl, post: r.post_fl, shift: r.div_fl, rate: r.rate_fl },
      { label: "Clean Paperboard (Yellow Bin)", badge: "badge-yellow", base: r.base_pb, post: r.post_pb, shift: r.div_pb, rate: r.rate_pb }
    ];

    const tbody = document.getElementById("dashboard-stream-tbody");
    tbody.innerHTML = rows.map((row) => {
      const annShift = row.shift * 12;
      const annCostDelta = annShift * row.rate;
      const shiftStr = (row.shift > 0 ? "+" : "") + fmtNum(row.shift, 2) + " t";
      const annShiftStr = (annShift > 0 ? "+" : "") + fmtNum(annShift, 2) + " t";
      const costStr = (annCostDelta > 0 ? "+" : "") + fmtCurrency(annCostDelta, 2);
      return `<tr>
        <td><span class="badge ${row.badge}">${row.label}</span></td>
        <td class="right num">${fmtNum(row.base, 2)}</td>
        <td class="right num">${fmtNum(row.post, 2)}</td>
        <td class="right num">${shiftStr}</td>
        <td class="right num">${annShiftStr}</td>
        <td class="right num">${fmtCurrency(row.rate, 0)}</td>
        <td class="right num" style="color:${annCostDelta < 0 ? "#0f766e" : "#526860"}; font-weight:600;">${costStr}</td>
      </tr>`;
    }).join("") + `<tr class="total-row">
      <td>Total / Net Annual Cost Impact</td>
      <td class="right num">${fmtNum(r.total_pkg, 2)}</td>
      <td class="right num">${fmtNum(r.post_gw + r.post_recycled, 2)}</td>
      <td class="right num">0.00 t</td>
      <td class="right num">0.00 t</td>
      <td class="right num">—</td>
      <td class="right num" style="color:#0f766e;">${fmtCurrency(-r.savings_yr, 2)}</td>
    </tr>`;

    // Area comparison table
    const areaBody = document.getElementById("dashboard-area-tbody");
    areaBody.innerHTML = `
      <tr>
        <td><strong>Chilled Ready-to-Eat Meal Lines</strong></td>
        <td class="right num">${fmtNum(r.c_total, 2)}</td>
        <td class="right num">${fmtNum(r.c_gw, 2)} t/mo</td>
        <td class="right num">${fmtNum(r.c_post_gw, 2)} t/mo</td>
        <td class="right num">${r.div_c_total > 0 ? "+" : ""}${fmtNum(r.div_c_total, 2)} t/mo</td>
        <td class="right num" style="color:#0f766e; font-weight:700;">${r.c_gw_cut > 0 ? "-" : ""}${fmtNum(r.c_gw_cut, 1)}%</td>
        <td class="right num">${fmtNum(r.c_new_rr, 1)}%</td>
      </tr>
      <tr>
        <td><strong>Ambient Lines (Sauces, Chutneys &amp; Marinades)</strong></td>
        <td class="right num">${fmtNum(r.a_total, 2)}</td>
        <td class="right num">${fmtNum(r.a_gw, 2)} t/mo</td>
        <td class="right num">${fmtNum(r.a_post_gw, 2)} t/mo</td>
        <td class="right num">${r.div_a_total > 0 ? "+" : ""}${fmtNum(r.div_a_total, 2)} t/mo</td>
        <td class="right num" style="color:#0f766e; font-weight:700;">${r.a_gw_cut > 0 ? "-" : ""}${fmtNum(r.a_gw_cut, 1)}%</td>
        <td class="right num">${fmtNum(r.a_new_rr, 1)}%</td>
      </tr>
      <tr class="total-row">
        <td>Combined Site Total</td>
        <td class="right num">${fmtNum(r.total_pkg, 2)}</td>
        <td class="right num">${fmtNum(r.base_gw, 2)} t/mo</td>
        <td class="right num">${fmtNum(r.post_gw, 2)} t/mo</td>
        <td class="right num">${r.div_total > 0 ? "+" : ""}${fmtNum(r.div_total, 2)} t/mo</td>
        <td class="right num" style="color:#0f766e;">${r.gw_reduction_pct > 0 ? "-" : ""}${fmtNum(r.gw_reduction_pct, 1)}%</td>
        <td class="right num">${fmtNum(r.post_recycle_rate, 1)}%</td>
      </tr>
    `;

    // Calculator live summary panel
    document.getElementById("calc-summary-list").innerHTML = `
      <div class="summary-row"><span>Modelled Baseline Monthly Spend</span><strong class="num">${fmtCurrency(r.base_cost_mo, 2)}</strong></div>
      <div class="summary-row"><span>Modelled Post-Project Monthly Spend</span><strong class="num">${fmtCurrency(r.post_cost_mo, 2)}</strong></div>
      <div class="summary-row highlight"><span>Modelled Monthly Net Savings</span><span class="num">${fmtCurrency(r.savings_mo, 2)} / mo</span></div>
      <div class="summary-row highlight"><span>Modelled Annualised Net Savings</span><span class="num">${fmtCurrency(r.savings_yr, 2)} / yr</span></div>
      <div class="summary-row"><span>Modelled One-Off Setup Capex</span><strong class="num">${fmtCurrency(r.total_capex, 2)}</strong></div>
      <div class="summary-row"><span>Modelled Simple Payback Period</span><strong class="num">${Number.isFinite(r.payback_mo) ? fmtNum(r.payback_mo, 2) + " months" : "N/A"}</strong></div>
      <div class="summary-row"><span>Modelled Year-1 Net Benefit &amp; ROI</span><strong class="num" style="color:${r.yr1_net >= 0 ? "#0f766e" : "#b91c1c"};">${fmtCurrency(r.yr1_net, 2)} (${fmtNum(r.yr1_roi_pct, 1)}% ROI)</strong></div>
      <div class="summary-row"><span>Modelled 3-Year Cumulative Net Benefit</span><strong class="num" style="color:${r.savings_yr * 3 - r.total_capex >= 0 ? "#0f766e" : "#b91c1c"};">${fmtCurrency(r.savings_yr * 3 - r.total_capex, 2)}</strong></div>
      <div class="summary-row"><span>Effective General Waste Diverted</span><strong class="num">${fmtNum(r.div_total, 2)} t/mo (${fmtNum(r.div_total * 12, 2)} t/yr)</strong></div>
      <div class="summary-row"><span>Mass Balance Check (Before vs. After)</span><strong class="num" style="color:#0f766e;">${fmtNum(r.total_pkg, 2)} t = ${fmtNum(r.post_gw + r.post_recycled, 2)} t</strong></div>
      <div class="summary-row"><span>Modelled Packaging Recycling Rate</span><strong class="num">${fmtNum(r.base_recycle_rate, 1)}% &rarr; ${fmtNum(r.post_recycle_rate, 1)}%</strong></div>
      <div class="summary-row"><span>Modelled Lifecycle CO₂e Avoided</span><strong class="num" style="color:#0f766e;">${fmtNum(r.co2_yr, 2)} tCO₂e / year</strong></div>
    `;
  }

  function renderTrendChart(r) {
    const ramps = [0, 0, 0, 0, 0.25, 0.45, 0.65, 0.80, 0.90, 0.95, 1.0, 1.0];
    const weeks = ramps.map((frac, idx) => {
      const gw = (r.base_gw - r.div_total * frac) * (12 / 52);
      const rec = (r.base_recycled + r.div_total * frac) * (12 / 52);
      return { w: "W" + (idx + 1), gw, rec };
    });

    const maxVal = Math.max(...weeks.map((d) => Math.max(d.gw, d.rec)), 0.5) * 1.15;
    const W = 560, H = 230, padL = 40, padR = 16, padT = 18, padB = 30;
    const plotW = W - padL - padR;
    const plotH = H - padT - padB;
    const xAt = (i) => padL + (i / (weeks.length - 1)) * plotW;
    const yAt = (v) => padT + plotH - (v / maxVal) * plotH;

    const gwPath = weeks.map((d, i) => `${i === 0 ? "M" : "L"}${xAt(i).toFixed(1)},${yAt(d.gw).toFixed(1)}`).join(" ");
    const recPath = weeks.map((d, i) => `${i === 0 ? "M" : "L"}${xAt(i).toFixed(1)},${yAt(d.rec).toFixed(1)}`).join(" ");

    let grid = "";
    for (let g = 0; g <= 4; g++) {
      const val = (maxVal / 4) * g;
      const y = yAt(val);
      grid += `<line x1="${padL}" y1="${y}" x2="${W - padR}" y2="${y}" stroke="#e2ebe7" stroke-dasharray="3,3" />`;
      grid += `<text x="${padL - 6}" y="${y + 4}" text-anchor="end" font-size="10" fill="#64748b">${val.toFixed(1)}</text>`;
    }

    const rolloutX = xAt(4);
    let dots = "";
    weeks.forEach((d, i) => {
      const x = xAt(i);
      dots += `<circle cx="${x}" cy="${yAt(d.gw)}" r="3.5" fill="#1e293b"><title>${d.w} General Waste: ${d.gw.toFixed(2)} t/wk</title></circle>`;
      dots += `<circle cx="${x}" cy="${yAt(d.rec)}" r="3.5" fill="#0f766e"><title>${d.w} Recycled: ${d.rec.toFixed(2)} t/wk</title></circle>`;
      dots += `<text x="${x}" y="${H - 8}" text-anchor="middle" font-size="10" fill="#64748b">${d.w}</text>`;
    });

    document.getElementById("chart-trend").innerHTML = `
      <svg viewBox="0 0 ${W} ${H}" width="100%" height="230" role="img" aria-label="12-Week Waste Trend Chart">
        ${grid}
        <line x1="${rolloutX}" y1="${padT}" x2="${rolloutX}" y2="${H - padB}" stroke="#d97706" stroke-width="1.5" stroke-dasharray="4,3" />
        <text x="${rolloutX + 4}" y="${padT + 10}" font-size="9.5" font-weight="700" fill="#b45309">Bins &amp; Toolbox Talks</text>
        <path d="${gwPath}" fill="none" stroke="#1e293b" stroke-width="2.5" />
        <path d="${recPath}" fill="none" stroke="#0f766e" stroke-width="2.5" />
        ${dots}
      </svg>
    `;
  }

  function renderStreamsChart(r) {
    const items = [
      { label: "General Waste", base: r.base_gw, post: r.post_gw, color: "#1e293b" },
      { label: "Clean Cardboard", base: r.base_cb, post: r.post_cb, color: "#1d4ed8" },
      { label: "Clean Paperboard", base: r.base_pb, post: r.post_pb, color: "#ca8a04" },
      { label: "Clean Plastic Film", base: r.base_fl, post: r.post_fl, color: "#15803d" }
    ];
    const maxVal = Math.max(...items.map((i) => Math.max(i.base, i.post)), 0.5) * 1.18;
    const W = 540, H = 230, padL = 122, padR = 54, padT = 16;
    const rowH = 52;
    const barW = W - padL - padR;

    const bars = items.map((item, idx) => {
      const y = padT + idx * rowH;
      const wBase = (item.base / maxVal) * barW;
      const wPost = (item.post / maxVal) * barW;
      return `
        <text x="${padL - 8}" y="${y + 20}" text-anchor="end" font-size="11" font-weight="600" fill="#1e293b">${item.label}</text>
        <rect x="${padL}" y="${y + 2}" width="${wBase.toFixed(1)}" height="14" rx="3" fill="#94a3b8"></rect>
        <text x="${padL + wBase + 5}" y="${y + 13}" font-size="10" fill="#64748b">${item.base.toFixed(2)} t</text>
        <rect x="${padL}" y="${y + 20}" width="${wPost.toFixed(1)}" height="14" rx="3" fill="${item.color}"></rect>
        <text x="${padL + wPost + 5}" y="${y + 31}" font-size="10" font-weight="700" fill="#0f2f28">${item.post.toFixed(2)} t</text>
      `;
    }).join("");

    document.getElementById("chart-streams").innerHTML = `
      <svg viewBox="0 0 ${W} ${H}" width="100%" height="230" role="img" aria-label="Waste Stream Comparison Chart">
        ${bars}
      </svg>
    `;
  }

  // Bind calculator inputs
  const INPUT_MAP = [
    ["in-c-gw", "c_gw"], ["in-c-cb", "c_cb"], ["in-c-fl", "c_fl"], ["in-c-pb", "c_pb"],
    ["in-a-gw", "a_gw"], ["in-a-cb", "a_cb"], ["in-a-fl", "a_fl"], ["in-a-pb", "a_pb"],
    ["in-div-c-cb", "div_c_cb"], ["in-div-c-fl", "div_c_fl"], ["in-div-c-pb", "div_c_pb"],
    ["in-div-a-cb", "div_a_cb"], ["in-div-a-fl", "div_a_fl"], ["in-div-a-pb", "div_a_pb"],
    ["in-rate-gw", "rate_gw"], ["in-rate-cb", "rate_cb"], ["in-rate-fl", "rate_fl"], ["in-rate-pb", "rate_pb"],
    ["in-capex-bins", "capex_bins"], ["in-capex-signs", "capex_signs"], ["in-capex-liners", "capex_liners"], ["in-capex-train", "capex_train"],
    ["in-co2-cb", "co2_cb"], ["in-co2-fl", "co2_fl"], ["in-co2-pb", "co2_pb"]
  ];

  function populateInputs() {
    INPUT_MAP.forEach(([elId, key]) => {
      const el = document.getElementById(elId);
      if (el) {
        el.value = model[key];
        el.classList.remove("input-invalid");
        el.setAttribute("aria-invalid", "false");
      }
    });
  }

  function bindInputs() {
    INPUT_MAP.forEach(([elId, key]) => {
      const el = document.getElementById(elId);
      if (!el) return;
      el.addEventListener("input", () => {
        const val = parseFloat(el.value);
        model[key] = Number.isNaN(val) ? 0 : val;
        saveModel();
        renderDashboard();
      });
      el.addEventListener("change", () => {
        const val = parseFloat(el.value);
        if (Number.isNaN(val) || (NON_NEGATIVE_KEYS.has(key) && val < 0)) {
          model[key] = 0;
          el.value = 0;
          saveModel();
          renderDashboard();
        }
      });
    });

    // Slider scales each area proportionally within its own available general waste (0% to 100%)
    const slider = document.getElementById("input-reduction-slider");
    slider.addEventListener("input", () => {
      const targetPct = Math.min(100, Math.max(0, parseFloat(slider.value) || 0)) / 100;
      const cGw = Math.max(0, model.c_gw);
      const aGw = Math.max(0, model.a_gw);

      // Preserve default stream mix ratios within each area while strictly respecting cGw and aGw caps
      const defCSum = DEFAULT_MODEL.div_c_cb + DEFAULT_MODEL.div_c_fl + DEFAULT_MODEL.div_c_pb;
      const defASum = DEFAULT_MODEL.div_a_cb + DEFAULT_MODEL.div_a_fl + DEFAULT_MODEL.div_a_pb;

      const cTarget = cGw * targetPct;
      const aTarget = aGw * targetPct;

      model.div_c_cb = Number((cTarget * (DEFAULT_MODEL.div_c_cb / defCSum)).toFixed(3));
      model.div_c_fl = Number((cTarget * (DEFAULT_MODEL.div_c_fl / defCSum)).toFixed(3));
      model.div_c_pb = Number(Math.max(0, cTarget - model.div_c_cb - model.div_c_fl).toFixed(3));

      model.div_a_cb = Number((aTarget * (DEFAULT_MODEL.div_a_cb / defASum)).toFixed(3));
      model.div_a_fl = Number((aTarget * (DEFAULT_MODEL.div_a_fl / defASum)).toFixed(3));
      model.div_a_pb = Number(Math.max(0, aTarget - model.div_a_cb - model.div_a_fl).toFixed(3));

      saveModel();
      populateInputs();
      renderDashboard();
    });

    document.getElementById("btn-clamp-dashboard").addEventListener("click", clampModelInputsToPhysicalLimits);
    document.getElementById("btn-clamp-calc").addEventListener("click", clampModelInputsToPhysicalLimits);

    document.getElementById("btn-reset-defaults").addEventListener("click", () => {
      model = Object.assign({}, DEFAULT_MODEL);
      saveModel();
      populateInputs();
      renderDashboard();
    });
  }

  // Accessible Confirmation Modal
  function openConfirmModal(title, message, confirmLabel, onConfirm) {
    const backdrop = document.getElementById("confirm-modal");
    document.getElementById("confirm-modal-title").textContent = title;
    document.getElementById("confirm-modal-body").textContent = message;
    const okBtn = document.getElementById("confirm-modal-ok");
    okBtn.textContent = confirmLabel || "Confirm";
    pendingConfirmCallback = onConfirm;
    backdrop.hidden = false;
    okBtn.focus();
  }

  function closeConfirmModal() {
    document.getElementById("confirm-modal").hidden = true;
    pendingConfirmCallback = null;
  }

  function initConfirmModal() {
    document.getElementById("confirm-modal-cancel").addEventListener("click", closeConfirmModal);
    document.getElementById("confirm-modal-ok").addEventListener("click", () => {
      const cb = pendingConfirmCallback;
      closeConfirmModal();
      if (typeof cb === "function") cb();
    });
    document.getElementById("confirm-modal").addEventListener("click", (e) => {
      if (e.target && e.target.id === "confirm-modal") closeConfirmModal();
    });
    document.addEventListener("keydown", (e) => {
      if (e.key === "Escape" && !document.getElementById("confirm-modal").hidden) {
        closeConfirmModal();
      }
    });
  }

  // Audits — Strict Area/Line Sync, FAIL/MINOR Validation & 5% Severe Threshold
  function syncAuditLineOptions() {
    const areaEl = document.getElementById("audit-area");
    const lineEl = document.getElementById("audit-line");
    const allowed = AREA_LINES[areaEl.value] || [];
    const current = lineEl.value;
    lineEl.innerHTML = allowed.map((l) => `<option value="${escapeHtml(l)}">${escapeHtml(l)}</option>`).join("");
    if (allowed.includes(current)) {
      lineEl.value = current;
    }
  }

  function syncAuditStatusRequirements() {
    const status = document.getElementById("audit-status").value;
    const notesEl = document.getElementById("audit-notes");
    const actionEl = document.getElementById("audit-action");
    const notesLabel = document.getElementById("label-audit-notes");
    const actionLabel = document.getElementById("label-audit-action");

    if (status === "FAIL" || status === "MINOR") {
      notesEl.required = true;
      actionEl.required = true;
      notesLabel.innerHTML = 'Observation / Contamination Detail <span class="req-mark">*</span>';
      actionLabel.innerHTML = 'Immediate Corrective Action <span class="req-mark">*</span>';
      notesEl.placeholder = status === "FAIL"
        ? "Required for FAIL: specify contamination (e.g., food residue / PPE in bin)"
        : "Required for MINOR: specify 1–2 mis-sorted clean items found";
      actionEl.placeholder = status === "FAIL"
        ? "Required for FAIL: e.g., Bag diverted to Black bin & shift briefed"
        : "Required for MINOR: e.g., Removed item & coached operator";
    } else {
      notesEl.required = false;
      actionEl.required = false;
      notesLabel.textContent = "Observation / Contamination Detail";
      actionLabel.textContent = "Immediate Corrective Action";
      notesEl.placeholder = "Optional for PASS (e.g., Clean & dry, boxes flattened)";
      actionEl.placeholder = "Optional for PASS (defaults to None required)";
      notesEl.classList.remove("input-invalid");
      actionEl.classList.remove("input-invalid");
    }
  }

  function showAuditFormError(msg, badFieldIds) {
    const errBox = document.getElementById("audit-form-error");
    const errMsg = document.getElementById("audit-form-error-msg");
    ["audit-date", "audit-area", "audit-line", "audit-auditor", "audit-notes", "audit-action"].forEach((id) => {
      const el = document.getElementById(id);
      if (el) {
        const isBad = Array.isArray(badFieldIds) && badFieldIds.includes(id);
        el.classList.toggle("input-invalid", isBad);
        el.setAttribute("aria-invalid", isBad ? "true" : "false");
      }
    });
    if (msg) {
      errMsg.innerHTML = "<strong>Audit Record Rejected:</strong> " + escapeHtml(msg);
      errBox.hidden = false;
    } else {
      errBox.hidden = true;
    }
  }

  function renderAudits() {
    const filterArea = document.getElementById("filter-area").value;
    const filterStatus = document.getElementById("filter-status").value;

    const total = audits.length;
    const passCount = audits.filter((a) => a.status === "PASS").length;
    const minorCount = audits.filter((a) => a.status === "MINOR").length;
    const failCount = audits.filter((a) => a.status === "FAIL").length;

    const passPct = total > 0 ? (passCount / total) * 100 : 0;
    const failPct = total > 0 ? (failCount / total) * 100 : 0;

    document.getElementById("audit-total").textContent = String(total);

    const passRateEl = document.getElementById("audit-pass-rate");
    const passSubEl = document.getElementById("audit-pass-sub");
    passRateEl.textContent = fmtNum(passPct, 1) + "%";
    passRateEl.classList.remove("positive");
    if (total === 0) {
      passRateEl.style.color = "#526860";
      passSubEl.textContent = "Target: ≥ 90% clean bins";
    } else if (passPct >= 90) {
      passRateEl.style.color = "#0f766e";
      passSubEl.textContent = "Meeting ≥ 90% target";
    } else {
      passRateEl.style.color = "#b45309";
      passSubEl.textContent = "Below ≥ 90% target (coaching required)";
    }

    document.getElementById("audit-minor-count").textContent = String(minorCount);

    // Stated target is strictly < 5% severe fail rate (flag red whenever failPct >= 5%)
    const failRateEl = document.getElementById("audit-fail-rate");
    const failSubEl = document.getElementById("audit-fail-sub");
    failRateEl.textContent = fmtNum(failPct, 1) + "%";
    if (total > 0 && failPct >= 5) {
      failRateEl.style.color = "#b91c1c";
      failSubEl.textContent = "ALERT: ≥ 5% threshold exceeded (Target: < 5%)";
    } else {
      failRateEl.style.color = "#0f766e";
      failSubEl.textContent = "Within < 5% severe fail target";
    }

    const filtered = audits
      .filter((a) => (filterArea === "ALL" || a.area === filterArea) && (filterStatus === "ALL" || a.status === filterStatus))
      .sort((a, b) => (b.date > a.date ? 1 : -1));

    const tbody = document.getElementById("audit-tbody");
    if (filtered.length === 0) {
      tbody.innerHTML = `<tr><td colspan="9" style="text-align:center; color:var(--text-muted); padding:20px;">No audit records match the current filter.</td></tr>`;
      return;
    }

    tbody.innerHTML = filtered.map((a) => {
      const badgeCls = a.status === "PASS" ? "badge-pass" : a.status === "MINOR" ? "badge-minor" : "badge-fail";
      return `<tr>
        <td class="num">${escapeHtml(a.date)}</td>
        <td>${escapeHtml(a.area)}</td>
        <td>${escapeHtml(a.line)}</td>
        <td>${escapeHtml(a.stream)}</td>
        <td><span class="badge ${badgeCls}">${escapeHtml(a.status)}</span></td>
        <td>${escapeHtml(a.notes)}</td>
        <td>${escapeHtml(a.action)}</td>
        <td>${escapeHtml(a.auditor)}</td>
        <td class="no-print"><button class="btn btn-outline btn-sm" data-del-audit="${a.id}" type="button">Delete</button></td>
      </tr>`;
    }).join("");

    tbody.querySelectorAll("[data-del-audit]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const id = Number(btn.getAttribute("data-del-audit"));
        const target = audits.find((x) => x.id === id);
        const desc = target ? `${target.date} — ${target.line} (${target.stream}, ${target.status})` : "this audit record";
        openConfirmModal(
          "Delete Audit Record?",
          `Are you sure you want to delete ${desc}? This action cannot be undone.`,
          "Confirm Delete",
          () => {
            audits = audits.filter((x) => x.id !== id);
            saveAudits();
            renderAudits();
          }
        );
      });
    });
  }

  function escapeHtml(str) {
    return String(str || "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  function bindAudits() {
    const today = new Date().toISOString().slice(0, 10);
    document.getElementById("audit-date").value = today;

    syncAuditLineOptions();
    syncAuditStatusRequirements();

    document.getElementById("audit-area").addEventListener("change", () => {
      syncAuditLineOptions();
      showAuditFormError(null, []);
    });

    document.getElementById("audit-status").addEventListener("change", () => {
      syncAuditStatusRequirements();
      showAuditFormError(null, []);
    });

    document.getElementById("audit-form").addEventListener("submit", (e) => {
      e.preventDefault();
      const date = document.getElementById("audit-date").value.trim();
      const area = document.getElementById("audit-area").value;
      const line = document.getElementById("audit-line").value;
      const stream = document.getElementById("audit-stream").value;
      const status = document.getElementById("audit-status").value;
      const auditor = document.getElementById("audit-auditor").value.trim();
      const rawNotes = document.getElementById("audit-notes").value.trim();
      const rawAction = document.getElementById("audit-action").value.trim();

      const badFields = [];
      const errors = [];

      if (!date || !/^\d{4}-\d{2}-\d{2}$/.test(date)) {
        badFields.push("audit-date");
        errors.push("Please enter a valid audit date.");
      }

      const allowedLines = AREA_LINES[area] || [];
      if (!allowedLines.includes(line)) {
        badFields.push("audit-area", "audit-line");
        errors.push(`Production line "${line}" does not belong to area "${area}".`);
      }

      if (!auditor || auditor.length < 2) {
        badFields.push("audit-auditor");
        errors.push("Please enter the auditor or supervisor name.");
      }

      if (status === "FAIL" || status === "MINOR") {
        if (!rawNotes || rawNotes.length < 5 || NON_ACTION_PATTERNS.test(rawNotes)) {
          badFields.push("audit-notes");
          errors.push(`A specific contamination observation (at least 5 characters) is required when inspection result is ${status}.`);
        }
        if (!rawAction || rawAction.length < 5 || NON_ACTION_PATTERNS.test(rawAction)) {
          badFields.push("audit-action");
          errors.push(`A real immediate corrective action is required when inspection result is ${status} ("None required" is not valid).`);
        }
      }

      if (errors.length > 0) {
        showAuditFormError(errors.join(" "), badFields);
        return;
      }

      showAuditFormError(null, []);

      const entry = {
        id: Date.now(),
        date,
        area,
        line,
        stream,
        status,
        auditor,
        notes: rawNotes || "Checked per SOP-ENV-014 — clean & dry",
        action: status === "PASS" ? (rawAction || "None required") : rawAction
      };

      audits.push(entry);
      saveAudits();
      document.getElementById("audit-notes").value = "";
      document.getElementById("audit-action").value = "";
      renderAudits();
    });

    document.getElementById("filter-area").addEventListener("change", renderAudits);
    document.getElementById("filter-status").addEventListener("change", renderAudits);

    document.getElementById("btn-reset-audit").addEventListener("click", () => {
      openConfirmModal(
        "Restore Sample 8-Week Audit Log?",
        "This will replace your current audit records in this browser with the 12-record illustrative sample dataset. Do you want to continue?",
        "Confirm Restore",
        () => {
          audits = DEFAULT_AUDITS.map((a) => Object.assign({}, a));
          saveAudits();
          showAuditFormError(null, []);
          renderAudits();
        }
      );
    });

    document.getElementById("btn-export-audit").addEventListener("click", () => {
      const headers = ["Date", "Area", "Line", "Bin Stream", "Result", "Observation", "Corrective Action", "Auditor"];
      const lines = [headers.join(",")].concat(
        audits.map((a) =>
          [a.date, a.area, a.line, a.stream, a.status, a.notes, a.action, a.auditor]
            .map((v) => '"' + String(v || "").replace(/"/g, '""') + '"')
            .join(",")
        )
      );
      downloadCsv("weekly_contamination_audit_log.csv", lines.join("\n"));
    });
  }

  function downloadCsv(filename, csvText) {
    const blob = new Blob([csvText], { type: "text/csv;charset=utf-8;" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = filename;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
  }

  // Interactive Sorting Checker
  function initSortingChecker() {
    const chipsEl = document.getElementById("checker-chips");
    const resultEl = document.getElementById("checker-result");

    chipsEl.innerHTML = SORTING_ITEMS.map(
      (s, i) => `<button class="chip${i === 0 ? " active" : ""}" data-sort-idx="${i}" type="button">${escapeHtml(s.item)}</button>`
    ).join("");

    function showIdx(idx) {
      const s = SORTING_ITEMS[idx];
      chipsEl.querySelectorAll(".chip").forEach((c, i) => c.classList.toggle("active", i === idx));
      resultEl.innerHTML = `
        <div style="display:flex; flex-wrap:wrap; align-items:center; gap:10px; margin-bottom:6px;">
          <strong>Correct Bin:</strong>
          <span class="badge ${s.badge}">${escapeHtml(s.bin)}</span>
        </div>
        <div style="color:var(--text-muted);">${escapeHtml(s.reason)}</div>
      `;
    }

    chipsEl.querySelectorAll(".chip").forEach((btn) => {
      btn.addEventListener("click", () => showIdx(Number(btn.getAttribute("data-sort-idx"))));
    });
    showIdx(0);
  }

  // Tabs & global actions
  function initNavigation() {
    const tabs = document.querySelectorAll(".tab-btn");
    function activate(tabName) {
      tabs.forEach((b) => b.classList.toggle("active", b.getAttribute("data-tab") === tabName));
      document.querySelectorAll(".tab-panel").forEach((p) => p.classList.toggle("active", p.id === "tab-" + tabName));
    }
    tabs.forEach((b) => b.addEventListener("click", () => activate(b.getAttribute("data-tab"))));
    document.getElementById("btn-go-calc").addEventListener("click", () => activate("calculator"));
    document.getElementById("btn-print").addEventListener("click", () => window.print());
    document.getElementById("btn-export-summary").addEventListener("click", () => {
      const r = computeMetrics(model);
      const rows = [
        ["Category", "Metric", "Value", "Verification / Basis"],
        ["ACTUAL OUTCOME (FIXED)", "General Waste Packaging Reduction (%)", "~18%", "Self-reported workplace outcome within 2 months (fixed)"],
        ["MODELLED ESTIMATE", "Modelled General Waste Reduction (%)", (r.div_total > 0 ? "-" : "") + fmtNum(r.gw_reduction_pct, 1) + "%", "Mass-balanced scenario output from editable inputs"],
        ["MODELLED ESTIMATE", "Effective General Waste Diverted (t/month)", fmtNum(r.div_total, 2), "Capped by available general waste in each production area"],
        ["MODELLED ESTIMATE", "Effective General Waste Diverted (t/year)", fmtNum(r.div_total * 12, 2), "Modelled annualised diversion"],
        ["MODELLED ESTIMATE", "Total Packaging Mass Before vs After (t/month)", fmtNum(r.total_pkg, 2) + " -> " + fmtNum(r.post_gw + r.post_recycled, 2), "Strict conservation of mass check"],
        ["MODELLED ESTIMATE", "Baseline Packaging Recycling Rate (%)", fmtNum(r.base_recycle_rate, 1) + "%", "Hypothetical scenario baseline"],
        ["MODELLED ESTIMATE", "Post-Implementation Recycling Rate (%)", fmtNum(r.post_recycle_rate, 1) + "%", "Bounded in [0%, 100%]"],
        ["MODELLED ESTIMATE", "Monthly Net Cost Savings (GBP)", fmtNum(r.savings_mo, 2), "Hypothetical commercial rates (above £130.75/t Apr 2026 UK Landfill Tax floor)"],
        ["MODELLED ESTIMATE", "Annualised Net Cost Savings (GBP)", fmtNum(r.savings_yr, 2), "Hypothetical scenario estimate — replace with site supplier quotes"],
        ["MODELLED ESTIMATE", "One-Off Setup Capex (GBP)", fmtNum(r.total_capex, 2), "Hypothetical bins, signage, liners & briefing cost"],
        ["MODELLED ESTIMATE", "Simple Payback Period (months)", Number.isFinite(r.payback_mo) ? fmtNum(r.payback_mo, 2) : "N/A", "Modelled capex / monthly net savings"],
        ["MODELLED ESTIMATE", "Year-1 Net Benefit (GBP)", fmtNum(r.yr1_net, 2), fmtNum(r.yr1_roi_pct, 1) + "% modelled Year-1 ROI"],
        ["MODELLED ESTIMATE", "3-Year Cumulative Net Benefit (GBP)", fmtNum(r.savings_yr * 3 - r.total_capex, 2), "Modelled 3-year net benefit"],
        ["MODELLED ESTIMATE", "Lifecycle Carbon Avoided (tCO2e/year)", fmtNum(r.co2_yr, 2), "Hypothetical lifecycle avoided-emissions scenario (reported outside Scope 3 Cat 5 per GHG Protocol; enter UK DESNZ 2026 factors for inventory reporting)"]
      ];
      const csv = rows.map((row) => row.map((v) => '"' + String(v).replace(/"/g, '""') + '"').join(",")).join("\n");
      downloadCsv("packaging_waste_sustainability_summary.csv", csv);
    });
  }

  // Boot
  initConfirmModal();
  populateInputs();
  bindInputs();
  bindAudits();
  initSortingChecker();
  initNavigation();
  renderDashboard();
  renderAudits();
})();
