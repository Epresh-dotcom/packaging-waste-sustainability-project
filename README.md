# Packaging Waste Segregation & Recycling Improvement Project

![Domain](https://img.shields.io/badge/Sector-UK%20Food%20Manufacturing-0f766e)
![Impact](https://img.shields.io/badge/General%20Waste-18.0%25%20Reduction-15803d)
![Payback](https://img.shields.io/badge/Payback-3.48%20Months%20%28244.4%25%20Yr1%20ROI%29-1d4ed8)
![Compliance](https://img.shields.io/badge/Governance-SOP--ENV--014%20%26%20Weekly%20Audit-1e293b)
![License](https://img.shields.io/badge/License-MIT-64748b)

**End-of-line packaging waste segregation & recycling optimisation across Chilled Ready-to-Eat (RTE) Meal Lines and Ambient Product Lines (Sauces, Chutneys & Marinades).**

> **Live Interactive Dashboard:** [Launch the Packaging Waste & ROI Tracker on GitHub Pages](https://epresh-dotcom.github.io/packaging-waste-sustainability-project/)

---

## Executive Summary

Prior to this initiative, significant volumes of clean, recyclable **cardboard, LDPE plastic film, and paperboard** from both the chilled ready-to-eat meal lines and ambient sauce, chutney, and marinade lines were being disposed of in general waste.

By collaborating with **Production** and **Cleaning/Hygiene** teams to introduce clearer **colour-coded end-of-line bins**, update the waste management procedure (**`SOP-ENV-014`**), deliver short **10-minute shift toolbox talks**, and institute a **weekly recycling-bin contamination check**, the project delivered an **~18.0% reduction in packaging waste sent to general waste within two months**. The controls were permanently embedded into site Standard Operating Procedures and sustained through routine compliance checks.

> **Benchmark Transparency:** The core operational outcome (**~18.0% general waste packaging reduction within 2 months**, cross-functional scope, SOP integration, and weekly contamination checks) reflects the real-world project. Tonnages, UK commercial gate fees/rebates (£/tonne), setup costs, and lifecycle CO₂e factors are **illustrative UK food-manufacturing benchmarks calibrated to that 18.0% reduction** and are synchronised across every document, spreadsheet formula, JSON/CSV dataset, and the interactive web calculator (where all inputs can be edited live).

---

## Synchronised Impact Summary (UK Benchmark Model)

| KPI / Metric | Baseline (Before) | Post-Implementation (Month 2+) | Net Change / Impact |
| --- | ---: | ---: | ---: |
| **Packaging Sent to General Waste** | 14.00 t/mo (168.00 t/yr) | 11.48 t/mo (137.76 t/yr) | **-18.0%** (-2.52 t/mo \| -30.24 t/yr) |
| **Segregated Recyclable Packaging** | 11.00 t/mo (132.00 t/yr) | 13.52 t/mo (162.24 t/yr) | **+22.9%** (+2.52 t/mo \| +30.24 t/yr) |
| **Site Packaging Recycling Rate** | 44.00% | 54.08% | **+10.08 percentage points** |
| **Packaging Waste Disposal Spend** | £2,452.50/mo (£29,430.00/yr) | £2,027.70/mo (£24,332.40/yr) | **-£424.80/mo (-£5,097.60/yr \| -17.32%)** |
| **One-Off Implementation Capex** | — | £1,480.00 | Bins (£975), signs (£225), liners (£120), talks (£160) |
| **Simple Payback & Year-1 ROI** | — | **3.48 months** (~3.5 mo) | **£3,617.60 Year-1 net (244.43% ROI)** |
| **3-Year Cumulative Net Benefit** | — | **£13,812.80** | 3 years recurring savings minus setup capex |
| **Estimated Lifecycle Carbon Saved** | — | **27.50 tCO₂e/year** | Cardboard (12.24), Film (9.50), Paperboard (5.76) |
| **Weekly Bin Contamination Audits** | 75.0% PASS (12 rollout checks) | **100.0% PASS** (Month 2, last 6 checks) | Severe fail rate reduced from 8.3% rollout avg to **0.0%** |

### Breakdown by Production Area

| Production Area | Total Packaging | Baseline General Waste | Post General Waste | Diverted | General Waste Cut | New Recycling Rate |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| **Chilled RTE Meal Lines** (`Lines 1–3`) | 15.00 t/mo | 8.50 t/mo | 7.03 t/mo | +1.47 t/mo | **-17.3%** | 53.1% |
| **Ambient Lines** (`Sauces, Chutneys & Marinades`) | 10.00 t/mo | 5.50 t/mo | 4.45 t/mo | +1.05 t/mo | **-19.1%** | 55.5% |
| **Combined Site Total** | **25.00 t/mo** | **14.00 t/mo** | **11.48 t/mo** | **+2.52 t/mo** | **-18.0%** | **54.1%** |

---

## Repository Structure

```text
packaging-waste-sustainability-project/
├── README.md                                  # Project overview, synchronised KPIs & GitHub publishing guide
├── LICENSE                                    # MIT License
├── CONTRIBUTING.md                            # Guide for adapting benchmarks & SOP to other sites
├── .gitignore                                 # Ignores OS/IDE junk & Excel temporary lock files
├── .github/
│   └── workflows/
│       └── pages.yml                          # GitHub Actions workflow to publish tracker/ to GitHub Pages
├── data/
│   ├── benchmark_metrics.json                 # Single-source-of-truth JSON metrics matching all deliverables
│   └── weekly_contamination_audit.csv         # 12-check rollout & Month-2 contamination audit dataset
├── docs/
│   ├── 01-executive-case-study.md             # Executive case study, methodology, ROI, carbon & STAR/CV pack
│   ├── 02-waste-segregation-sop.md            # Controlled Standard Operating Procedure (SOP-ENV-014)
│   ├── 03-toolbox-talk-guide.md               # 10-minute Production & Cleaning toolbox talk, visual guide & sign-off
│   └── 04-weekly-audit-checklist-printable.md # 1-page shop-floor clipboard checklist
├── model/
│   ├── packaging_waste_cost_model.xlsx        # Dynamic 4-tab Excel cost-savings, KPI & audit workbook
│   └── generate_workbook.ps1                  # Zero-dependency PowerShell/.NET OOXML generator
└── tracker/
    ├── index.html                             # Zero-install interactive web dashboard, ROI calculator & audit log
    ├── styles.css                             # Responsive dashboard & print stylesheet
    └── app.js                                 # Live calculation engine, SVG charts, localStorage & CSV export
```

---

## Quick Start

### 1. Interactive Web Tracker (Local or GitHub Pages)
Open `tracker/index.html` directly in any browser (no build step or server required):
- **Executive Dashboard:** Live KPI cards, 12-week Baseline-to-Month-2 trend SVG chart, stream comparison chart, and Chilled vs. Ambient tables.
- **UK Benchmark & ROI Calculator:** Adjust monthly tonnages, UK £/tonne gate fees/rebates, setup capex, or drag the reduction % slider — all KPIs and charts recalculate live and persist locally.
- **Weekly Contamination Audit:** Log weekly checks per `SOP-ENV-014`, filter by area/result, and export audit logs to CSV.
- **End-of-Line Sorting & SOP Guide:** Visual 4-bin sorting station plus an interactive item-by-item sorting checker for shift briefings.

### 2. Excel Cost-Savings & Audit Workbook
Open `model/packaging_waste_cost_model.xlsx` in Microsoft Excel or LibreOffice Calc:
- Edit any **blue-shaded cell** on `Dashboard & Assumptions` or `Capex & ROI` to plug in your actual site tonnages and waste contractor rates.
- Every KPI, 12-week trend row, recycling rate, payback period, and `COUNTIF` contamination compliance metric recalculates automatically.

### 3. Operational Documents
- Management review / portfolio / interview prep → [`docs/01-executive-case-study.md`](docs/01-executive-case-study.md)
- Site waste control procedure → [`docs/02-waste-segregation-sop.md`](docs/02-waste-segregation-sop.md)
- Shift briefings & signage → [`docs/03-toolbox-talk-guide.md`](docs/03-toolbox-talk-guide.md)
- Weekly shop-floor clipboard sheet → [`docs/04-weekly-audit-checklist-printable.md`](docs/04-weekly-audit-checklist-printable.md)

---

## Publishing to GitHub (Including Live Web Tracker on GitHub Pages)

This repository is pre-configured for GitHub and includes `.github/workflows/pages.yml` to host the interactive tracker automatically on GitHub Pages.

### Option A — Upload via GitHub Web UI or GitHub Desktop (No Git CLI Needed)
1. Create a new repository on GitHub (e.g., `packaging-waste-sustainability-project`, public or private, without initialising a duplicate README).
2. Click **Add file → Upload files** (or drag the folder into **GitHub Desktop**) and upload all files/folders from this directory (`README.md`, `LICENSE`, `CONTRIBUTING.md`, `.gitignore`, `.github/`, `data/`, `docs/`, `model/`, `tracker/`).
3. Commit directly to the `main` branch.

### Option B — Push via Git CLI
```bash
git init -b main
git add .
git commit -m "Initial release: Packaging waste segregation sustainability project"
git remote add origin https://github.com/Epresh-dotcom/packaging-waste-sustainability-project.git
git push -u origin main
```

### Enable the Live Interactive Dashboard (GitHub Pages)
1. In your GitHub repository, go to **Settings → Pages**.
2. Under **Build and deployment → Source**, select **GitHub Actions**.
3. The included workflow (`.github/workflows/pages.yml`) automatically publishes `tracker/` to `https://epresh-dotcom.github.io/packaging-waste-sustainability-project/`.
