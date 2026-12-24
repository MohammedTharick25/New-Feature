$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$assetPath = Join-Path (Split-Path $PSScriptRoot -Parent) 'assets'
New-Item -ItemType Directory -Path $assetPath -Force | Out-Null

function Get-Brush([string]$Color) { return [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml($Color)) }
function Get-Font([float]$Size, [System.Drawing.FontStyle]$Style = [System.Drawing.FontStyle]::Regular) {
  return [System.Drawing.Font]::new('Segoe UI', $Size, $Style, [System.Drawing.GraphicsUnit]::Pixel)
}
function Fill-Rounded([System.Drawing.Graphics]$Graphics, [System.Drawing.Brush]$Brush, [float]$X, [float]$Y, [float]$Width, [float]$Height, [float]$Radius) {
  $path = [System.Drawing.Drawing2D.GraphicsPath]::new()
  $diameter = $Radius * 2
  $path.AddArc($X, $Y, $diameter, $diameter, 180, 90)
  $path.AddArc(($X + $Width - $diameter), $Y, $diameter, $diameter, 270, 90)
  $path.AddArc(($X + $Width - $diameter), ($Y + $Height - $diameter), $diameter, $diameter, 0, 90)
  $path.AddArc($X, ($Y + $Height - $diameter), $diameter, $diameter, 90, 90)
  $path.CloseFigure()
  $Graphics.FillPath($Brush, $path)
  $path.Dispose()
}
function Fill-Compass([System.Drawing.Graphics]$Graphics, [System.Drawing.Brush]$Brush, [float]$X, [float]$Y, [float]$Size) {
  $path = [System.Drawing.Drawing2D.GraphicsPath]::new()
  $scale = $Size / 64.0
  $path.StartFigure()
  $path.AddBezier(($X + 32 * $scale), ($Y + 5.5 * $scale), ($X + 34.4 * $scale), ($Y + 20.4 * $scale), ($X + 39.1 * $scale), ($Y + 28.7 * $scale), ($X + 58.5 * $scale), ($Y + 32 * $scale))
  $path.AddBezier(($X + 58.5 * $scale), ($Y + 32 * $scale), ($X + 39.1 * $scale), ($Y + 35.3 * $scale), ($X + 34.4 * $scale), ($Y + 43.6 * $scale), ($X + 32 * $scale), ($Y + 58.5 * $scale))
  $path.AddBezier(($X + 32 * $scale), ($Y + 58.5 * $scale), ($X + 29.6 * $scale), ($Y + 43.6 * $scale), ($X + 24.9 * $scale), ($Y + 35.3 * $scale), ($X + 5.5 * $scale), ($Y + 32 * $scale))
  $path.AddBezier(($X + 5.5 * $scale), ($Y + 32 * $scale), ($X + 24.9 * $scale), ($Y + 28.7 * $scale), ($X + 29.6 * $scale), ($Y + 20.4 * $scale), ($X + 32 * $scale), ($Y + 5.5 * $scale))
  $path.CloseFigure()
  $Graphics.FillPath($Brush, $path)
  $path.Dispose()
}
function Draw-BrandIcon([int]$Size, [string]$OutputPath) {
  $bitmap = [System.Drawing.Bitmap]::new($Size, $Size)
  $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
  $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $graphics.Clear([System.Drawing.Color]::Transparent)
  $forest = Get-Brush '#16382e'; $mint = Get-Brush '#b8e1c4'; $gold = Get-Brush '#e1bd87'
  $graphics.Clear([System.Drawing.ColorTranslator]::FromHtml('#b8e1c4'))
  Fill-Compass $graphics $forest ($Size * .08) ($Size * .08) ($Size * .84)
  $scale = $Size / 64.0
  $graphics.FillEllipse($gold, (27.8 * $scale), (27.8 * $scale), (8.4 * $scale), (8.4 * $scale))
  $bitmap.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
  $forest.Dispose(); $mint.Dispose(); $gold.Dispose(); $graphics.Dispose(); $bitmap.Dispose()
}

Draw-BrandIcon 192 (Join-Path $assetPath 'icon-192.png')
Draw-BrandIcon 512 (Join-Path $assetPath 'icon-512.png')
Draw-BrandIcon 180 (Join-Path $assetPath 'apple-touch-icon.png')

$width = 1200; $height = 630
$bitmap = [System.Drawing.Bitmap]::new($width, $height)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
$graphics.Clear([System.Drawing.ColorTranslator]::FromHtml('#f2f2ec'))

$forest = Get-Brush '#16382e'; $forestLight = Get-Brush '#244d3a'; $mint = Get-Brush '#b8e1c4'
$cream = Get-Brush '#f6f5eb'; $muted = Get-Brush '#adc3b1'; $line = Get-Brush '#dce4d9'
$panel = Get-Brush '#fffefa'; $soft = Get-Brush '#eff3ec'; $orange = Get-Brush '#d99960'
$green = Get-Brush '#4a9872'; $gray = Get-Brush '#87938a'; $dark = Get-Brush '#26372d'

# Main field and its high contrast product frame.
$graphics.FillRectangle($forest, 24, 24, 1152, 582)
$graphics.FillRectangle($forestLight, 24, 24, 8, 582)
$brandFont = Get-Font 19 ([System.Drawing.FontStyle]::Bold)
$eyebrowFont = Get-Font 12 ([System.Drawing.FontStyle]::Regular)
$headlineFont = Get-Font 48 ([System.Drawing.FontStyle]::Bold)
$bodyFont = Get-Font 17 ([System.Drawing.FontStyle]::Regular)
$smallFont = Get-Font 10 ([System.Drawing.FontStyle]::Regular)
$smallBold = Get-Font 11 ([System.Drawing.FontStyle]::Bold)
$metricFont = Get-Font 27 ([System.Drawing.FontStyle]::Bold)
$largeMetric = Get-Font 31 ([System.Drawing.FontStyle]::Bold)
$monoFont = Get-Font 9 ([System.Drawing.FontStyle]::Regular)

