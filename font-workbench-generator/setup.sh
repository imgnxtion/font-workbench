#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 NEW_FAMILY_NAME [project_dir]"
  echo
  echo "Example:"
  echo "  $0 \"Wudu\" ./wudu-workbench"
  exit 1
}

if [ "${1:-}" = "" ]; then
  usage
fi

NEW_FAMILY_NAME="$1"
shift || true

SLUG=$(printf '%s' "$NEW_FAMILY_NAME" | tr '[:upper:]' '[:lower:]' | tr ' ' '-')
PROJECT_DIR="${1:-${SLUG}-workbench}"

UPSTREAM_DIR="${PROJECT_DIR}/upstream"
WORK_DIR="${PROJECT_DIR}/work"
PROOFS_DIR="${PROJECT_DIR}/proofs"
DOCS_DIR="${PROJECT_DIR}/docs"
BUILD_DIR="${PROJECT_DIR}/build"

if command -v curl >/dev/null 2>&1; then
  DOWNLOADER="curl -L -o"
elif command -v wget >/dev/null 2>&1; then
  DOWNLOADER="wget -O"
else
  echo "Error: need curl or wget installed." >&2
  exit 1
fi

if ! command -v unzip >/dev/null 2>&1; then
  echo "Error: unzip command not found. Install unzip and rerun." >&2
  exit 1
fi

echo "Creating project at: ${PROJECT_DIR}"
mkdir -p "${UPSTREAM_DIR}" "${WORK_DIR}" "${PROOFS_DIR}" "${DOCS_DIR}" "${BUILD_DIR}"

MONT_ZIP="${UPSTREAM_DIR}/montserrat-upstream.zip"
MONT_ZIP_URL="https://github.com/google/fonts/archive/refs/heads/main.zip"
MONT_REPO_ROOT="${UPSTREAM_DIR}/fonts-main"
MONT_DIR="${MONT_REPO_ROOT}/ofl/montserrat"

if [ -f "${MONT_ZIP}" ]; then
  echo "Already have ${MONT_ZIP}, skipping download."
else
  echo "Downloading Google Fonts repo (main branch)..."
  ${DOWNLOADER} "${MONT_ZIP}" "${MONT_ZIP_URL}"
fi

if [ -d "${MONT_REPO_ROOT}" ]; then
  echo "Upstream Google Fonts repo already unpacked at ${MONT_REPO_ROOT}, skipping unzip."
else
  echo "Unpacking Google Fonts repo into ${UPSTREAM_DIR}..."
  unzip -q "${MONT_ZIP}" -d "${UPSTREAM_DIR}"
  # GitHub archives the repo as fonts-main/
  if [ ! -d "${MONT_REPO_ROOT}" ]; then
    echo "Error: expected ${MONT_REPO_ROOT} after unzip, but it was not found." >&2
    exit 1
  fi
fi

if [ ! -d "${MONT_DIR}" ]; then
  echo "Error: Montserrat directory not found at ${MONT_DIR}." >&2
  exit 1
fi

echo "Using upstream Montserrat from: ${MONT_DIR}"

echo "Preparing working masters in ${WORK_DIR}..."
SAFE_NAME=$(printf '%s' "${NEW_FAMILY_NAME}" | tr ' ' '_')

copy_file() {
  local SRC_NAME="$1"
  local LABEL="$2"
  local SRC="${MONT_DIR}/${SRC_NAME}"
  if [ -f "${SRC}" ]; then
    local DEST="${WORK_DIR}/${SAFE_NAME}-${LABEL}.ttf"
    cp "${SRC}" "${DEST}"
    echo "  -> ${LABEL}: $(basename "${SRC}") -> $(basename "${DEST}")"
  else
    echo "  !! Could not find ${SRC_NAME} in ${MONT_DIR}"
  fi
}

copy_file "Montserrat[wght].ttf" "Roman"
copy_file "Montserrat-Italic[wght].ttf" "Italic"

if [ -f "${MONT_DIR}/OFL.txt" ]; then
  cp "${MONT_DIR}/OFL.txt" "${PROJECT_DIR}/LICENSE_Montserrat_OFL.txt"
  echo "Copied Montserrat OFL license to LICENSE_Montserrat_OFL.txt"
fi

README="${PROJECT_DIR}/README.md"
if [ ! -f "${README}" ]; then
  cat > "${README}" <<EOF
# ${NEW_FAMILY_NAME} – Font Workbench

Base: Montserrat (SIL Open Font License) – from Google Fonts GitHub repo.

## Layout

- upstream/  — Google Fonts repo snapshot and Montserrat upstream files (read-only)
- work/      — Working masters derived from Montserrat (edit these in your font editor)
- proofs/    — PDF/PNG text proofs, specimen exports, etc.
- docs/      — Design notes, sketches, and decisions
- build/     — Final generated OTF/TTF/WOFF files

## Next steps

1. Open the TTFs in work/ in your font editor (FontForge, Glyphs, RoboFont, etc.).
2. Change internal font names and family name to: ${NEW_FAMILY_NAME}
3. Start reshaping the letterforms while keeping Montserrat only as a structural reference.
4. When you publish, keep the OFL terms and clearly mark this as a derivative with a new family name.

EOF
  echo "Created ${README}"
fi

echo
echo "Done."
echo "Workbench root: ${PROJECT_DIR}"
echo "Open the TTFs in ${WORK_DIR} in your font editor to start designing."

