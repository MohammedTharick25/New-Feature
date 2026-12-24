$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'data.ps1')
$port = 5173
if (-not [string]::IsNullOrWhiteSpace($env:PORT)) { $port = [int]$env:PORT }
$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, $port)
$listener.Start()
Write-Host "Service Atlas is listening on port $port"
Write-Host 'Press Ctrl+C to stop.'

try {
  while ($true) {
    $client = $listener.AcceptTcpClient()
    try {
      $stream = $client.GetStream()
      $reader = [System.IO.StreamReader]::new($stream, [System.Text.Encoding]::ASCII, $false, 1024, $true)
      $requestLine = $reader.ReadLine()
      while ($null -ne ($header = $reader.ReadLine()) -and $header.Length -gt 0) { }
      $requestPath = if ($requestLine) { ($requestLine -split ' ')[1] -split '\?' | Select-Object -First 1 } else { '/' }
      $status = '200 OK'
      if ($requestPath -eq '/api/usage') {
        $body = Get-DashboardData -DataPath (Join-Path $PSScriptRoot 'service-usage.json') | ConvertTo-Json -Depth 8 -Compress
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($body)
        $contentType = 'application/json; charset=utf-8'
      } else {
        $relative = if ($requestPath -eq '/') { 'index.html' } else { $requestPath.TrimStart('/') }
        $file = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot $relative))
        if (-not $file.StartsWith($PSScriptRoot, [System.StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
          $status = '404 Not Found'; $bytes = [System.Text.Encoding]::UTF8.GetBytes('Not found'); $contentType = 'text/plain; charset=utf-8'
        } else {
          $extension = [System.IO.Path]::GetExtension($file)
          $contentType = switch ($extension.ToLowerInvariant()) {
            '.css' { 'text/css; charset=utf-8' }
            '.js' { 'text/javascript; charset=utf-8' }
            '.svg' { 'image/svg+xml' }
            '.png' { 'image/png' }
            '.webmanifest' { 'application/manifest+json; charset=utf-8' }
            default { 'text/html; charset=utf-8' }
          }
          $bytes = [System.IO.File]::ReadAllBytes($file)
        }
      }
      $head = "HTTP/1.1 $status`r`nContent-Type: $contentType`r`nContent-Length: $($bytes.Length)`r`nConnection: close`r`nCache-Control: no-store`r`n`r`n"
      $headBytes = [System.Text.Encoding]::ASCII.GetBytes($head)
      $stream.Write($headBytes, 0, $headBytes.Length)
      $stream.Write($bytes, 0, $bytes.Length)
      $stream.Flush()
    } catch {
      Write-Warning $_.Exception.Message
    } finally {
      if ($client) { $client.Close() }
    }
  }
} finally {
  $listener.Stop()
}
