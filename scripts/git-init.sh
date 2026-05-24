#!/usr/bin/env bash
# Initialise the /opt/tn-bypass folder as a git repo and push it to
# github.com:dilescendol/miaw via the deploy key at ~/.ssh/vps_to_github.
# Idempotent — re-running just does another push.
set -euo pipefail
cd /opt/tn-bypass

# Force git to use the dedicated deploy key for any github.com remote.
# We don't want this to bleed into normal SSH sessions, so use the
# per-process GIT_SSH_COMMAND override.
export GIT_SSH_COMMAND="ssh -i $HOME/.ssh/vps_to_github -o StrictHostKeyChecking=accept-new -o IdentitiesOnly=yes"

if [ ! -d .git ]; then
	git init -b main
	git config user.name "tn-vps"
	git config user.email "tn@dilcendol.web.id"
	git remote add origin git@github.com:dilescendol/miaw.git
fi

# Refresh remote URL in case the script was edited or repo was renamed.
git remote set-url origin git@github.com:dilescendol/miaw.git

git add -A
# Allow re-running without changes — the commit step short-circuits.
if git diff --cached --quiet; then
	echo "(no staged changes — skipping commit)"
else
	STAMP=$(date +%Y-%m-%d_%H%M)
	git commit -m "tn-bypass snapshot $STAMP"
fi

echo "== current state =="
git log --oneline -n 5 || true
git status

echo "== pushing =="
# `+main:main` to force-overwrite if the GitHub side ever got out of
# sync; safe because this repo is meant to be a one-way mirror from
# the live VPS.
git push -u origin "+main:main"
echo "DONE"
