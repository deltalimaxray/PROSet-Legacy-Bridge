#
#  copyright © Google A.I.
# Windows PowerShell HTTP/WLAN
#  also with thanks, please 'keep' distance - do not entangle.. 
#
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:8080/")
$listener.Start()
Write-Host "PROSet Local Bridge active at http://localhost:8080/ (Ctrl+C to stop)"

while ($listener.IsListening) {
    $context = $listener.GetContext()
    $request = $context.Request
    $response = $context.Response
    $response.Headers.Add("Access-Control-Allow-Origin", "*")

    if ($request.Url.LocalPath -eq "/api/wifi") {
        $interfaces = (netsh wlan show interfaces) -join "`n"
        $networks = (netsh wlan show networks mode=bssid) -join "`n"
        $drivers = (netsh wlan show drivers) -join "`n"
        
        $payload = @{
            interfaces = $interfaces
            networks = $networks
            drivers = $drivers
        } | ConvertTo-Json -Depth 2

        $buffer = [System.Text.Encoding]::UTF8.GetBytes($payload)
        $response.ContentType = "application/json"
        $response.OutputStream.Write($buffer, 0, $buffer.Length)
    }
    $http = New-Object System.Net.HttpListener
$http.Prefixes.Add("http://localhost:8080/")
$http.Start()

$mircLog = "$PSScriptRoot\mirc-bridge.log"
if (-not (Test-Path $mircLog)) { New-Item -Path $mircLog -ItemType File | Out-Null }

Write-Host "====================================================" -ForegroundColor Cyan
Write-Host " Intel PROSet Legacy Bridge + mIRC Relay Running" -ForegroundColor Cyan
Write-Host " UI URL : http://localhost:8080/" -ForegroundColor Green
Write-Host " Press Ctrl+C to stop." -ForegroundColor Yellow
Write-Host "====================================================" -ForegroundColor Cyan

while ($http.IsListening) {
    $ctx = $http.GetContext()
    $req = $ctx.Request
    $res = $ctx.Response
    $res.Headers.Add("Access-Control-Allow-Origin", "*")
    $res.Headers.Add("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
    $res.Headers.Add("Access-Control-Allow-Headers", "Content-Type")

    if ($req.HttpMethod -eq "OPTIONS") {
        $res.StatusCode = 200
        $res.Close()
        continue
    }

    $path = $req.Url.LocalPath
    $output = ""
    $contentType = "application/json"

    switch ($path) {
        "/" {
            $htmlPath = Join-Path (Split-Path $PSScriptRoot -Parent) "web\index.html"
            if (Test-Path $htmlPath) {
                $output = Get-Content $htmlPath -Raw -Encoding UTF8
                $contentType = "text/html; charset=utf-8"
            } else {
                $output = "<h1>Missing web/index.html</h1>"
                $contentType = "text/html"
            }
        }
        "/api/wifi" {
            $iface = (netsh wlan show interfaces) -join "`n"
            $nets  = (netsh wlan show networks mode=bssid) -join "`n"
            $drv   = (netsh wlan show drivers) -join "`n"
            $mirc  = (Get-Content $mircLog -Tail 20) -join "`n"
            $output = @{
                interfaces = $iface
                networks   = $nets
                drivers    = $drv
                mirc_feed  = $mirc
            } | ConvertTo-Json -Depth 3
        }
        "/api/wireshark" {
            $wsPaths = @(
                "$env:ProgramFiles\Wireshark\Wireshark.exe",
                "${env:ProgramFiles(x86)}\Wireshark\Wireshark.exe"
            )
            $exe = $wsPaths | Where-Object { Test-Path $_ } | Select-Object -First 1
            $filter = 'wlan.fc.type == 0 && (wlan.fc.type_subtype == 0x08 || wlan.fc.type_subtype == 0x05)'
            if ($exe) {
                Start-Process $exe -ArgumentList "-Y", "`"$filter`""
                $output = @{ status = "launched"; path = $exe } | ConvertTo-Json
            } else {
                $output = @{ status = "not_found"; message = "Wireshark.exe not found in Program Files" } | ConvertTo-Json
            }
        }
        "/api/mirc" {
            $reader = New-Object System.IO.StreamReader($req.InputStream)
            $body = $reader.ReadToEnd()
            $stamp = Get-Date -Format "HH:mm:ss"
            Add-Content -Path $mircLog -Value "[$stamp] $body"
            $output = @{ status = "logged"; entry = "[$stamp] $body" } | ConvertTo-Json
        }
        default {
            $res.StatusCode = 404
            $output = '{"error":"Not Found"}'
        }
    }

    $bytes = [System.Text.Encoding]::UTF8.GetBytes($output)
    $res.ContentType = $contentType
    $res.OutputStream.Write($bytes, 0, $bytes.Length)
    $res.Close()
}
    $response.Close()
}
