
---

### `batch/03-add-actions-pages.sh`
Ajoute le workflow GitHub Pages. Le `baseURL` est injecté dynamiquement (pas besoin de modifier `hugo.toml`).
```bash
#!/usr/bin/env bash
set -euo pipefail

echo "🛠️  Ajout du workflow GitHub Pages"
mkdir -p .github/workflows

cat > .github/workflows/deploy.yml <<'EOF'
name: Deploy Hugo (Hextra) to Pages
on:
  push: { branches: [ main ] }
  workflow_dispatch:

permissions:
  contents: read
  pages: write
  id-token: write

concurrency:
  group: "pages"
  cancel-in-progress: true

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: peaceiris/actions-hugo@v2
        with:
          hugo-version: 'latest'
          extended: true
      - name: Build
        env:
          HUGO_ENV: production
        run: |
          hugo --minify --baseURL "https://${{ github.repository_owner }}.github.io/${{ github.event.repository.name }}/"
      - uses: actions/upload-pages-artifact@v3
        with:
          path: ./public

  deploy:
    needs: build
    runs-on: ubuntu-latest
    environment:
      name: github-pages
      url: ${{ steps.deployment.outputs.page_url }}
    steps:
      - id: deployment
        uses: actions/deploy-pages@v4
EOF

echo "✅ Workflow ajouté. Sur GitHub: Settings → Pages → Build and deployment → GitHub Actions"
