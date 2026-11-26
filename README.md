# github-actions — GitHub Actions → Telegram notifications

One reusable workflow. Every repo calls it from a final `notify` job.

```
.github/workflows/telegram-notify.yml   reusable workflow (workflow_call)
scripts/set-telegram-secrets.sh         bulk-set secrets via gh CLI
scripts/test-telegram.sh                find chat ID / send test message
```

## Setup

1. **Bot**: Telegram, `@BotFather`, `/newbot`, copy token. Open bot, send `/start`.
2. **Chat ID + test**:
   ```bash
   chmod +x scripts/*.sh
   ./scripts/test-telegram.sh            # prints chat ID
   ./scripts/test-telegram.sh 123456789  # sends test message
   ```
3. **Central repo**: create `Rajan694/github-actions`, push this folder, tag:
   ```bash
   git init && git add . && git commit -m "feat: telegram notify workflow"
   git branch -M main
   git remote add origin git@github.com:Rajan694/github-actions.git
   git push -u origin main
   git tag v1 && git push origin v1
   ```
   If repo is **private**: Settings > Actions > General > Access >
   "Accessible from repositories owned by the user". Public repo needs nothing.
4. **Secrets** (`gh auth login` first):
   ```bash
   ./scripts/set-telegram-secrets.sh --user Rajan694   # personal account
   ./scripts/set-telegram-secrets.sh --org  YOUR-ORG        # organization
   ./scripts/set-telegram-secrets.sh --repo owner/new-repo  # one repo later
   ```
5. **Hook up workflows**: add this job at the end of `jobs:` in each workflow.
   `needs:` must list every other job ID; point `is_deployment:` at your
   deploy job or set it to `false`.
   ```yaml
     notify:
       name: Telegram Notification
       if: always()
       needs: [build, test, deploy]
       uses: Rajan694/github-actions/.github/workflows/telegram-notify.yml@v1
       with:
         status: ${{ contains(needs.*.result, 'failure') && 'failure' || contains(needs.*.result, 'cancelled') && 'cancelled' || 'success' }}
         workflow_name: ${{ github.workflow }}
         repository: ${{ github.repository }}
         branch: ${{ github.head_ref || github.ref_name }}
         commit: ${{ github.event.pull_request.head.sha || github.sha }}
         run_url: ${{ github.server_url }}/${{ github.repository }}/actions/runs/${{ github.run_id }}
         actor: ${{ github.actor }}
         is_deployment: ${{ needs.deploy.result == 'success' }}
       secrets:
         TELEGRAM_BOT_TOKEN: ${{ secrets.TELEGRAM_BOT_TOKEN }}
         TELEGRAM_CHAT_ID: ${{ secrets.TELEGRAM_CHAT_ID }}
   ```
6. **Test**: run via `workflow_dispatch` (success), add `exit 1` (failure),
   cancel a run (cancelled).

## gh CLI without sudo (Linux)

```bash
VER=$(curl -s https://api.github.com/repos/cli/cli/releases/latest | grep -o '"tag_name": *"v[^"]*' | grep -o '[0-9.]*$')
curl -sL "https://github.com/cli/cli/releases/download/v${VER}/gh_${VER}_linux_amd64.tar.gz" | tar xz -C /tmp
mkdir -p ~/.local/bin && cp "/tmp/gh_${VER}_linux_amd64/bin/gh" ~/.local/bin/
export PATH="$HOME/.local/bin:$PATH"   # add to ~/.bashrc
gh --version
```

## Notes

- No job-level `continue-on-error` on the `notify` job: GitHub rejects it on
  jobs that use `uses:`. Errors are swallowed inside the reusable workflow.
- Fork PRs get no secrets: notify step logs a warning and exits 0.
- Every new repo / new workflow must add the `notify` job + secrets.
- Pin `@v1` to a commit SHA for stricter supply-chain safety.
- Never commit the bot token. Rotate via BotFather `/revoke` if leaked.
