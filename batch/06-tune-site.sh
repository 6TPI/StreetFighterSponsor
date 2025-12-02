#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(pwd)"
HUGO_TOML="${ROOT_DIR}/hugo.toml"
MENUS_DIR="${ROOT_DIR}/config/_default"
MENUS_FILE="${MENUS_DIR}/menus.toml"

[[ -f "$HUGO_TOML" ]] || { echo "❌ Lance ce script à la racine (hugo.toml introuvable)."; exit 1; }
mkdir -p "$MENUS_DIR"

backup_file() { cp -f "$1" "$1.bak"; echo "💾 Backup → $1.bak"; }

ensure_params_block() {
  grep -qE '^\s*\[params\]\s*$' "$HUGO_TOML" || { echo -e "\n[params]" >> "$HUGO_TOML"; }
}

set_param_kv() {
  # set_param_kv KEY "value"
  local key="$1" val="$2"
  ensure_params_block
  if grep -qE "^\s*${key}\s*=" "$HUGO_TOML"; then
    sed -i "s|^\s*${key}\s*=.*$|${key} = ${val}|g" "$HUGO_TOML"
  else
    awk -v kv="${key} = ${val}" '
      BEGIN{done=0}
      { print $0
        if (!done && $0 ~ /^\s*\[params\]\s*$/) { print kv; done=1 }
      }' "$HUGO_TOML" > "$HUGO_TOML.tmp" && mv "$HUGO_TOML.tmp" "$HUGO_TOML"
  fi
}

set_top_kv() {
  # set_top_kv KEY "value"  (au niveau racine TOML, ex: languageCode)
  local key="$1" val="$2"
  if grep -qiE "^\s*${key}\s*=" "$HUGO_TOML"; then
    sed -i "s|^\s*${key}\s*=.*$|${key} = ${val}|I" "$HUGO_TOML"
  else
    echo "${key} = ${val}" | cat - "$HUGO_TOML" > "$HUGO_TOML.tmp" && mv "$HUGO_TOML.tmp" "$HUGO_TOML"
  fi
}

detect_repo() {
  local url
  url="$(git remote get-url origin 2>/dev/null || true)"
  [[ -n "$url" ]] || return 1
  if [[ "$url" == git@github.com:* ]]; then
    echo "${url#git@github.com:}" | sed 's/\.git$//'
  else
    echo "${url#https://github.com/}" | sed 's/\.git$//'
  fi
}

make_pages_baseurl() {
  local owner repo
  IFS='/' read -r owner repo <<<"$(detect_repo)"
  echo "https://${owner}.github.io/${repo}/"
}

