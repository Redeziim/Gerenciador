#!/usr/bin/env bash
# Linha de status do Claude Code: modelo, uso do contexto e uso da cota.
#
# Configuração em .claude/settings.json:
#   "statusLine": {"type": "command", "command": "<caminho>/agentes/hooks/statusline.sh"}

jq -r '[
    (.model.display_name // empty),
    (.context_window.used_percentage | select(.) | "contexto \(floor)%"),
    (.rate_limits.five_hour.used_percentage | select(.) | "cota 5h \(floor)%"),
    (.rate_limits.seven_day.used_percentage | select(.) | "cota 7d \(floor)%")
  ] | join(" · ")'
exit 0
