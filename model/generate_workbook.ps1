# Generates packaging_waste_cost_model.xlsx using native .NET OOXML (zero external dependencies)
$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$outPath = Join-Path $scriptDir "packaging_waste_cost_model.xlsx"

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Escape-Xml([string]$s) {
    if ($null -eq $s) { return "" }
    return $s.Replace("&", "&amp;").Replace("<", "&lt;").Replace(">", "&gt;").Replace('"', "&quot;").Replace("'", "&apos;")
}

function Col-Letter([int]$col) {
    $name = ""
    while ($col -gt 0) {
        $m = ($col - 1) % 26
        $name = [char](65 + $m) + $name
        $col = [math]::Floor(($col - $m) / 26)
    }
    return $name
}

function Make-Cell {
    param(
        [int]$Row,
        [int]$Col,
        $Value,
        [int]$Style = 0,
        [string]$Formula = $null
    )
    $ref = "$(Col-Letter $Col)$Row"
    if ($Formula) {
        $f = Escape-Xml $Formula
        return "<c r=`"$ref`" s=`"$Style`"><f>$f</f></c>"
    }
    if ($null -eq $Value -or $Value -eq "") {
        return "<c r=`"$ref`" s=`"$Style`"/>"
    }
    if ($Value -is [int] -or $Value -is [double] -or $Value -is [decimal]) {
        $numStr = [System.Convert]::ToString($Value, [System.Globalization.CultureInfo]::InvariantCulture)
        return "<c r=`"$ref`" s=`"$Style`"><v>$numStr</v></c>"
    }
    $txt = Escape-Xml ([string]$Value)
    return "<c r=`"$ref`" s=`"$Style`" t=`"inlineStr`"><is><t>$txt</t></is></c>"
}