generate_sidebar_from_docs() {
  # Parcourt content/docs et génère un menus.toml simple
  echo "🧭 Génération auto de la sidebar depuis content/docs/"
  backup_file "$MENUS_FILE" 2>/dev/null || true

  {
    echo '# Menu principal'
    echo '[[main]]'
    echo '  name = "Docs"'
    echo '  url = "/docs/"'
    echo '  weight = 1'
    echo
    echo '# Sidebar — générée automatiquement'
    shopt -s nullglob
    i=1
    for f in content/docs/*.md; do
      # extrait slug
      slug="$(basename "$f" .md)"
      [[ "$slug" == "_index" ]] && continue
      # essaye de récupérer le title depuis le front‑matter, sinon slug
      title="$(awk '/^title:/{sub(/^title:[[:space:]]*"?/,"",$0); sub(/"?[[:space:]]*$/,"",$0); print; exit}' "$f" || true)"
      [[ -z "$title" ]] && title="$slug"
      echo '[[sidebar]]'
      echo "  name = \"${title}\""
      echo "  url = \"/docs/${slug}/\""
      echo "  weight = $i"
      echo
      i=$((i+1))
    done
  } > "$MENUS_FILE"

  echo "✅ Sidebar écrite dans $MENUS_FILE"
}

configure_search() {
  echo "🔎 Configuration de la recherche Hextra"
  read -r -p "Activer la recherche ? (O/n) " ans; ans="${ans:-O}"
  if [[ "${ans,,}" =~ ^o|^y ]]; then
    read -r -p "Placeholder (ex: Rechercher...) : " ph
    ph="${ph:-Rechercher...}"
    backup_file "$HUGO_TOML"
    set_param_kv enableSearch "true"
    set_param_kv searchPlaceholder "\"${ph}\""
    echo "✅ enableSearch=true, searchPlaceholder=\"${ph}\""
  else
    backup_file "$HUGO_TOML"
    set_param_kv enableSearch "false"
    echo "✅ enableSearch=false"
  fi
}

configure_appearance() {
  echo "🎨 Apparence par défaut ?"
  select MODE in "light" "dark" "system"; do
    case "$MODE" in light|dark|system) break;; *) echo "Choix invalide";; esac
  done
  backup_file "$HUGO_TOML"
  set_param_kv colorScheme "\"$MODE\""
  set_param_kv defaultAppearance "\"$MODE\""
  echo "✅ colorScheme/defaultAppearance = $MODE"
}

configure_language() {
  read -r -p "Changer languageCode ? (o/N) " ans; ans="${ans:-N}"
  if [[ "${ans,,}" =~ ^o|^y ]]; then
    read -r -p "Code langue (ex: fr, en-us) : " lc
    lc="${lc:-fr}"
    backup_file "$HUGO_TOML"
    set_top_kv languageCode "'$lc'"
    echo "✅ languageCode = $lc"
  else
    echo "ℹ️  Langue inchangée."
  fi
}

configure_repo_links() {
  echo "🔗 Repo / Edit‑link"
  local owner_name repo_name repo_full
  repo_full="$(detect_repo || true)"
  if [[ -z "$repo_full" ]]; then
    read -r -p "Owner/Repo (ex: wilonweb/Documentation-Template) : " repo_full
  fi
  IFS='/' read -r owner_name repo_name <<<"$repo_full"

  local repoURL="https://github.com/${owner_name}/${repo_name}"
  local docsRepo="${repoURL}/tree/main/content"

  backup_file "$HUGO_TOML"
  set_param_kv repoURL "\"${repoURL}\""
  set_param_kv repoBranch "\"main\""
  set_param_kv docsRepo "\"${docsRepo}\""
  set_param_kv showEditLink "true"
  echo "✅ repoURL, repoBranch=main, docsRepo, showEditLink=true"
}

configure_baseurl_pages() {
  echo "🌐 baseURL pour GitHub Pages"
  local bu
  bu="$(make_pages_baseurl 2>/dev/null || true)"
  if [[ -z "$bu" ]]; then
    read -r -p "baseURL (ex: https://<user>.github.io/<repo>/) : " bu
  fi
  [[ -z "$bu" ]] && { echo "⛔ baseURL vide, annulé."; return; }
  backup_file "$HUGO_TOML"
  set_top_kv baseURL "\"$bu\""
  echo "✅ baseURL = $bu"
}

add_assets_placeholders() {
  echo "🖼️ Placeholders logo/favicon"
  mkdir -p static/img
  : > static/img/.keep
  backup_file "$HUGO_TOML"
  set_param_kv navbar_brand "\"Ma Doc\""   # texte
  # (Si tu veux un logo, tu pourras ajouter params.navbar_logo = "/img/logo.png" côté Hextra si supporté)
  echo "✅ static/img/ créé, navbar_brand défini (texte)."
}

while true; do
  echo
  echo "===== Hextra Tuning Menu ====="
  echo "1) Activer/configurer la recherche (placeholder)"
  echo "2) Apparence (light/dark/system)"
  echo "3) Langue (languageCode)"
  echo "4) Lier le repo + edit-link (repoURL/docsRepo)"
  echo "5) baseURL pour GitHub Pages"
  echo "6) Générer automatiquement la sidebar depuis content/docs/"
  echo "7) Ajouter placeholders assets (logo/favicon)"
  echo "8) Quitter"
  read -r -p "Choix: " c
  case "$c" in
    1) configure_search ;;
    2) configure_appearance ;;
    3) configure_language ;;
    4) configure_repo_links ;;
    5) configure_baseurl_pages ;;
    6) generate_sidebar_from_docs ;;
    7) add_assets_placeholders ;;
    8) echo "👋 Bye"; exit 0 ;;
    *) echo "Choix invalide";;
  esac
done
