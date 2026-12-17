; mIRC Local Bridge Client for proset-legacy-bridge
alias proset_ping {
  var %msg = $iif($1-, $1-, MIRC_HEARTBEAT $nick $server)
  set %proset.payload %msg
  sockclose proset_http
  sockopen proset_http 127.0.0.1 8080
}

on *:SOCKOPEN:proset_http:{
  if ($sockerr) {
    echo -a [PROSet Bridge] Connection failed (is proset-bridge.ps1 running?)
    return
  }
  var %body = %proset.payload
  sockwrite -n $sockname POST /api/mirc HTTP/1.1
  sockwrite -n $sockname Host: localhost:8080
  sockwrite -n $sockname Content-Type: text/plain
  sockwrite -n $sockname Content-Length: $len(%body)
  sockwrite -n $sockname Connection: close
  sockwrite -n $sockname
  sockwrite -n $sockname %body
}

on *:SOCKREAD:proset_http:{
  var %data
  sockread %data
  if (*"status"* iswm %data) {
    echo -a [PROSet Bridge] Synced: %data
  }
}
