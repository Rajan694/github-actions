#!/usr/bin/env bash
# Push TELEGRAM_BOT_TOKEN + TELEGRAM_CHAT_ID as Actions secrets.
#
# Usage:
#   ./set-telegram-secrets.sh --user Rajan694   # every non-archived, non-fork repo you own
#   ./set-telegram-secrets.sh --org  YOUR-ORG        # one org secret, visible to all org repos
#   ./set-telegram-secrets.sh --repo owner/name      # single repo (e.g. a new one later)
#
# Needs: gh CLI, logged in (`gh auth login`) with admin rights on the repos.
set -euo pipefail

MODE="${1:-}"
TARGET="${2:-}"
if [[ -z "$MODE" || -z "$TARGET" ]]; then
  sed -n '2,9p' "$0"; exit 1
fi

command -v gh >/dev/null || { echo "gh CLI not found"; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "Run: gh auth login"; exit 1; }

read -rsp "Telegram Bot Token: " TELEGRAM_BOT_TOKEN; echo
read -rp  "Telegram Chat ID:   " TELEGRAM_CHAT_ID

# Pasting into a hidden prompt can add bracketed-paste markers or whitespace.
clean() { local v=${1//$'\e[200~'/}; v=${v//$'\e[201~'/}; printf '%s' "$v" | tr -d '[:space:]'; }
TELEGRAM_BOT_TOKEN=$(clean "$TELEGRAM_BOT_TOKEN")
TELEGRAM_CHAT_ID=$(clean "$TELEGRAM_CHAT_ID")
[[ "$TELEGRAM_BOT_TOKEN" =~ ^[0-9]+:[A-Za-z0-9_-]{30,}$ ]] || { echo "Token doesn't look like 123456789:AAH..."; exit 1; }
[[ "$TELEGRAM_CHAT_ID" =~ ^-?[0-9]+$ ]] || { echo "Chat ID must be a number"; exit 1; }
if ME=$(curl -s -m 20 "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/getMe"); then
  [[ "$ME" == *'"ok":true'* ]] || { echo "Telegram rejected the token. Copy it again from @BotFather."; exit 1; }
else
  echo "Warning: can't reach api.telegram.org to check the token (network block?). Setting it anyway."
fi

set_repo() {
  local repo="$1"
  echo "-> $repo"
  printf '%s' "$TELEGRAM_BOT_TOKEN" | gh secret set TELEGRAM_BOT_TOKEN --repo "$repo"
  printf '%s' "$TELEGRAM_CHAT_ID"   | gh secret set TELEGRAM_CHAT_ID   --repo "$repo"
}

case "$MODE" in
  --user)
    count=0
    while IFS= read -r repo; do
      set_repo "$repo" || echo "   FAILED (no admin rights?)"
      count=$((count + 1))
    done < <(gh repo list "$TARGET" --source --no-archived --limit 1000 \
               --json nameWithOwner --jq '.[].nameWithOwner')
    echo "Done: $count repos."
    ;;
  --org)
    # Note: on GitHub Free, org secrets are NOT available to private repos.
    printf '%s' "$TELEGRAM_BOT_TOKEN" | gh secret set TELEGRAM_BOT_TOKEN --org "$TARGET" --visibility all
    printf '%s' "$TELEGRAM_CHAT_ID"   | gh secret set TELEGRAM_CHAT_ID   --org "$TARGET" --visibility all
    echo "Done: org secrets set for $TARGET."
    ;;
  --repo)
    set_repo "$TARGET"
    ;;
  *)
    sed -n '2,9p' "$0"; exit 1
    ;;
esac

unset TELEGRAM_BOT_TOKEN TELEGRAM_CHAT_ID
