#!/usr/bin/env bash
set -euo pipefail

echo "🔎 Checking prerequisites..."
command -v hugo >/dev/null || { echo "❌ hugo manquant. Installe Hugo Extended."; exit 1; }
command -v go >/dev/null   || { echo "❌ go manquant. Installe Go (requis pour Hugo Modules)."; exit 1; }

REPO_MODULE="${1:-}" # ex: github.com/wilonweb/Documentation-Template
if [[ -z "${REPO_MODULE}" ]]; then
  echo "ℹ️  Usage: $0 github.com/<user>/<repo>"
  exit 1
fi

echo "🚀 Initialisation du site Hugo (dans le dossier courant)"
hugo new site . --force

echo "🔧 Init Hugo Modules: $REPO_MODULE"
hugo mod init "$REPO_MODULE"

echo "📝 Écriture hugo.toml (baseURL=/)"
cat > hugo.toml <<'EOF'
baseURL = '/'
languageCode = 'fr'
title = 'Ma Doc'
enableRobotsTXT = true
enableGitInfo = true

[module]
  [[module.imports]]
    path = "github.com/imfing/hextra"

[params]
  description = "Documentation du projet"
  navbar_brand = "Ma Doc"
  showEditLink = true
  enableSearch = true

[markup]
  [markup.goldmark.renderer]
    unsafe = true
  [markup.highlight]
    style = "github"
EOF

echo "📦 Récupération thème + vendor"
hugo mod get github.com/imfing/hextra@latest
hugo mod tidy
hugo mod vendor

echo "✅ Done. Lancez: hugo server -D"
