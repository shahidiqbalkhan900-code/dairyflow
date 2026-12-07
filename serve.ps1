# DairyFlow Pro - local PWA server
# Serves this folder at http://localhost:8787 (or the next free port).
# No admin rights, no Python/Node, no internet required.
param(
  [int]$Port = 8787,
  [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'
$root = [System.IO.Path]::GetFullPath((Split-Path -Parent $MyInvocation.MyCommand.Path))

$mime = @{
  '.html'       = 'text/html; charset=utf-8'
  '.htm'        = 'text/html; charset=utf-8'
  '.css'        = 'text/css; charset=utf-8'
  '.js'         = 'text/javascript; charset=utf-8'
  '.json'       = 'application/json; charset=utf-8'
  '.webmanifest'= 'application/manifest+json; charset=utf-8'
  '.png'        = 'image/png'
  '.jpg'        = 'image/jpeg'
  '.jpeg'       = 'image/jpeg'
  '.gif'        = 'image/gif'
  '.svg'        = 'image/svg+xml'
  '.ico'        = 'image/x-icon'
  '.woff'       = 'font/woff'
  '.woff2'      = 'font/woff2'
  '.txt'        = 'text/plain; charset=utf-8'
  '.md'         = 'text/markdown; charset=utf-8'
}

$listener = $null
$chosen = 0
foreach ($p in $Port..($Port + 10)) {
  try {
    $candidate = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, $p)
    $candidate.Start()
    $listener = $candidate
    $chosen = $p
    break
  } catch {
    if ($candidate) { try { $candidate.Stop() } catch {} }
  }
}
if (-not $listener) {
  Write-Host "Could not start a local server on ports $Port-$($Port + 10)." -ForegroundColor Red
  exit 1
}

$url = "http://localhost:$chosen/"
Write-Host ""
Write-Host "  DairyFlow Pro is running at:  $url" -ForegroundColor Green
Write-Host "  A browser window should open. Click the Install button in the" -ForegroundColor Gray
Write-Host "  app bar (or the install icon in the address bar), then confirm." -ForegroundColor Gray
Write-Host "  Keep this window open until installation finishes." -ForegroundColor Gray
Write-Host "  After installing you can close it; the app works offline." -ForegroundColor Gray
Write-Host "  Press Ctrl+C to stop the server." -ForegroundColor Gray
Write-Host ""

function Open-AppBrowser([string]$address) {
  $candidates = New-Object System.Collections.Generic.List[string]
  if ($env:ProgramFiles) {
    $candidates.Add((Join-Path $env:ProgramFiles 'Google\Chrome\Application\chrome.exe'))
    $candidates.Add((Join-Path $env:ProgramFiles 'Microsoft\Edge\Application\msedge.exe'))
  }
  if (${env:ProgramFiles(x86)}) {
    $candidates.Add((Join-Path ${env:ProgramFiles(x86)} 'Google\Chrome\Application\chrome.exe'))
    $candidates.Add((Join-Path ${env:ProgramFiles(x86)} 'Microsoft\Edge\Application\msedge.exe'))
  }
  if ($env:LOCALAPPDATA) {
    $candidates.Add((Join-Path $env:LOCALAPPDATA 'Google\Chrome\Application\chrome.exe'))
  }
  foreach ($exe in $candidates) {
    if ($exe -and (Test-Path -LiteralPath $exe)) {
      Start-Process -FilePath $exe -ArgumentList @('--new-window', $address) | Out-Null
      return
    }
  }
  Start-Process $address | Out-Null
}

if (-not $NoBrowser) { Open-AppBrowser $url }

function Send-Response($stream, [int]$code, [string]$reason, [string]$contentType, [byte[]]$body, [string]$extraHeaders = '') {
  $header = "HTTP/1.1 $code $reason`r`n" +
            "Content-Type: $contentType`r`n" +
            "Content-Length: $($body.Length)`r`n" +
            "Cache-Control: no-cache`r`n" +
            "Connection: close`r`n" +
            $extraHeaders +
            "`r`n"
  $headerBytes = [System.Text.Encoding]::ASCII.GetBytes($header)
  $stream.Write($headerBytes, 0, $headerBytes.Length)
  if ($body.Length -gt 0) { $stream.Write($body, 0, $body.Length) }
  $stream.Flush()
}

function Send-Text($stream, [int]$code, [string]$reason, [string]$text) {
  Send-Response $stream $code $reason 'text/plain; charset=utf-8' ([System.Text.Encoding]::UTF8.GetBytes($text))
}

try {
  while ($true) {
    $client = $listener.AcceptTcpClient()
    try {
      $client.NoDelay = $true
      $stream = $client.GetStream()
      $stream.ReadTimeout = 2000
      $stream.WriteTimeout = 15000

      # Read the request headers (max 32 KB) byte by byte until CRLFCRLF.
      $buffer = New-Object System.Collections.Generic.List[byte]
      $matched = 0
      while ($buffer.Count -lt 32768) {
        $b = $stream.ReadByte()
        if ($b -lt 0) { break }
        $buffer.Add([byte]$b)
        if (($matched -eq 0 -and $b -eq 13) -or ($matched -eq 1 -and $b -eq 10) -or
            ($matched -eq 2 -and $b -eq 13) -or ($matched -eq 3 -and $b -eq 10)) {
          $matched++
          if ($matched -eq 4) { break }
        } else {
          $matched = if ($b -eq 13) { 1 } else { 0 }
        }
      }
      if ($buffer.Count -eq 0) { continue }

      $headerText = [System.Text.Encoding]::ASCII.GetString($buffer.ToArray())
      $requestLine = ($headerText -split "`r`n")[0]
      $parts = $requestLine -split ' '
      if ($parts.Count -lt 2) { Send-Text $stream 400 'Bad Request' 'Bad request'; continue }
      $method = $parts[0].ToUpperInvariant()
      $rawPath = $parts[1]

      if ($method -ne 'GET' -and $method -ne 'HEAD') {
        Send-Text $stream 405 'Method Not Allowed' 'Only GET and HEAD are supported.'
        continue
      }

      $pathOnly = ($rawPath -split '\?')[0]
      try { $decoded = [System.Uri]::UnescapeDataString($pathOnly) } catch { $decoded = $pathOnly }
      if ([string]::IsNullOrWhiteSpace($decoded)) { $decoded = '/' }
      if ($decoded -eq '/') { $decoded = '/index.html' }

      $relative = $decoded.TrimStart('/') -replace '/', [System.IO.Path]::DirectorySeparatorChar
      $full = [System.IO.Path]::GetFullPath((Join-Path $root $relative))

      if (-not $full.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase)) {
        Send-Text $stream 403 'Forbidden' 'Forbidden'
        continue
      }
      if (Test-Path -LiteralPath $full -PathType Container) {
        $full = Join-Path $full 'index.html'
      }
      if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
        Send-Text $stream 404 'Not Found' "Not found: $decoded"
        Write-Host "  404  $decoded" -ForegroundColor DarkYellow
        continue
      }

      $ext = [System.IO.Path]::GetExtension($full).ToLowerInvariant()
      $contentType = if ($mime.ContainsKey($ext)) { $mime[$ext] } else { 'application/octet-stream' }
      $bytes = [System.IO.File]::ReadAllBytes($full)

      if ($ext -eq '.js' -or $ext -eq '.html' -or $ext -eq '.json' -or $ext -eq '.webmanifest') {
        Send-Response $stream 200 'OK' $contentType $bytes "Service-Worker-Allowed: /`r`n"
      } else {
        Send-Response $stream 200 'OK' $contentType $bytes
      }
      Write-Host "  200  $decoded" -ForegroundColor DarkGray
    } catch {
      $msg = $_.Exception.Message
      if ($msg -notmatch 'did not properly respond|transport connection|forcibly closed|closed by the remote host|timed out') {
        Write-Host "  !!   $msg" -ForegroundColor DarkYellow
      }
    } finally {
      try { $client.Close() } catch {}
    }
  }
} finally {
  try { $listener.Stop() } catch {}
  Write-Host "Server stopped." -ForegroundColor Gray
}