Fill-Rounded $graphics $mint 72 65 39 39 9
Fill-Compass $graphics $forest 76 69 31
$gold = Get-Brush '#e1bd87'
$graphics.FillEllipse($gold, 88.4, 81.4, 4.1, 4.1)
$graphics.DrawString('northstar', $brandFont, $cream, 123, 66)
$graphics.DrawString('SERVICE OPERATIONS', $eyebrowFont, $muted, 124, 91)
$graphics.DrawString('OPERATIONS BRIEF', $eyebrowFont, $mint, 74, 164)
$graphics.DrawString('Know where to', $headlineFont, $cream, 70, 203)
$graphics.DrawString('look first.', $headlineFont, $cream, 70, 260)
$graphics.DrawString('Traffic, reliability, and spend in one', $bodyFont, $muted, 75, 341)
$graphics.DrawString('clear view of your services.', $bodyFont, $muted, 75, 368)
$graphics.FillRectangle($mint, 76, 433, 34, 3)
$graphics.DrawString('8 SERVICES', $smallBold, $cream, 76, 457)
$graphics.DrawString('DAILY USAGE  /  OCT 2026', $smallFont, $muted, 76, 482)
$graphics.DrawString('NORTHSTAR     /     PLATFORM HEALTH', $monoFont, $muted, 76, 558)

# Dashboard card, drawn as a small visual proof instead of a generic illustration.
Fill-Rounded $graphics $panel 603 63 522 504 12
$graphics.DrawString('SERVICE HEALTH', $smallBold, $dark, 631, 88)
$graphics.DrawString('LATEST 7 DAYS', $monoFont, $gray, 1007, 92)
$graphics.DrawLine([System.Drawing.Pens]::LightGray, 631, 116, 1097, 116)

Fill-Rounded $graphics $soft 631 135 143 86 7
Fill-Rounded $graphics $soft 785 135 143 86 7
Fill-Rounded $graphics $soft 939 135 158 86 7
$graphics.DrawString('REQUESTS', $monoFont, $gray, 644, 150)
$graphics.DrawString('ERROR RATE', $monoFont, $gray, 798, 150)
$graphics.DrawString('EST. SPEND', $monoFont, $gray, 952, 150)
$graphics.DrawString('10.5m', $metricFont, $dark, 642, 169)
$graphics.DrawString('0.60%', $metricFont, $dark, 796, 169)
$graphics.DrawString('$3.9k', $metricFont, $dark, 950, 169)

$graphics.DrawString('DAILY ACTIVITY', $smallBold, $dark, 631, 247)
$graphics.DrawString('REQUESTS  /  ERRORS', $monoFont, $gray, 953, 250)
$graphics.FillRectangle($line, 631, 277, 466, 1)
$barX = 640
$requestHeights = @(35, 53, 46, 62, 49, 74, 59, 82, 66, 91, 69, 86, 58, 78, 95, 67, 83, 57, 74, 89)
$errorHeights = @(18, 25, 21, 34, 23, 44, 31, 52, 35, 63, 41, 55, 29, 47, 68, 33, 49, 28, 45, 60)
for ($index = 0; $index -lt $requestHeights.Count; $index++) {
  $graphics.FillRectangle($green, $barX, (401 - $requestHeights[$index]), 10, $requestHeights[$index])
  $graphics.FillRectangle($orange, ($barX + 11), (401 - $errorHeights[$index]), 4, $errorHeights[$index])
  $barX += 22
}
$graphics.DrawLine([System.Drawing.Pens]::LightGray, 631, 402, 1097, 402)
$graphics.DrawString('OCT 24', $monoFont, $gray, 631, 411)
$graphics.DrawString('OCT 27', $monoFont, $gray, 835, 411)
$graphics.DrawString('OCT 30', $monoFont, $gray, 1052, 411)

$graphics.DrawString('SERVICE', $monoFont, $gray, 631, 453)
$graphics.DrawString('ERROR RATE', $monoFont, $gray, 1006, 453)
$graphics.DrawLine([System.Drawing.Pens]::LightGray, 631, 470, 1097, 470)
$serviceNames = @('Search', 'Reports', 'Payments-API')
$serviceRates = @('2.70%', '0.91%', '0.41%')
for ($index = 0; $index -lt 3; $index++) {
  $rowY = 482 + ($index * 23)
  $graphics.FillEllipse($(if ($index -eq 0) { $orange } else { $green }), 634, ($rowY + 4), 7, 7)
  $graphics.DrawString($serviceNames[$index], $smallFont, $dark, 650, $rowY)
  $graphics.DrawString($serviceRates[$index], $monoFont, $gray, 1030, $rowY)
}

$output = Join-Path $assetPath 'og-image.png'
$bitmap.Save($output, [System.Drawing.Imaging.ImageFormat]::Png)

foreach ($resource in @($brandFont,$eyebrowFont,$headlineFont,$bodyFont,$smallFont,$smallBold,$metricFont,$largeMetric,$monoFont,$forest,$forestLight,$mint,$cream,$muted,$line,$panel,$soft,$orange,$green,$gray,$dark,$gold,$graphics,$bitmap)) { if ($resource -is [System.IDisposable]) { $resource.Dispose() } }
Write-Host "Wrote brand assets to $assetPath"
