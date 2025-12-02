#!/usr/bin/env bash
set -euo pipefail

if ! command -v gh >/dev/null; then
  echo "❌ GitHub CLI (gh) non installé. Voir https://cli.github.com/"
  exit 1
fi

# Récupère owner/name à partir du remote "origin"
REPO_URL="$(git remote get-url origin 2>/dev/null || true)"
if [[ -z "${REPO_URL}" ]]; then
  echo "❌ Aucun remote 'origin' détecté."
  exit 1
fi

# Normalise URLs SSH/HTTPS -> owner/name
if [[ "${REPO_URL}" == git@github.com:* ]]; then
  OWNER_NAME="${REPO_URL#git@github.com:}"
  OWNER_NAME="${OWNER_NAME%.git}"
else
  OWNER_NAME="${REPO_URL#https://github.com/}"
  OWNER_NAME="${OWNER_NAME%.git}"
fi

echo "🧩 Marque le repo comme Template: ${OWNER_NAME}"
gh repo edit "${OWNER_NAME}" --template true
echo "✅ Repo converti en Template."
