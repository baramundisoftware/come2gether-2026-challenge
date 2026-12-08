#!/usr/bin/env bats
# workflow-run.bats — Workflows 1 + 2 wirklich in n8n ausfuehren (gegen den Mock)
# und den erzeugten HTML-Report pruefen.

load helpers/setup

setup_file() {
  wait_for_all_healthy 180
  # Der Credential-Seed kann beim allerersten Start erst nach dem n8n-Start laufen.
  local i
  for i in $(seq 1 60); do
    docker exec c2g-n8n test -f /home/node/.n8n/.credential-seeded && break
    sleep 2
  done
  export WF01_RESULT="${BATS_FILE_TMPDIR}/wf01.json"
  export WF02_RESULT="${BATS_FILE_TMPDIR}/wf02.json"
  n8n_execute c2g-2026-wf-01 > "$WF01_RESULT"
  n8n_execute c2g-2026-wf-02 > "$WF02_RESULT"
}

# Text des HTML-Reports (ohne Tags) aus einem Ausfuehrungsergebnis
report_text() {
  jq -r '.data.resultData.runData | to_entries[]
         | select(.key | test("HTML|Report")) | .value[0].data.main[0][0].json.html // empty' "$1" \
    | perl -0777 -pe 's/<style.*?<\/style>//gs; s/<[^>]*>/ /g; s/\s+/ /g'
}

@test "Credential 'bConnect Mock (default)' ist angelegt" {
  run docker exec c2g-n8n test -f /home/node/.n8n/.credential-seeded
  [ "$status" -eq 0 ]
}

@test "Workflow 1 laeuft ohne Fehler" {
  [ -s "$WF01_RESULT" ]
  [ "$(jq -r '.data.resultData.error.message // "none"' "$WF01_RESULT")" = "none" ]
  [ "$(jq -r '[.data.resultData.runData[][0].executionStatus] | unique | join(",")' "$WF01_RESULT")" = "success" ]
}

@test "Workflow 1 holt 10 Windows-, 3 Linux-, 2 Mac-Endpoints" {
  [ "$(jq '.data.resultData.runData["Windows Endpoints"][0].data.main[0] | length' "$WF01_RESULT")" -eq 10 ]
  [ "$(jq '.data.resultData.runData["Linux Endpoints"][0].data.main[0] | length' "$WF01_RESULT")" -eq 3 ]
  [ "$(jq '.data.resultData.runData["Mac Endpoints"][0].data.main[0] | length' "$WF01_RESULT")" -eq 2 ]
}

@test "Workflow 1 Report: Plattformen erkannt, keine Platzhalter" {
  run report_text "$WF01_RESULT"
  echo "$output" | grep -q "10 Windows"
  echo "$output" | grep -q "3 Linux"
  echo "$output" | grep -q "2 Mac"
  ! echo "$output" | grep -qE "Unbekannt|undefined|NaN|\[object Object\]"
}

@test "Workflow 1 Report: Benutzer und Betriebssystem gefuellt" {
  run report_text "$WF01_RESULT"
  echo "$output" | grep -q "john.doe@company.com"
  echo "$output" | grep -q "Microsoft Windows 11 Enterprise 23H2"
  echo "$output" | grep -q "Ubuntu 22.04.3 LTS"
}

@test "Workflow 2 laeuft ohne Fehler" {
  [ -s "$WF02_RESULT" ]
  [ "$(jq -r '.data.resultData.error.message // "none"' "$WF02_RESULT")" = "none" ]
  [ "$(jq -r '[.data.resultData.runData[][0].executionStatus] | unique | join(",")' "$WF02_RESULT")" = "success" ]
}

@test "Workflow 2 Report: 10 Endpoints geprueft, VS Code als Warnung" {
  run report_text "$WF02_RESULT"
  echo "$output" | grep -q "10 Windows Endpoints"
  echo "$output" | grep -q "Nicht genehmigte Software: Visual Studio Code"
  ! echo "$output" | grep -qE "undefined|NaN|\[object Object\]"
}
