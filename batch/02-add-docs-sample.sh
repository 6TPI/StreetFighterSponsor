#!/usr/bin/env bash
set -euo pipefail

echo "🧱 Ajout contenu de départ"
mkdir -p content/docs

cat > content/docs/_index.md <<'EOF'
---
title: "Documentation"
weight: 1
---
Bienvenue dans la documentation **Hextra**.
EOF

cat > content/docs/intro.md <<'EOF'
---
title: "Introduction"
weight: 1
---

Ceci est une page **Hextra**. 🎉

```mermaid
graph TD;
  A[Start] --> B{Choix}
  B -->|Oui| C[Chemin 1]
  B -->|Non| D[Chemin 2]
  EOF

cat > content/_index.md <<'EOF'
title: "Accueil"

→ Aller à la documentation

EOF

echo "✅ Pages ajoutées. Lancez: hugo server -D puis ouvrez /docs/"
