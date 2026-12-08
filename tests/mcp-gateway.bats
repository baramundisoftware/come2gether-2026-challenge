#!/usr/bin/env bats
# mcp-gateway.bats — MCP Gateway Erreichbarkeit + Tools

load helpers/setup

setup_file() {
  wait_for_all_healthy 180
}

MCP_ACCEPT="Accept: application/json, text/event-stream"
MCP_CT="Content-Type: application/json"
MCP_INIT='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"test","version":"1.0"}}}'

@test "MCP: /endpoints/mcp antwortet auf initialize" {
  run curl -fsS -X POST "${GATEWAY_URL}/endpoints/mcp" \
    -H "$MCP_CT" -H "$MCP_ACCEPT" -d "$MCP_INIT"
  [ "$status" -eq 0 ]
  echo "$output" | grep -q '"serverInfo"'
}

@test "MCP: /jobs/mcp antwortet auf initialize" {
  run curl -fsS -X POST "${GATEWAY_URL}/jobs/mcp" \
    -H "$MCP_CT" -H "$MCP_ACCEPT" -d "$MCP_INIT"
  [ "$status" -eq 0 ]
  echo "$output" | grep -q '"serverInfo"'
}

@test "MCP: /compliance/mcp antwortet auf initialize" {
  run curl -fsS -X POST "${GATEWAY_URL}/compliance/mcp" \
    -H "$MCP_CT" -H "$MCP_ACCEPT" -d "$MCP_INIT"
  [ "$status" -eq 0 ]
  echo "$output" | grep -q '"serverInfo"'
}

@test "MCP: alle 13 Domains antworten auf initialize" {
  local d
  for d in activedirectory assets compliance defensecontrol endpoints groups jobs \
           operatingsystems servermanagement software universaldynamicgroups \
           updatemanagement variables; do
    mcp_request "$d" initialize | jq -e '.result.serverInfo.name' >/dev/null \
      || { echo "Domain $d antwortet nicht"; return 1; }
  done
}

@test "MCP: Gateway hat das bMS-Release 26R1 vom Mock erkannt" {
  run docker logs c2g-gateway
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "release 26R1"
}

# Die Tool-Namen, die die Sticky Notes in Workflow 3 nennen, muessen existieren.
@test "MCP: in Workflow 3 genannte Endpoint-Tools existieren" {
  run mcp_tool_names endpoints
  [ "$status" -eq 0 ]
  for t in list_endpoints get_endpoint list_logical_groups list_unmanaged_endpoints; do
    echo "$output" | grep -qx "$t" || { echo "fehlt: $t"; return 1; }
  done
}

@test "MCP: in Workflow 3 genannte Job-Tools existieren" {
  run mcp_tool_names jobs
  [ "$status" -eq 0 ]
  for t in list_job_definitions list_job_instances list_job_instances_by_endpoint list_job_folders; do
    echo "$output" | grep -qx "$t" || { echo "fehlt: $t"; return 1; }
  done
}

@test "MCP: in Workflow 3 genannte Compliance-Tools existieren" {
  run mcp_tool_names compliance
  [ "$status" -eq 0 ]
  for t in list_vulnerabilities list_detected_vulnerabilities list_detected_rule_violations list_mobile_device_rules; do
    echo "$output" | grep -qx "$t" || { echo "fehlt: $t"; return 1; }
  done
}

@test "MCP: Gateway bietet nur lesende Tools an" {
  run mcp_tool_names jobs
  [ "$status" -eq 0 ]
  ! echo "$output" | grep -qE '^(create|update|delete|start|run)_'
}

@test "MCP: list_endpoints liefert Windows-Endpoints aus dem Mock" {
  run mcp_request endpoints tools/call '{"name":"list_endpoints","arguments":{"type":"WindowsEndpoint"}}'
  [ "$status" -eq 0 ]
  [ "$(echo "$output" | jq -r '.result.isError // false')" = "false" ]
  local total
  total=$(echo "$output" | jq -r '.result.content[0].text | fromjson | .totalItems')
  [ "$total" -ge 5 ]
}

@test "MCP: list_job_definitions liefert Jobs aus dem Mock" {
  run mcp_request jobs tools/call '{"name":"list_job_definitions","arguments":{}}'
  [ "$status" -eq 0 ]
  local total
  total=$(echo "$output" | jq -r '.result.content[0].text | fromjson | .totalItems')
  [ "$total" -ge 1 ]
}

# n8n erreicht den Gateway als http://mcp-gateway:3001 (Host-Header mcp-gateway).
# Gateway >=26.1.9 beantwortet das nur, wenn MCP_GATEWAY_ALLOWED_HOSTS ihn nennt.
@test "MCP: n8n erreicht den Gateway unter mcp-gateway:3001" {
  run docker exec c2g-n8n curl -fsS -X POST "http://mcp-gateway:3001/endpoints/mcp" \
    -H "$MCP_CT" -H "$MCP_ACCEPT" -d "$MCP_INIT"
  [ "$status" -eq 0 ]
  echo "$output" | grep -q '"serverInfo"'
}

@test "MCP: unbekannter Host-Name wird abgewiesen (403)" {
  run curl -sS -o /dev/null -w '%{http_code}' -X POST "${GATEWAY_URL}/endpoints/mcp" \
    -H "Host: evil.example" -H "$MCP_CT" -H "$MCP_ACCEPT" -d "$MCP_INIT"
  [ "$output" = "403" ]
}
