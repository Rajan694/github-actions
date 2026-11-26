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