function Build-SheetXml {
    param(
        [hashtable]$RowsMap,
        [double[]]$ColWidths,
        [string[]]$Merges = @(),
        [string]$FreezeRef = $null
    )
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    [void]$sb.Append('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">')
    if ($FreezeRef) {
        $colMatch = [regex]::Match($FreezeRef, '^([A-Z]+)(\d+)$')
        $freezeRow = [int]$colMatch.Groups[2].Value - 1
        [void]$sb.Append("<sheetViews><sheetView workbookViewId=`"0`"><pane ySplit=`"$freezeRow`" topLeftCell=`"$FreezeRef`" activePane=`"bottomLeft`" state=`"frozen`"/></sheetView></sheetViews>")
    } else {
        [void]$sb.Append('<sheetViews><sheetView workbookViewId="0"/></sheetViews>')
    }
    [void]$sb.Append('<sheetFormatPr defaultRowHeight="19"/>')
    if ($ColWidths -and $ColWidths.Count -gt 0) {
        [void]$sb.Append('<cols>')
        for ($i = 0; $i -lt $ColWidths.Count; $i++) {
            $idx = $i + 1
            $w = [System.Convert]::ToString($ColWidths[$i], [System.Globalization.CultureInfo]::InvariantCulture)
            [void]$sb.Append("<col min=`"$idx`" max=`"$idx`" width=`"$w`" customWidth=`"1`"/>")
        }
        [void]$sb.Append('</cols>')
    }
    [void]$sb.Append('<sheetData>')
    $sortedRows = $RowsMap.Keys | Sort-Object
    foreach ($r in $sortedRows) {
        $rowInfo = $RowsMap[$r]
        $htAttr = ""
        if ($rowInfo.Height) {
            $hStr = [System.Convert]::ToString($rowInfo.Height, [System.Globalization.CultureInfo]::InvariantCulture)
            $htAttr = " ht=`"$hStr`" customHeight=`"1`""
        }
        [void]$sb.Append("<row r=`"$r`"$htAttr>")
        $sortedCols = $rowInfo.Cells.Keys | Sort-Object
        foreach ($c in $sortedCols) {
            [void]$sb.Append($rowInfo.Cells[$c])
        }
        [void]$sb.Append('</row>')
    }
    [void]$sb.Append('</sheetData>')
    if ($Merges -and $Merges.Count -gt 0) {
        [void]$sb.Append("<mergeCells count=`"$($Merges.Count)`">")
        foreach ($m in $Merges) {
            [void]$sb.Append("<mergeCell ref=`"$m`"/>")
        }
        [void]$sb.Append('</mergeCells>')
    }
    [void]$sb.Append('</worksheet>')
    return $sb.ToString()
}

function Set-Cell {
    param([hashtable]$Map, [int]$R, [int]$C, $Val = $null, [int]$S = 0, [string]$F = $null, [double]$H = 0)
    if (-not $Map.ContainsKey($R)) {
        $Map[$R] = @{ Cells = @{}; Height = $null }
    }
    if ($H -gt 0) { $Map[$R].Height = $H }
    $Map[$R].Cells[$C] = Make-Cell -Row $R -Col $C -Value $Val -Style $S -Formula $F
}

# Style indices (see styles.xml below):
# 0: Default text
# 1: Title banner (White bold 14pt on Dark Forest #102A22)
# 2: Subtitle banner (Light mint italic 10pt on #184237)
# 3: Section header (Bold 10pt Dark Teal on #E6F4F1)
# 4: Table header (White bold 10pt on #0F766E)
# 5: Editable Input - Number 0.00 (Blue text on #EFF6FF)
# 6: Editable Input - Currency £#,##0 (Blue text on #EFF6FF)
# 7: Editable Input - Integer #,##0 (Blue text on #EFF6FF)
# 8: Regular Number 0.00
# 9: Regular Currency £#,##0.00
# 10: Regular Percent 0.0%
# 11: Total Row Text (Bold on #E8F3F0)
# 12: Total Row Number 0.00 (Bold on #E8F3F0)
# 13: Total Row Currency £#,##0.00 (Bold on #E8F3F0)
# 14: Total Row Percent 0.0% (Bold on #E8F3F0)
# 15: Positive KPI Highlight Percent 0.0% (Bold Dark Green on #DCFCE7)
# 16: Positive KPI Highlight Currency £#,##0.00 (Bold Dark Green on #DCFCE7)
# 17: Positive KPI Highlight Number 0.00 (Bold Dark Green on #DCFCE7)
# 18: Audit PASS (Green bold on #DCFCE7)
# 19: Audit MINOR (Amber bold on #FEF3C7)
# 20: Audit FAIL (Red bold on #FEE2E2)
# 21: Bold Label
# 22: Muted Note (Italic dark grey)
# 23: Integer Regular #,##0

# ---------------- SHEET 1: Dashboard & Assumptions ----------------
$s1 = @{}
Set-Cell $s1 1 1 "PACKAGING WASTE SEGREGATION & RECYCLING — UK BENCHMARK COST-SAVINGS MODEL" 1 $null 28
for ($c=2; $c -le 7; $c++) { Set-Cell $s1 1 $c $null 1 }
Set-Cell $s1 2 1 "Actual Result: ~18% general waste packaging cut in 2 months | Financial, tonnage & carbon outputs below are HYPOTHETICAL MODELLED SCENARIOS (Mass-Balanced)" 2 $null 20
for ($c=2; $c -le 7; $c++) { Set-Cell $s1 2 $c $null 2 }

Set-Cell $s1 4 1 "1. EXECUTIVE KPI SUMMARY — FIXED ACTUAL SITE OUTCOME (ROW 6) VS. DYNAMIC MODELLED ESTIMATES (ROWS 7–12)" 3 $null 22
for ($c=2; $c -le 7; $c++) { Set-Cell $s1 4 $c $null 3 }

$h1 = @("Key Performance Metric", "Modelled Base", "Modelled Post (Mo 2+)", "Monthly / Pt Shift", "Annualised Impact", "Data Type & Benchmark Basis", "")
for ($i=0; $i -lt 7; $i++) { Set-Cell $s1 5 ($i+1) $h1[$i] 4 $null 22 }

# Row 6: FIXED ACTUAL OUTCOME (STATIC — NEVER CHANGES WITH MODEL INPUTS)
Set-Cell $s1 6 1 "ACTUAL SITE OUTCOME (FIXED — NOT MODELLED)" 18
Set-Cell $s1 6 2 "—" 18
Set-Cell $s1 6 3 "2 Months" 18
Set-Cell $s1 6 4 (-0.18) 15
Set-Cell $s1 6 5 "Sustained via SOP" 18
Set-Cell $s1 6 6 "FIXED ACTUAL RESULT: ~18% packaging general waste cut in 2 months (unaffected by inputs below)" 18
Set-Cell $s1 6 7 $null 18

# Row 7: Modelled General Waste (Dynamic & Mass-Balanced)
Set-Cell $s1 7 1 "Modelled General Waste Reduction (t/mo) [MODELLED]" 21
Set-Cell $s1 7 2 $null 8 "B24"
Set-Cell $s1 7 3 $null 8 "C24"
Set-Cell $s1 7 4 $null 15 "IF(B7>0,(C7-B7)/B7,0)"
Set-Cell $s1 7 5 $null 17 "(C7-B7)*12"
Set-Cell $s1 7 6 "MODELLED ESTIMATE (MASS-BALANCED): Capped by available area general waste" 22
Set-Cell $s1 7 7 $null 22

# Row 8: Recycled
Set-Cell $s1 8 1 "Segregated Recyclables (t/mo) [MODELLED ESTIMATE]" 21
Set-Cell $s1 8 2 $null 8 "SUM(B25:B27)"
Set-Cell $s1 8 3 $null 8 "SUM(C25:C27)"
Set-Cell $s1 8 4 $null 17 "C8-B8"
Set-Cell $s1 8 5 $null 17 "(C8-B8)*12"
Set-Cell $s1 8 6 "MODELLED ESTIMATE: Clean cardboard, LDPE film & paperboard" 22
Set-Cell $s1 8 7 $null 22

# Row 9: Recycling Rate
Set-Cell $s1 9 1 "Packaging Recycling Rate (%) [MODELLED ESTIMATE]" 21
Set-Cell $s1 9 2 $null 10 "IF(B28>0,B8/B28,0)"
Set-Cell $s1 9 3 $null 15 "IF(C28>0,C8/C28,0)"
Set-Cell $s1 9 4 $null 15 "C9-B9"
Set-Cell $s1 9 5 $null 10 "C9"
Set-Cell $s1 9 6 "MODELLED ESTIMATE: Bounded in [0%, 100%] via conservation of mass" 22
Set-Cell $s1 9 7 $null 22

# Row 10: Spend & Savings
Set-Cell $s1 10 1 "Disposal Spend & Savings (£) [MODELLED ESTIMATE]" 21
Set-Cell $s1 10 2 $null 9 "F28"
Set-Cell $s1 10 3 $null 9 "G28"
Set-Cell $s1 10 4 $null 16 "B10-C10"
Set-Cell $s1 10 5 $null 16 "D10*12"
Set-Cell $s1 10 6 "MODELLED ESTIMATE: £424.80/mo | £5,097.60/yr (hypothetical commercial rates)" 22
Set-Cell $s1 10 7 $null 22

# Row 11: Capex & Payback
Set-Cell $s1 11 1 "Capex / Payback (mo) / Yr-1 ROI [MODELLED ESTIMATE]" 21
Set-Cell $s1 11 2 $null 9 "'Capex & ROI'!D9"
Set-Cell $s1 11 3 $null 17 "IF(D10>0,B11/D10,0)"
Set-Cell $s1 11 4 $null 16 "E10-B11"
Set-Cell $s1 11 5 $null 15 "IF(B11>0,(E10-B11)/B11,0)"
Set-Cell $s1 11 6 "MODELLED ESTIMATE: 3.48 mo payback | £3,617.60 Yr1 net | 244.4% ROI" 22
Set-Cell $s1 11 7 $null 22

# Row 12: Carbon
Set-Cell $s1 12 1 "Lifecycle Carbon Saved (tCO2e/yr) [MODELLED ESTIMATE]" 21
Set-Cell $s1 12 2 0 8
Set-Cell $s1 12 3 $null 17 "E35"
Set-Cell $s1 12 4 $null 17 "E35/12"
Set-Cell $s1 12 5 $null 17 "E35"
Set-Cell $s1 12 6 "MODELLED ESTIMATE: 27.50 tCO2e/yr (hypothetical lifecycle scenario; separate from Scope 3)" 22
Set-Cell $s1 12 7 $null 22

# Section 2: Editable Inputs (shifted down 1 row: rows 14..20)
Set-Cell $s1 14 1 "2. EDITABLE SITE & UK BENCHMARK INPUTS (BLUE CELLS)" 3 $null 22
for ($c=2; $c -le 7; $c++) { Set-Cell $s1 14 $c $null 3 }

$h2 = @("Waste Stream & Bin Colour", "Chilled Base (t/mo)", "Ambient Base (t/mo)", "Chilled Diverted (+t/mo)", "Ambient Diverted (+t/mo)", "UK Rate (£/t)", "Benchmark Basis (Editable)")
for ($i=0; $i -lt 7; $i++) { Set-Cell $s1 15 ($i+1) $h2[$i] 4 $null 22 }

Set-Cell $s1 16 1 "General Waste (Black Bin)" 21
Set-Cell $s1 16 2 8.50 5
Set-Cell $s1 16 3 5.50 5
Set-Cell $s1 16 4 $null 8 "-MIN(MAX(0,B16),MAX(0,D17)+MAX(0,D18)+MAX(0,D19))"
Set-Cell $s1 16 5 $null 8 "-MIN(MAX(0,C16),MAX(0,E17)+MAX(0,E18)+MAX(0,E19))"
Set-Cell $s1 16 6 175 6
Set-Cell $s1 16 7 "HYPOTHETICAL ASSUMPTION: All-in commercial rate above £130.75/t Apr 2026 UK Landfill Tax" 22

Set-Cell $s1 17 1 "Clean Cardboard (Blue Bin)" 21
Set-Cell $s1 17 2 3.50 5
Set-Cell $s1 17 3 3.00 5
Set-Cell $s1 17 4 0.65 5
Set-Cell $s1 17 5 0.55 5
Set-Cell $s1 17 6 -20 6
Set-Cell $s1 17 7 "HYPOTHETICAL ASSUMPTION: Net commercial rebate (-£20/t) after haulage/handling" 22

Set-Cell $s1 18 1 "Clean Plastic Film — LDPE (Green Bin)" 21
Set-Cell $s1 18 2 1.20 5
Set-Cell $s1 18 3 0.80 5
Set-Cell $s1 18 4 0.42 5
Set-Cell $s1 18 5 0.30 5
Set-Cell $s1 18 6 35 6
Set-Cell $s1 18 7 "HYPOTHETICAL ASSUMPTION: Segregated clean LDPE collection/processing charge" 22

Set-Cell $s1 19 1 "Clean Paperboard (Yellow Bin)" 21
Set-Cell $s1 19 2 1.80 5
Set-Cell $s1 19 3 0.70 5
Set-Cell $s1 19 4 0.40 5
Set-Cell $s1 19 5 0.20 5
Set-Cell $s1 19 6 25 6
Set-Cell $s1 19 7 "HYPOTHETICAL ASSUMPTION: Segregated clean paperboard collection/processing charge" 22

Set-Cell $s1 20 1 "Total Site Packaging Waste" 11
Set-Cell $s1 20 2 $null 12 "SUM(B16:B19)"
Set-Cell $s1 20 3 $null 12 "SUM(C16:C19)"
Set-Cell $s1 20 4 $null 12 "SUM(D16:D19)"
Set-Cell $s1 20 5 $null 12 "SUM(E16:E19)"
Set-Cell $s1 20 6 "—" 11
Set-Cell $s1 20 7 $null 11 'IF(OR((MAX(0,D17)+MAX(0,D18)+MAX(0,D19))>MAX(0,B16),(MAX(0,E17)+MAX(0,E18)+MAX(0,E19))>MAX(0,C16)),"ALERT: Excess diversion capped to available General Waste in Section 3","Mass-balance OK: Diverted tonnes within available General Waste")'

# Section 3: Stream Comparison (rows 22..28) — STRICT PER-AREA MASS BALANCE
Set-Cell $s1 22 1 "3. STREAM VOLUME & MONTHLY COST COMPARISON (MASS-BALANCED & AUTO-CALCULATED)" 3 $null 22
for ($c=2; $c -le 7; $c++) { Set-Cell $s1 22 $c $null 3 }

$h3 = @("Waste Stream", "Baseline (t/mo)", "Post-Project (t/mo)", "Effective Shift (t/mo)", "UK Rate (£/t)", "Baseline Cost (£/mo)", "Post Cost (£/mo)")
for ($i=0; $i -lt 7; $i++) { Set-Cell $s1 23 ($i+1) $h3[$i] 4 $null 22 }

# Row 24: General Waste (Effective shift = D16+E16, bounded by available GW in each area)
Set-Cell $s1 24 1 $null 21 "A16"
Set-Cell $s1 24 2 $null 8 "MAX(0,B16)+MAX(0,C16)"
Set-Cell $s1 24 3 $null 8 "B24+D24"
Set-Cell $s1 24 4 $null 8 "D16+E16"
Set-Cell $s1 24 5 $null 9 "MAX(0,F16)"
Set-Cell $s1 24 6 $null 9 "B24*E24"
Set-Cell $s1 24 7 $null 9 "C24*E24"

# Rows 25..27: Recyclable streams (proportionally capped per area so sum of additions == -D24)
for ($idx=1; $idx -le 3; $idx++) {
    $srcR = 16 + $idx
    $dstR = 24 + $idx
    $effShiftFormula = "IF(OR(B16<=0,(MAX(0,D17)+MAX(0,D18)+MAX(0,D19))<=0),0,MAX(0,D$srcR)*MIN(1,MAX(0,B16)/(MAX(0,D17)+MAX(0,D18)+MAX(0,D19))))+IF(OR(C16<=0,(MAX(0,E17)+MAX(0,E18)+MAX(0,E19))<=0),0,MAX(0,E$srcR)*MIN(1,MAX(0,C16)/(MAX(0,E17)+MAX(0,E18)+MAX(0,E19))))"
    Set-Cell $s1 $dstR 1 $null 21 "A$srcR"
    Set-Cell $s1 $dstR 2 $null 8 "MAX(0,B$srcR)+MAX(0,C$srcR)"
    Set-Cell $s1 $dstR 3 $null 8 "B$dstR+D$dstR"
    Set-Cell $s1 $dstR 4 $null 8 $effShiftFormula
    Set-Cell $s1 $dstR 5 $null 9 "F$srcR"
    Set-Cell $s1 $dstR 6 $null 9 "B$dstR*E$dstR"
    Set-Cell $s1 $dstR 7 $null 9 "C$dstR*E$dstR"
}

Set-Cell $s1 28 1 "Total Packaging Waste & Spend" 11
Set-Cell $s1 28 2 $null 12 "SUM(B24:B27)"
Set-Cell $s1 28 3 $null 12 "SUM(C24:C27)"
Set-Cell $s1 28 4 $null 12 "SUM(D24:D27)"
Set-Cell $s1 28 5 "—" 11
Set-Cell $s1 28 6 $null 13 "SUM(F24:F27)"
Set-Cell $s1 28 7 $null 13 "SUM(G24:G27)"

# Section 4: Carbon Savings (rows 30..35)
Set-Cell $s1 30 1 "4. HYPOTHETICAL LIFECYCLE CARBON SCENARIO (SEPARATE FROM CORPORATE SCOPE 3 INVENTORY)" 3 $null 22
for ($c=2; $c -le 7; $c++) { Set-Cell $s1 30 $c $null 3 }

$h4 = @("Diverted Material Stream", "Effective Diverted (t/mo)", "Annual Diverted (t/yr)", "Hypothetical Factor", "Modelled CO2e (t/yr)", "Assumption Status & Accounting Boundary", "")
for ($i=0; $i -lt 7; $i++) { Set-Cell $s1 31 ($i+1) $h4[$i] 4 $null 28 }

Set-Cell $s1 32 1 "Clean Cardboard" 21
Set-Cell $s1 32 2 $null 8 "D25"
Set-Cell $s1 32 3 $null 8 "B32*12"
Set-Cell $s1 32 4 0.85 5
Set-Cell $s1 32 5 $null 17 "C32*MAX(0,D32)"
Set-Cell $s1 32 6 "HYPOTHETICAL ASSUMPTION: Illustrative lifecycle factor (report outside Scope 3 per GHG Protocol)" 22
Set-Cell $s1 32 7 $null 22

Set-Cell $s1 33 1 "Clean Plastic Film (LDPE)" 21
Set-Cell $s1 33 2 $null 8 "D26"
Set-Cell $s1 33 3 $null 8 "B33*12"
Set-Cell $s1 33 4 1.10 5
Set-Cell $s1 33 5 $null 17 "C33*MAX(0,D33)"
Set-Cell $s1 33 6 "HYPOTHETICAL ASSUMPTION: Illustrative rLDPE vs virgin LCA scenario (note: EPA WARM v16 LDPE = NA)" 22
Set-Cell $s1 33 7 $null 22

Set-Cell $s1 34 1 "Clean Paperboard" 21
Set-Cell $s1 34 2 $null 8 "D27"
Set-Cell $s1 34 3 $null 8 "B34*12"
Set-Cell $s1 34 4 0.80 5
Set-Cell $s1 34 5 $null 17 "C34*MAX(0,D34)"
Set-Cell $s1 34 6 "HYPOTHETICAL ASSUMPTION: Illustrative boxboard lifecycle factor (report outside Scope 3)" 22
Set-Cell $s1 34 7 $null 22

Set-Cell $s1 35 1 "Total Modelled Carbon Savings" 11
Set-Cell $s1 35 2 $null 12 "SUM(B32:B34)"
Set-Cell $s1 35 3 $null 12 "SUM(C32:C34)"
Set-Cell $s1 35 4 "—" 11
Set-Cell $s1 35 5 $null 17 "SUM(E32:E34)"
Set-Cell $s1 35 6 "MODELLED ESTIMATE — Replace Col D with UK DESNZ 2026 Waste disposal factors for Scope 3 Cat 5" 11
Set-Cell $s1 35 7 $null 11

# Section 5: References & Methodology (rows 37..43)
Set-Cell $s1 37 1 "5. REFERENCES, 2026 UK STATUTORY BENCHMARKS & ASSUMPTION LIMITATIONS" 3 $null 22
for ($c=2; $c -le 7; $c++) { Set-Cell $s1 37 $c $null 3 }

Set-Cell $s1 38 1 "HMRC UK Landfill Tax (2024–2027)" 21
Set-Cell $s1 38 2 "VERIFIED STATUTORY: Standard rate £103.70/t (Apr 2024), £126.15/t (Apr 2025), and £130.75/t from 1 April 2026 in England & NI (gov.uk/guidance/landfill-tax-rates)." 22
for ($c=3; $c -le 7; $c++) { Set-Cell $s1 38 $c $null 22 }

Set-Cell $s1 39 1 "UK DESNZ GHG Factors (2026)" 21
Set-Cell $s1 39 2 "Greenhouse gas reporting: conversion factors 2026 (ghg-conversion-factors-2026-full-set.xlsx), Waste disposal tab — Official UK Scope 3 Cat 5 inventory factors (gov.uk)." 22
for ($c=3; $c -le 7; $c++) { Set-Cell $s1 39 $c $null 22 }

Set-Cell $s1 40 1 "GHG Protocol Scope 3 Standard" 21
Set-Cell $s1 40 2 "WRI/WBCSD Corporate Value Chain (Scope 3) Standard (Cat 5) — Avoided virgin-production credits from recycling must be reported separately outside Scope 1/2/3 inventories (ghgprotocol.org)." 22
for ($c=3; $c -le 7; $c++) { Set-Cell $s1 40 $c $null 22 }

Set-Cell $s1 41 1 "Lifecycle Carbon Limitations" 21
Set-Cell $s1 41 2 "EPA WARM v16 (Dec 2023) lists LDPE/LLDPE recycling factors as unavailable ('NA'). Default 0.85/1.10/0.80 tCO2e/t values are hypothetical scenario assumptions, not statutory benchmarks." 22
for ($c=3; $c -le 7; $c++) { Set-Cell $s1 41 $c $null 22 }

Set-Cell $s1 42 1 "WRAP UK Gate Fees Surveys" 21
Set-Cell $s1 42 2 "Comparing the Cost of Alternative Waste Treatment Options (wrap.ngo) — Supports general cost methodology, but reports local authority treatment contracts rather than private site collection quotes." 22
for ($c=3; $c -le 7; $c++) { Set-Cell $s1 42 $c $null 22 }

Set-Cell $s1 43 1 "Letsrecycle Price Guides" 21
Set-Cell $s1 43 2 "UK Recovered Paper & Plastics Price Guides (letsrecycle.com/prices) — Reports recovered commodity market prices, not net site collection charges/rebates after transport & handling." 22
for ($c=3; $c -le 7; $c++) { Set-Cell $s1 43 $c $null 22 }

$s1Merges = @("A1:G1","A2:G2","A4:G4","F5:G5","F6:G6","F7:G7","F8:G8","F9:G9","F10:G10","F11:G11","F12:G12","A14:G14","A22:G22","A30:G30","F31:G31","F32:G32","F33:G33","F34:G34","F35:G35","A37:G37","B38:G38","B39:G39","B40:G40","B41:G41","B42:G42","B43:G43")
$sheet1Xml = Build-SheetXml -RowsMap $s1 -ColWidths @(46, 17, 19, 19, 19, 19, 60) -Merges $s1Merges -FreezeRef "A6"

# ---------------- SHEET 2: Weekly Waste & Cost Log ----------------
$s2 = @{}
Set-Cell $s2 1 1 "12-WEEK PACKAGING WASTE & COST TRACKER (BASELINE THROUGH MONTH 2 STEADY STATE)" 1 $null 28
for ($c=2; $c -le 10; $c++) { Set-Cell $s2 1 $c $null 1 }
Set-Cell $s2 2 1 "Linked to Dashboard & Assumptions | Demonstrates ramp from Baseline (W1-W4) to ~18% General Waste Reduction by Month 2 (W11-W12)" 2 $null 20
for ($c=2; $c -le 10; $c++) { Set-Cell $s2 2 $c $null 2 }

$hW = @("Week", "Project Phase", "Diversion Ramp", "General Waste (t)", "Cardboard (t)", "Plastic Film (t)", "Paperboard (t)", "Recycling Rate", "Weekly Spend (£)", "Savings vs Base (£)")
for ($i=0; $i -lt 10; $i++) { Set-Cell $s2 4 ($i+1) $hW[$i] 4 $null 24 }

$ramps = @(0.00, 0.00, 0.00, 0.00, 0.25, 0.45, 0.65, 0.80, 0.90, 0.95, 1.00, 1.00)
$phases = @("Baseline","Baseline","Baseline","Baseline","Rollout: Bins & SOP","Rollout: Toolbox Talks","Active Weekly Checks","Active Weekly Checks","Month 2 Coaching","Month 2 Coaching","Month 2 Steady State","Month 2 Steady State")

for ($w=0; $w -lt 12; $w++) {
    $r = 5 + $w
    Set-Cell $s2 $r 1 "Week $($w+1)" 21
    Set-Cell $s2 $r 2 $phases[$w] 0
    Set-Cell $s2 $r 3 $ramps[$w] 10
    Set-Cell $s2 $r 4 $null 8 "('Dashboard & Assumptions'!`$B`$24+'Dashboard & Assumptions'!`$D`$24*C$r)*12/52"
    Set-Cell $s2 $r 5 $null 8 "('Dashboard & Assumptions'!`$B`$25+'Dashboard & Assumptions'!`$D`$25*C$r)*12/52"
    Set-Cell $s2 $r 6 $null 8 "('Dashboard & Assumptions'!`$B`$26+'Dashboard & Assumptions'!`$D`$26*C$r)*12/52"
    Set-Cell $s2 $r 7 $null 8 "('Dashboard & Assumptions'!`$B`$27+'Dashboard & Assumptions'!`$D`$27*C$r)*12/52"
    Set-Cell $s2 $r 8 $null 10 "IF(SUM(D$($r):G$($r))>0,SUM(E$($r):G$($r))/SUM(D$($r):G$($r)),0)"
    Set-Cell $s2 $r 9 $null 9 "D$r*'Dashboard & Assumptions'!`$E`$24+E$r*'Dashboard & Assumptions'!`$E`$25+F$r*'Dashboard & Assumptions'!`$E`$26+G$r*'Dashboard & Assumptions'!`$E`$27"
    Set-Cell $s2 $r 10 $null 9 "`$I`$5-I$r"
}

Set-Cell $s2 17 1 "12-Week Total" 11
Set-Cell $s2 17 2 "Cumulative Period" 11
Set-Cell $s2 17 3 "—" 11
Set-Cell $s2 17 4 $null 12 "SUM(D5:D16)"
Set-Cell $s2 17 5 $null 12 "SUM(E5:E16)"
Set-Cell $s2 17 6 $null 12 "SUM(F5:F16)"
Set-Cell $s2 17 7 $null 12 "SUM(G5:G16)"
Set-Cell $s2 17 8 $null 14 "IF(SUM(D17:G17)>0,SUM(E17:G17)/SUM(D17:G17),0)"
Set-Cell $s2 17 9 $null 13 "SUM(I5:I16)"
Set-Cell $s2 17 10 $null 16 "SUM(J5:J16)"

Set-Cell $s2 18 1 "Baseline Weekly Avg" 21
Set-Cell $s2 18 2 "Weeks 1–4" 22
Set-Cell $s2 18 3 0 10
Set-Cell $s2 18 4 $null 8 "AVERAGE(D5:D8)"
Set-Cell $s2 18 5 $null 8 "AVERAGE(E5:E8)"
Set-Cell $s2 18 6 $null 8 "AVERAGE(F5:F8)"
Set-Cell $s2 18 7 $null 8 "AVERAGE(G5:G8)"
Set-Cell $s2 18 8 $null 10 "AVERAGE(H5:H8)"
Set-Cell $s2 18 9 $null 9 "AVERAGE(I5:I8)"
Set-Cell $s2 18 10 0 9

Set-Cell $s2 19 1 "Month 2 Steady-State Avg" 21
Set-Cell $s2 19 2 "Weeks 11–12" 22
Set-Cell $s2 19 3 1 10
Set-Cell $s2 19 4 $null 8 "AVERAGE(D15:D16)"
Set-Cell $s2 19 5 $null 8 "AVERAGE(E15:E16)"
Set-Cell $s2 19 6 $null 8 "AVERAGE(F15:F16)"
Set-Cell $s2 19 7 $null 8 "AVERAGE(G15:G16)"
Set-Cell $s2 19 8 $null 15 "AVERAGE(H15:H16)"
Set-Cell $s2 19 9 $null 9 "AVERAGE(I15:I16)"
Set-Cell $s2 19 10 $null 16 "AVERAGE(J15:J16)"

Set-Cell $s2 20 1 "General Waste Change (%)" 11
Set-Cell $s2 20 2 "Baseline vs Month 2" 11
Set-Cell $s2 20 3 "—" 11
Set-Cell $s2 20 4 $null 15 "IF(D18>0,(D19-D18)/D18,0)"
Set-Cell $s2 20 5 $null 14 "IF(E18>0,(E19-E18)/E18,0)"
Set-Cell $s2 20 6 $null 14 "IF(F18>0,(F19-F18)/F18,0)"
Set-Cell $s2 20 7 $null 14 "IF(G18>0,(G19-G18)/G18,0)"
Set-Cell $s2 20 8 $null 15 "H19-H18"
Set-Cell $s2 20 9 $null 14 "IF(I18>0,(I19-I18)/I18,0)"
Set-Cell $s2 20 10 $null 16 "J19*52"

$sheet2Xml = Build-SheetXml -RowsMap $s2 -ColWidths @(24, 24, 15, 17, 15, 15, 15, 15, 17, 19) -Merges @("A1:J1","A2:J2") -FreezeRef "A5"

# ---------------- SHEET 3: Weekly Contamination Audit ----------------
$s3 = @{}
Set-Cell $s3 1 1 "WEEKLY RECYCLING BIN CONTAMINATION AUDIT LOG (PORTFOLIO EXAMPLE SOP-ENV-014)" 1 $null 28
for ($c=2; $c -le 8; $c++) { Set-Cell $s3 1 $c $null 1 }
Set-Cell $s3 2 1 "Illustrative 12-Check Sample Dataset Across Example Chilled RTE & Ambient Lines | Anonymised Portfolio Template | Targets: PASS >=90%, FAIL <5%" 2 $null 20
for ($c=2; $c -le 8; $c++) { Set-Cell $s3 2 $c $null 2 }

Set-Cell $s3 4 1 "COMPLIANCE SUMMARY (AUTO-CALCULATED FROM ROWS 11–30)" 3 $null 22
for ($c=2; $c -le 8; $c++) { Set-Cell $s3 4 $c $null 3 }

Set-Cell $s3 5 1 "Total Checks Logged" 21
Set-Cell $s3 5 2 $null 23 "COUNTA(E11:E30)"
Set-Cell $s3 5 3 "PASS Bins" 21
Set-Cell $s3 5 4 $null 18 'COUNTIF(E11:E30,"PASS")'
Set-Cell $s3 5 5 "Pass Rate %" 21
Set-Cell $s3 5 6 $null 15 "IF(B5>0,D5/B5,0)"
Set-Cell $s3 5 7 "Target: >= 90%" 22
Set-Cell $s3 5 8 "SOP-ENV-014" 22

Set-Cell $s3 6 1 "MINOR Contamination" 21
Set-Cell $s3 6 2 $null 19 'COUNTIF(E11:E30,"MINOR")'
Set-Cell $s3 6 3 "FAIL Bins (Severe)" 21
Set-Cell $s3 6 4 $null 20 'COUNTIF(E11:E30,"FAIL")'
Set-Cell $s3 6 5 "Fail Rate %" 21
Set-Cell $s3 6 6 $null 10 "IF(B5>0,D6/B5,0)"
Set-Cell $s3 6 7 "Target: < 5% (steady state)" 22
Set-Cell $s3 6 8 "Quarantine & brief shift" 22

$hA = @("Date", "Production Area", "Line", "Recycling Bin Stream", "Status", "Observation / Contamination Detail", "Immediate Corrective Action", "Auditor")
for ($i=0; $i -lt 8; $i++) { Set-Cell $s3 10 ($i+1) $hA[$i] 4 $null 22 }

$auditRows = @(
    @("2026-09-07","Chilled RTE","Chilled Line 1","Blue — Cardboard","MINOR","2 clean meal sleeves mixed into cardboard bin","Removed items; briefed line operator on Yellow bin","Site Lead"),
    @("2026-09-07","Chilled RTE","Chilled Line 2","Green — Plastic Film","FAIL","Disposable gloves & blue roll in clear film liner","Bag diverted to Black general waste; 5-min shift huddle held","Site Lead"),
    @("2026-09-07","Ambient","Ambient Line 1 (Sauces)","Blue — Cardboard","PASS","All corrugated outer cases flattened, clean & dry","None required","Site Lead"),
    @("2026-09-14","Chilled RTE","Chilled Line 3","Yellow — Paperboard","PASS","Clean rejected meal sleeves segregated properly","None required","QA Auditor"),
    @("2026-09-14","Ambient","Ambient Line 2 (Chutneys/Marinades)","Green — Plastic Film","MINOR","1 clean cardboard tray insert placed beside shrink wrap","Moved to Blue bin; signage raised to eye level","QA Auditor"),
    @("2026-09-21","Chilled RTE","Chilled Line 2","Green — Plastic Film","PASS","Clear liner 100% clean pallet & shrink wrap","Positive feedback shared at shift handover","Site Lead"),
    @("2026-09-21","Ambient","Ambient Line 1 (Sauces)","Yellow — Paperboard","PASS","Clean jar divider boards dry and uncontaminated","None required","Site Lead"),
    @("2026-09-28","Chilled RTE","Chilled Line 1","Blue — Cardboard","PASS","Clean flattened outer cases; emptied at 75% capacity","None required","QA Auditor"),
    @("2026-10-05","Ambient","Ambient Line 2 (Chutneys/Marinades)","Blue — Cardboard","PASS","Soiled chutney box correctly placed in Black bin; Blue bin clean","None required","QA Auditor"),
    @("2026-10-12","Chilled RTE","Chilled Line 3","Green — Plastic Film","PASS","Zero PPE/food contamination; cleaning transfer verified","None required","Site Lead"),
    @("2026-10-19","Ambient","Ambient Line 1 (Sauces)","Green — Plastic Film","PASS","Clean stretch wrap baled cleanly with zero rejects","None required","QA Auditor"),
    @("2026-10-26","Chilled RTE","Chilled Line 1","Yellow — Paperboard","PASS","Month-2 compliance verified; SOP-ENV-014 embedded","None required","Site Lead")
)

for ($i=0; $i -lt $auditRows.Count; $i++) {
    $r = 11 + $i
    $row = $auditRows[$i]
    $stStyle = if ($row[4] -eq "PASS") { 18 } elseif ($row[4] -eq "MINOR") { 19 } else { 20 }
    Set-Cell $s3 $r 1 $row[0] 0
    Set-Cell $s3 $r 2 $row[1] 0
    Set-Cell $s3 $r 3 $row[2] 0
    Set-Cell $s3 $r 4 $row[3] 0
    Set-Cell $s3 $r 5 $row[4] $stStyle
    Set-Cell $s3 $r 6 $row[5] 0
    Set-Cell $s3 $r 7 $row[6] 0
    Set-Cell $s3 $r 8 $row[7] 0
}
# Ready-to-use blank input rows 23..30
for ($r=23; $r -le 30; $r++) {
    for ($c=1; $c -le 8; $c++) { Set-Cell $s3 $r $c $null 0 }
}

$sheet3Xml = Build-SheetXml -RowsMap $s3 -ColWidths @(22, 18, 34, 22, 12, 54, 52, 18) -Merges @("A1:H1","A2:H2","A4:H4") -FreezeRef "A11"

# ---------------- SHEET 4: Capex & ROI ----------------
$s4 = @{}
Set-Cell $s4 1 1 "MODELLED IMPLEMENTATION CAPEX, PAYBACK & 3-YEAR ROI ANALYSIS" 1 $null 28
for ($c=2; $c -le 5; $c++) { Set-Cell $s4 1 $c $null 1 }
Set-Cell $s4 2 1 "MODELLED ESTIMATES (Illustrative Low-Capex UK Benchmark) | Blue Cells = Editable Implementation Cost Inputs" 2 $null 20
for ($c=2; $c -le 5; $c++) { Set-Cell $s4 2 $c $null 2 }

$hC = @("Implementation Cost Item", "Quantity", "Unit Cost (£)", "Total Cost (£)", "Notes & Procurement Basis")
for ($i=0; $i -lt 5; $i++) { Set-Cell $s4 4 ($i+1) $hC[$i] 4 $null 22 }

Set-Cell $s4 5 1 "Colour-coded heavy-duty end-of-line bins" 21
Set-Cell $s4 5 2 15 7
Set-Cell $s4 5 3 65 6
Set-Cell $s4 5 4 $null 9 "B5*C5"
Set-Cell $s4 5 5 "3 recycling bins x 5 production lines (Chilled & Ambient)" 22

Set-Cell $s4 6 1 "Wipe-clean visual sorting signs & floor labels" 21
Set-Cell $s4 6 2 15 7
Set-Cell $s4 6 3 15 6
Set-Cell $s4 6 4 $null 9 "B6*C6"
Set-Cell $s4 6 5 "Food-safe laminated A3 sorting guides & colour floor tape" 22

Set-Cell $s4 7 1 "Initial colour-coded & clear film liner stock" 21
Set-Cell $s4 7 2 1 7
Set-Cell $s4 7 3 120 6
Set-Cell $s4 7 4 $null 9 "B7*C7"
Set-Cell $s4 7 5 "Setup buffer of heavy-duty clear LDPE film liners" 22

Set-Cell $s4 8 1 "Toolbox talks & SOP rollout (internal staff time)" 21
Set-Cell $s4 8 2 8 7
Set-Cell $s4 8 3 20 6
Set-Cell $s4 8 4 $null 9 "B8*C8"
Set-Cell $s4 8 5 "10-min briefings across Production & Cleaning shifts" 22

Set-Cell $s4 9 1 "Total One-Off Implementation Cost" 11
Set-Cell $s4 9 2 "—" 11
Set-Cell $s4 9 3 "—" 11
Set-Cell $s4 9 4 $null 13 "SUM(D5:D8)"
Set-Cell $s4 9 5 "Fully funded from site operational/CI budget" 11

Set-Cell $s4 11 1 "MODELLED FINANCIAL RETURN & PAYBACK SUMMARY (EDITABLE ESTIMATES)" 3 $null 22
for ($c=2; $c -le 5; $c++) { Set-Cell $s4 11 $c $null 3 }

Set-Cell $s4 12 1 "Modelled Monthly Net Disposal Savings (£/mo)" 21
Set-Cell $s4 12 4 $null 16 "'Dashboard & Assumptions'!D10"
Set-Cell $s4 12 5 "MODELLED ESTIMATE — steady-state monthly savings from Month 2" 22

Set-Cell $s4 13 1 "Modelled Annualised Net Savings (£/yr)" 21
Set-Cell $s4 13 4 $null 16 "'Dashboard & Assumptions'!E10"
Set-Cell $s4 13 5 "MODELLED ESTIMATE — £5,097.60/yr at UK benchmark rates" 22

Set-Cell $s4 14 1 "Modelled Simple Payback Period (Months)" 21
Set-Cell $s4 14 4 $null 17 "IF(D12>0,D9/D12,0)"
Set-Cell $s4 14 5 "MODELLED ESTIMATE — 3.48 months (setup capex / monthly savings)" 22

Set-Cell $s4 15 1 "Modelled Year-1 Net Financial Benefit (£)" 21
Set-Cell $s4 15 4 $null 16 "D13-D9"
Set-Cell $s4 15 5 "MODELLED ESTIMATE — annualised savings less setup capex" 22

Set-Cell $s4 16 1 "Modelled Year-1 Return on Investment (ROI %)" 21
Set-Cell $s4 16 4 $null 15 "IF(D9>0,D15/D9,0)"
Set-Cell $s4 16 5 "MODELLED ESTIMATE — 244.43% Year-1 ROI on £1,480 setup" 22

Set-Cell $s4 17 1 "Modelled 3-Year Cumulative Net Benefit (£)" 11
Set-Cell $s4 17 4 $null 16 "(D13*3)-D9"
Set-Cell $s4 17 5 "MODELLED ESTIMATE — 3 years modelled savings minus setup capex" 11

$sheet4Xml = Build-SheetXml -RowsMap $s4 -ColWidths @(44, 12, 16, 18, 48) -Merges @("A1:E1","A2:E2","A11:E11") -FreezeRef "A5"

# ---------------- OOXML Package Metadata & Styles ----------------
$contentTypesXml = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet3.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet4.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
</Types>
'@

$relsXml = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>
'@

$workbookXml = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Dashboard &amp; Assumptions" sheetId="1" r:id="rId1"/>
    <sheet name="Weekly Waste &amp; Cost Log" sheetId="2" r:id="rId2"/>
    <sheet name="Weekly Contamination Audit" sheetId="3" r:id="rId3"/>
    <sheet name="Capex &amp; ROI" sheetId="4" r:id="rId4"/>
  </sheets>
</workbook>
'@

$workbookRelsXml = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet3.xml"/>
  <Relationship Id="rId4" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet4.xml"/>
  <Relationship Id="rId5" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>
'@

$stylesXml = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <numFmts count="3">
    <numFmt numFmtId="164" formatCode="&quot;£&quot;#,##0.00;[Red]-&quot;£&quot;#,##0.00"/>
    <numFmt numFmtId="165" formatCode="&quot;£&quot;#,##0;[Red]-&quot;£&quot;#,##0"/>
    <numFmt numFmtId="166" formatCode="0.00"/>
  </numFmts>
  <fonts count="11">
    <font><sz val="10"/><color rgb="FF132620"/><name val="Calibri"/></font>
    <font><b/><sz val="13"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>
    <font><i/><sz val="10"/><color rgb="FFD2EFE6"/><name val="Calibri"/></font>
    <font><b/><sz val="10"/><color rgb="FF0B534D"/><name val="Calibri"/></font>
    <font><b/><sz val="10"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>
    <font><b/><sz val="10"/><color rgb="FF1D4ED8"/><name val="Calibri"/></font>
    <font><b/><sz val="10"/><color rgb="FF132620"/><name val="Calibri"/></font>
    <font><b/><sz val="10"/><color rgb="FF15803D"/><name val="Calibri"/></font>
    <font><b/><sz val="10"/><color rgb="FFB45309"/><name val="Calibri"/></font>
    <font><b/><sz val="10"/><color rgb="FFB91C1C"/><name val="Calibri"/></font>
    <font><i/><sz val="9"/><color rgb="FF526860"/><name val="Calibri"/></font>
  </fonts>
  <fills count="11">
    <fill><patternFill patternType="none"/></fill>
    <fill><patternFill patternType="gray125"/></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF102A22"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF184237"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFE6F4F1"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF0F766E"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFEFF6FF"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFE8F3F0"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFDCFCE7"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFFEF3C7"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFFEE2E2"/></patternFill></fill>
  </fills>
  <borders count="3">
    <border><left/><right/><top/><bottom/><diagonal/></border>
    <border>
      <left style="thin"><color rgb="FFDCE5E0"/></left>
      <right style="thin"><color rgb="FFDCE5E0"/></right>
      <top style="thin"><color rgb="FFDCE5E0"/></top>
      <bottom style="thin"><color rgb="FFDCE5E0"/></bottom>
    </border>
    <border>
      <left style="thin"><color rgb="FFB8D3CB"/></left>
      <right style="thin"><color rgb="FFB8D3CB"/></right>
      <top style="medium"><color rgb="FF0F766E"/></top>
      <bottom style="double"><color rgb="FF0F766E"/></bottom>
    </border>
  </borders>
  <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
  <cellXfs count="24">
    <!-- 0: Default -->
    <xf numFmtId="0" fontId="0" fillId="0" borderId="1" applyBorder="1"><alignment vertical="center"/></xf>
    <!-- 1: Title -->
    <xf numFmtId="0" fontId="1" fillId="2" borderId="0" applyFont="1" applyFill="1" applyAlignment="1"><alignment vertical="center" indent="1"/></xf>
    <!-- 2: Subtitle -->
    <xf numFmtId="0" fontId="2" fillId="3" borderId="0" applyFont="1" applyFill="1" applyAlignment="1"><alignment vertical="center" indent="1"/></xf>
    <!-- 3: Section Header -->
    <xf numFmtId="0" fontId="3" fillId="4" borderId="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" indent="1"/></xf>
    <!-- 4: Table Header -->
    <xf numFmtId="0" fontId="4" fillId="5" borderId="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="center" wrapText="1"/></xf>
    <!-- 5: Input 0.00 -->
    <xf numFmtId="166" fontId="5" fillId="6" borderId="1" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="right"/></xf>
    <!-- 6: Input £#,##0 -->
    <xf numFmtId="165" fontId="5" fillId="6" borderId="1" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="right"/></xf>
    <!-- 7: Input Integer -->
    <xf numFmtId="3" fontId="5" fillId="6" borderId="1" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="right"/></xf>
    <!-- 8: Regular 0.00 -->
    <xf numFmtId="166" fontId="0" fillId="0" borderId="1" applyNumberFormat="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="right"/></xf>
    <!-- 9: Regular £#,##0.00 -->
    <xf numFmtId="164" fontId="0" fillId="0" borderId="1" applyNumberFormat="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="right"/></xf>
    <!-- 10: Regular 0.0% -->
    <xf numFmtId="10" fontId="0" fillId="0" borderId="1" applyNumberFormat="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="right"/></xf>
    <!-- 11: Total Text -->
    <xf numFmtId="0" fontId="6" fillId="7" borderId="2" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center"/></xf>
    <!-- 12: Total 0.00 -->
    <xf numFmtId="166" fontId="6" fillId="7" borderId="2" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="right"/></xf>
    <!-- 13: Total £#,##0.00 -->
    <xf numFmtId="164" fontId="6" fillId="7" borderId="2" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="right"/></xf>
    <!-- 14: Total 0.0% -->
    <xf numFmtId="10" fontId="6" fillId="7" borderId="2" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="right"/></xf>
    <!-- 15: KPI Green % -->
    <xf numFmtId="10" fontId="7" fillId="8" borderId="1" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="right"/></xf>
    <!-- 16: KPI Green £ -->
    <xf numFmtId="164" fontId="7" fillId="8" borderId="1" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="right"/></xf>
    <!-- 17: KPI Green 0.00 -->
    <xf numFmtId="166" fontId="7" fillId="8" borderId="1" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="right"/></xf>
    <!-- 18: Audit PASS -->
    <xf numFmtId="0" fontId="7" fillId="8" borderId="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="center"/></xf>
    <!-- 19: Audit MINOR -->
    <xf numFmtId="0" fontId="8" fillId="9" borderId="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="center"/></xf>
    <!-- 20: Audit FAIL -->
    <xf numFmtId="0" fontId="9" fillId="10" borderId="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="center"/></xf>
    <!-- 21: Bold Label -->
    <xf numFmtId="0" fontId="6" fillId="0" borderId="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment vertical="center"/></xf>
    <!-- 22: Muted Note -->
    <xf numFmtId="0" fontId="10" fillId="0" borderId="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment vertical="center"/></xf>
    <!-- 23: Regular Integer -->
    <xf numFmtId="3" fontId="6" fillId="0" borderId="1" applyNumberFormat="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" horizontal="right"/></xf>
  </cellXfs>
</styleSheet>
'@

# Write ZIP (.xlsx)
if (Test-Path $outPath) { Remove-Item $outPath -Force }

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$fs = [System.IO.File]::Open($outPath, [System.IO.FileMode]::Create)
$zip = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)

function Add-ZipEntry([System.IO.Compression.ZipArchive]$Archive, [string]$EntryName, [string]$Content) {
    $entry = $Archive.CreateEntry($EntryName, [System.IO.Compression.CompressionLevel]::Optimal)
    $sw = New-Object System.IO.StreamWriter($entry.Open(), $utf8NoBom)
    $sw.Write($Content)
    $sw.Close()
}

Add-ZipEntry $zip "[Content_Types].xml" $contentTypesXml
Add-ZipEntry $zip "_rels/.rels" $relsXml
Add-ZipEntry $zip "xl/workbook.xml" $workbookXml
Add-ZipEntry $zip "xl/_rels/workbook.xml.rels" $workbookRelsXml
Add-ZipEntry $zip "xl/styles.xml" $stylesXml
Add-ZipEntry $zip "xl/worksheets/sheet1.xml" $sheet1Xml
Add-ZipEntry $zip "xl/worksheets/sheet2.xml" $sheet2Xml
Add-ZipEntry $zip "xl/worksheets/sheet3.xml" $sheet3Xml
Add-ZipEntry $zip "xl/worksheets/sheet4.xml" $sheet4Xml

$zip.Dispose()
$fs.Dispose()

Write-Host "Successfully generated: $outPath"
