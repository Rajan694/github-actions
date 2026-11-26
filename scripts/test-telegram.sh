#!/usr/bin/env bash
# Quick local check: find your chat ID, then send a test message.
#   ./test-telegram.sh            -> prints chat IDs from recent messages to the bot
#   ./test-telegram.sh CHAT_ID    -> sends a test message to CHAT_ID
set -euo pipefail

read -rsp "Telegram Bot Token: " TOKEN; echo
# Pasting into a hidden prompt can add bracketed-paste markers or whitespace.
TOKEN=${TOKEN//$'\e[200~'/}; TOKEN=${TOKEN//$'\e[201~'/}
TOKEN=$(printf '%s' "$TOKEN" | tr -d '[:space:]')
if [[ ! "$TOKEN" =~ ^[0-9]+:[A-Za-z0-9_-]{30,}$ ]]; then
  echo "That doesn't look like a bot token (expected 123456789:AAH...). Got ${#TOKEN} characters."
  exit 1
fi
API="https://api.telegram.org/bot${TOKEN}"

if [[ -z "${1:-}" ]]; then
  RESP=$(curl -sS -m 20 "$API/getUpdates") || { echo "Can't reach api.telegram.org (curl exit $?). Your network may block it; try phone hotspot/VPN. GitHub's runners are not affected."; exit 1; }
  if [[ "$RESP" != *'"ok":true'* ]]; then
    echo "Telegram error: $RESP"
    exit 1
  fi
  IDS=$(printf '%s' "$RESP" | grep -o '"chat":{"id":-\?[0-9]*' | grep -o -- '-\?[0-9]*$' | sort -u || true)
  if [[ -z "$IDS" ]]; then
    echo "Token OK, but the bot has no new messages."
    WEBHOOK=$(curl -s "$API/getWebhookInfo" | grep -o '"url":"[^"]*"' || true)
    if [[ -n "$WEBHOOK" && "$WEBHOOK" != '"url":""' ]]; then
      echo "A webhook is set ($WEBHOOK), which blocks getUpdates. Remove it: curl -s \"\$API/deleteWebhook\""
    else
      echo "Open the bot in Telegram, send it any message (e.g. hi), then run this again."
    fi
    exit 1
  fi
  echo "Chat ID(s):"
  echo "$IDS"
else
  RESP=$(curl -sS -m 20 -X POST "$API/sendMessage" \
    --data-urlencode "chat_id=$1" \
    --data-urlencode "text=✅ GitHub → Telegram test OK") || { echo "Can't reach api.telegram.org (curl exit $?). Your network may block it; try phone hotspot/VPN. GitHub's runners are not affected."; exit 1; }
  if [[ "$RESP" != *'"ok":true'* ]]; then
    echo "Telegram error: $RESP"
    exit 1
  fi
  echo "Sent. Check Telegram."
fi
