$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'data.ps1')
$data = Get-DashboardData -DataPath (Join-Path $PSScriptRoot 'service-usage.json')
if ($data.services.Count -ne 8) { throw "Expected 8 canonical services; got $($data.services.Count)." }
if ($data.summary.duplicate_rows_removed -ne 1) { throw "Expected one exact duplicate removed; got $($data.summary.duplicate_rows_removed)." }
if ($data.summary.invalid_costs_excluded -ne 1) { throw "Expected one invalid cost excluded; got $($data.summary.invalid_costs_excluded)." }
if (@($data.rows | Where-Object { $null -eq $_.p95_ms }).Count -ne 2) { throw 'Expected missing p95 values to remain null.' }
if (@($data.rows | Where-Object { $null -ne $_.cost_usd -and $_.cost_usd -lt 0 }).Count -ne 0) { throw 'Negative costs must not enter the cleaned data.' }
if (@($data.rows | Where-Object { $_.service -cne $_.service.ToLowerInvariant() }).Count -ne 0) { throw 'Service names should be normalized to lowercase.' }
Write-Host "PASS: $($data.rows.Count) normalized records, duplicate/null/negative edge cases handled, $($data.services.Count) services."
