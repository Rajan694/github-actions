#!/usr/bin/env bash
# Quick local check: find your chat ID, then send a test message.
#   ./test-telegram.sh            -> prints chat IDs from recent messages to the bot
#   ./test-telegram.sh CHAT_ID    -> sends a test message to CHAT_ID
set -euo pipefail

read -rsp "Telegram Bot Token: " TOKEN; echo
API="https://api.telegram.org/bot${TOKEN}"

if [[ -z "${1:-}" ]]; then
  echo "Send /start to your bot first. Chat IDs seen:"
  curl -s "$API/getUpdates" | grep -o '"chat":{"id":-\?[0-9]*' | sort -u | grep -o -- '-\?[0-9]*$'
else
  curl --fail-with-body -s -X POST "$API/sendMessage" \
    --data-urlencode "chat_id=$1" \
    --data-urlencode "text=✅ GitHub → Telegram test OK" >/dev/null
  echo "Sent. Check Telegram."
fi
