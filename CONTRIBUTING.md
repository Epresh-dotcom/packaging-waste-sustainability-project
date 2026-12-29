# Contributing & Adapting This Project

Contributions, UK commercial waste rate updates, and adaptations for other food manufacturing sites are welcome.

## Adapting for Your Own Manufacturing Site
1. **Update financial & tonnage inputs** in either:
   - `model/packaging_waste_cost_model.xlsx` (all blue-shaded cells on `Dashboard & Assumptions` and `Capex & ROI`), or
   - `tracker/index.html` → **UK Benchmark & ROI Calculator** tab.
2. **Confirm bin colour coding** in `docs/02-waste-segregation-sop.md` and `docs/03-toolbox-talk-guide.md` so bin colours do not conflict with local allergen or food-safety utensil colour codes.
3. **Regenerate the Excel model** (optional, Windows PowerShell 5.1+) if you change default benchmark inputs in `model/generate_workbook.ps1`:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\model\generate_workbook.ps1
   ```

## Submitting Improvements
- Keep figures synchronised across `data/benchmark_metrics.json`, `model/generate_workbook.ps1`, `tracker/app.js`, `docs/01-executive-case-study.md`, and `README.md`.
- Open a pull request with a clear summary of your update and source for any updated UK DESNZ/DEFRA or commercial gate-fee benchmarks.
