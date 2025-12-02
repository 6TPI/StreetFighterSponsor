#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(pwd)"
HUGO_TOML="${ROOT_DIR}/hugo.toml"
MENUS_DIR="${ROOT_DIR}/config/_default"
MENUS_FILE="${MENUS_DIR}/menus.toml"

echo "🔧 Configuration du menu et de l'apparence (Hextra)"
echo "📄 hugo.toml : ${HUGO_TOML}"
echo

# --- 0) Pré-checks ------------------------------------------------------------
if [[ ! -f "${HUGO_TOML}" ]]; then
  echo "❌ Fichier hugo.toml introuvable. Lance le script depuis la racine du site Hugo."
  exit 1
fi

mkdir -p "${MENUS_DIR}"

# --- 1) Choix du mode d'apparence --------------------------------------------
echo "🎨 Choisis le mode d'apparence par défaut :"
select MODE in "light" "dark" "system"; do
  case "${MODE}" in
    light|dark|system) break ;;
    *) echo "Choix invalide. Réessaie." ;;
  esac
done
echo "➡️  Mode choisi : ${MODE}"
echo

# --- 2) (Optionnel) Langue ----------------------------------------------------
read -r -p "🌍 Changer la langue (languageCode) ? (o/N) " CHANGE_LANG || true
CHANGE_LANG="${CHANGE_LANG:-N}"

if [[ "${CHANGE_LANG,,}" == "o" || "${CHANGE_LANG,,}" == "oui" || "${CHANGE_LANG,,}" == "y" ]]; then
  read -r -p "Entrez le code langue (ex: fr, en-us, es, de) : " LANGCODE
  LANGCODE="${LANGCODE:-fr}"
  echo "➡️  languageCode = '${LANGCODE}'"
else
  LANGCODE=""
fi
echo

# --- 3) Sauvegarde de hugo.toml ----------------------------------------------
cp -f "${HUGO_TOML}" "${HUGO_TOML}.bak"
echo "💾 Copie de sauvegarde : ${HUGO_TOML}.bak"

# --- 4) Mise à jour de hugo.toml ---------------------------------------------
# Helpers sed compatibles Git Bash / GNU sed.
# - Met à jour languageCode si demandé
if [[ -n "${LANGCODE}" ]]; then
  if grep -qiE '^\s*languageCode\s*=' "${HUGO_TOML}"; then
    sed -i 's|^\s*languageCode\s*=.*$|languageCode = '"'"${LANGCODE}"'"'|i "${HUGO_TOML}"
  else
    # insère juste après baseURL si possible, sinon en tête
    if grep -qiE '^\s*baseURL\s*=' "${HUGO_TOML}"; then
      awk -v repl="languageCode = '"${LANGCODE}"'" '
        BEGIN{done=0}
        {
          print $0
          if (!done && match($0,/^\s*baseURL\s*=/)) {
            print repl
            done=1
          }
        } END{}' "${HUGO_TOML}" > "${HUGO_TOML}.tmp"
      mv "${HUGO_TOML}.tmp" "${HUGO_TOML}"
    else
      printf "languageCode = '%s'\n%s" "${LANGCODE}" "$(cat "${HUGO_TOML}")" > "${HUGO_TOML}.tmp"
      mv "${HUGO_TOML}.tmp" "${HUGO_TOML}"
    fi
  fi
fi

# - S'assurer qu'un bloc [params] existe
if ! grep -qE '^\s*\[params\]\s*$' "${HUGO_TOML}"; then
  # Ajoute [params] à la fin si absent
  {
    echo
    echo "[params]"
  } >> "${HUGO_TOML}"
fi

# - Met à jour/ajoute la clé d'apparence dans [params]
# On utilise une clé générique largement utilisée par les thèmes modernes.
# Pour couvrir large, on écrit deux clés redondantes non bloquantes.
#   params.colorScheme   : "light" | "dark" | "system"
#   params.defaultAppearance : idem (fallback éventuel)
if grep -qE '^\s*colorScheme\s*=' "${HUGO_TOML}"; then
  sed -i 's|^\s*colorScheme\s*=.*$|colorScheme = "'"${MODE}"'"|' "${HUGO_TOML}"
else
  awk -v kv="colorScheme = \""${MODE}"\"" '
    BEGIN{done=0}
    {
      print $0
      if (!done && $0 ~ /^\s*\[params\]\s*$/) {
        print kv
        done=1
      }
    } END{}' "${HUGO_TOML}" > "${HUGO_TOML}.tmp"
  mv "${HUGO_TOML}.tmp" "${HUGO_TOML}"
fi

if grep -qE '^\s*defaultAppearance\s*=' "${HUGO_TOML}"; then
  sed -i 's|^\s*defaultAppearance\s*=.*$|defaultAppearance = "'"${MODE}"'"|' "${HUGO_TOML}"
else
  awk -v kv="defaultAppearance = \""${MODE}"\"" '
    BEGIN{done=0}
    {
      print $0
      if (!done && $0 ~ /^\s*\[params\]\s*$/) {
        print kv
        done=1
      }
    } END{}' "${HUGO_TOML}" > "${HUGO_TOML}.tmp"
  mv "${HUGO_TOML}.tmp" "${HUGO_TOML}"
fi

echo "✅ hugo.toml mis à jour (mode=${MODE}${LANGCODE:+, languageCode=${LANGCODE}})"

# --- 5) Menus (main + sidebar) -----------------------------------------------
# Écrit un menus.toml minimal et idempotent
if [[ -f "${MENUS_FILE}" ]]; then
  cp -f "${MENUS_FILE}" "${MENUS_FILE}.bak"
  echo "💾 Backup : ${MENUS_FILE}.bak"
fi

cat > "${MENUS_FILE}" <<'EOF'
# Menu principal (navbar)
[[main]]
  name = "Docs"
  url = "/docs/"
  weight = 1

# Menu latéral (sidebar de la doc)
[[sidebar]]
  name = "Introduction"
  url = "/docs/intro/"
  weight = 1
EOF

echo "✅ Menus écrits dans ${MENUS_FILE}"

# --- 6) Rappel final ----------------------------------------------------------
echo
echo "🎉 Terminé."
echo "👉 Lance 'hugo server -D' et va sur /docs/ (ou /docs/intro/)."
echo "👉 Tu peux modifier ${MENUS_FILE} pour ajouter des sections de doc."
