#
#  copyright © Google A.I.
# Python Windows PowerShell HTTP/WLAN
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
    $response.Close()
}
