#!/usr/bin/env bats
# smoke.bats — Container-Startup + Healthchecks

load helpers/setup

setup_file() {
  # Stelle sicher, dass Container laufen
  $COMPOSE up -d 2>/dev/null || true
  wait_for_all_healthy 180
  bootstrap_n8n_api_key
}

@test "bconnect-mock ist healthy" {
  run curl -fsS "${MOCK_URL}/health"
  [ "$status" -eq 0 ]
  echo "$output" | grep -q '"status"'
}

@test "bconnect-mock: BMS Version ist 26r1" {
  run curl -fsS "${MOCK_URL}/health"
  [ "$status" -eq 0 ]
  echo "$output" | grep -qi '26r1'
}

@test "bconnect-mock: Profil ist standard-readwrite" {
  run curl -fsS "${MOCK_URL}/health"
  [ "$status" -eq 0 ]
  echo "$output" | grep -qi 'standard-readwrite'
}

@test "mcp-gateway ist healthy" {
  run curl -fsS "${GATEWAY_URL}/health"
  [ "$status" -eq 0 ]
  [ "$(echo "$output" | jq -r '.status')" = "ok" ]
}

# /health nennt seit Gateway 26.2 keine Domains mehr: pruefen per MCP initialize.
@test "mcp-gateway: endpoints Domain registriert" {
  run mcp_request endpoints initialize
  [ "$status" -eq 0 ]
  echo "$output" | jq -e '.result.serverInfo.name' >/dev/null
}

@test "mcp-gateway: jobs Domain registriert" {
  run mcp_request jobs initialize
  [ "$status" -eq 0 ]
  echo "$output" | jq -e '.result.serverInfo.name' >/dev/null
}

@test "mcp-gateway: compliance Domain registriert" {
  run mcp_request compliance initialize
  [ "$status" -eq 0 ]
  echo "$output" | jq -e '.result.serverInfo.name' >/dev/null
}

@test "n8n ist healthy" {
  run curl -fsS "${N8N_URL}/healthz"
  [ "$status" -eq 0 ]
}

# Der Mock (>=0.4) beantwortet Routen nur unter ihrem Modul-Praefix, wie ein echtes bMS.
@test "bconnect-mock: WindowsEndpoints liefert Daten" {
  run curl -fsS "${MOCK_URL}/bconnect/endpoints/v2.0/WindowsEndpoints"
  [ "$status" -eq 0 ]
  local count
  count=$(echo "$output" | jq '.data | length')
  [ "$count" -ge 5 ]
}

@test "bconnect-mock: installierte Windows-Software liefert Daten" {
  run curl -fsS "${MOCK_URL}/bconnect/software/v2.0/InstalledWindowsSoftware"
  [ "$status" -eq 0 ]
  local count
  count=$(echo "$output" | jq '.data | length')
  [ "$count" -ge 1 ]
}

@test "kein Container hat Status exited" {
  run $COMPOSE ps
  [ "$status" -eq 0 ]
  ! echo "$output" | grep -qi "exit"
}
