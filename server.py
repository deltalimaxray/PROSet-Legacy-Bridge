#
#  copyright © Google A.I.
# Python HTTP/WLAN
#  also with thanks, please 'keep' distance - do not entangle.. 
#
import subprocess
from http.server import BaseHTTPRequestHandler, HTTPServer
import json

class WifiHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/api/scan':
            # Queries the Windows WLAN service directly
            output = subprocess.check_output(
                ['netsh', 'wlan', 'show', 'networks', 'mode=bssid'],
                encoding='cp850', errors='ignore'
            )
            self.send_response(200)
            self.send_header('Content-type', 'application/json')
            self.send_header('Access-Control-Allow-Origin', '*')
            self.end_headers()
            self.wfile.write(json.dumps({'raw_scan': output}).encode())

print("Intel PROSet Clone Bridge running on http://localhost:8080")
HTTPServer(('localhost', 8080), WifiHandler).serve_forever()
