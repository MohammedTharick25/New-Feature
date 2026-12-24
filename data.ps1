function Get-DashboardData {
  param([Parameter(Mandatory = $true)][string]$DataPath)

  $raw = Get-Content -LiteralPath $DataPath -Raw | ConvertFrom-Json
  $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
  $rows = [System.Collections.Generic.List[object]]::new()
  $duplicates = 0
  $invalidCosts = 0
  foreach ($item in $raw) {
    $service = ([string]$item.service).Trim().ToLowerInvariant()
    $key = '{0}|{1}|{2}|{3}|{4}|{5}|{6}' -f $item.date, $service, $item.region, $item.requests, $item.errors, $item.p95_ms, $item.cost_usd
    if (-not $seen.Add($key)) { $duplicates++; continue }
    $cost = if ([double]$item.cost_usd -lt 0) { $invalidCosts += 1; $null } else { [double]$item.cost_usd }
    $latency = if ($null -eq $item.p95_ms) { $null } else { [double]$item.p95_ms }
    $rows.Add([pscustomobject]@{
      date = [string]$item.date; service = $service; region = [string]$item.region
      requests = [long]$item.requests; errors = [long]$item.errors; p95_ms = $latency; cost_usd = $cost
    })
  }
  $sorted = @($rows | Sort-Object date, service)
  $services = @($sorted | ForEach-Object service | Sort-Object -Unique)
  $totalRequests = [long](($sorted | Measure-Object requests -Sum).Sum)
  $totalErrors = [long](($sorted | Measure-Object errors -Sum).Sum)
  $costRows = @($sorted | Where-Object { $null -ne $_.cost_usd })
  $totalCost = [math]::Round((($costRows | Measure-Object cost_usd -Sum).Sum), 2)
  $latestDate = ($sorted | Measure-Object date -Maximum).Maximum
  $latest = @($sorted | Where-Object date -eq $latestDate)
  $latestErrors = [long](($latest | Measure-Object errors -Sum).Sum)
  $latestRequests = [long](($latest | Measure-Object requests -Sum).Sum)
  $latestLatencyRows = @($latest | Where-Object { $null -ne $_.p95_ms })
  $latestP95 = if ($latestLatencyRows.Count) { [math]::Round((($latestLatencyRows | Measure-Object p95_ms -Average).Average), 0) } else { $null }
  $serviceStats = foreach ($name in $services) {
    $serviceRows = @($sorted | Where-Object service -eq $name)
    $req = [long](($serviceRows | Measure-Object requests -Sum).Sum)
    $err = [long](($serviceRows | Measure-Object errors -Sum).Sum)
    $costs = @($serviceRows | Where-Object { $null -ne $_.cost_usd })
    $latencies = @($serviceRows | Where-Object { $null -ne $_.p95_ms })
    [pscustomobject]@{
      service = $name; region = $serviceRows[0].region; requests = $req; errors = $err
      error_rate = if ($req) { [math]::Round(100 * $err / $req, 3) } else { 0 }
      avg_p95_ms = if ($latencies.Count) { [math]::Round((($latencies | Measure-Object p95_ms -Average).Average), 0) } else { $null }
      cost_usd = [math]::Round((($costs | Measure-Object cost_usd -Sum).Sum), 2)
      days = $serviceRows.Count
    }
  }
  $topRisk = @($serviceStats | Sort-Object error_rate -Descending)[0]
  return [pscustomobject]@{
    rows = $sorted; services = $services; summary = [pscustomobject]@{
      total_requests = $totalRequests; total_errors = $totalErrors
      error_rate = if ($totalRequests) { [math]::Round(100 * $totalErrors / $totalRequests, 3) } else { 0 }
      total_cost_usd = $totalCost; latest_date = $latestDate; latest_p95_ms = $latestP95
      latest_error_rate = if ($latestRequests) { [math]::Round(100 * $latestErrors / $latestRequests, 3) } else { 0 }
      duplicate_rows_removed = $duplicates; invalid_costs_excluded = $invalidCosts
    }; service_stats = @($serviceStats); leading_risk = $topRisk
  }
}
