#!/usr/bin/env zsh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
VERSION_FILE="$ROOT_DIR/VERSION"

usage() {
  cat <<EOF
Bump semantic version in VERSION file.

Usage:
  $(basename "$0") patch
  $(basename "$0") minor
  $(basename "$0") major
  $(basename "$0") set <x.y.z>
EOF
}

if [[ $# -lt 1 ]]; then
  usage
  exit 1
fi

if [[ ! -f "$VERSION_FILE" ]]; then
  echo "Missing VERSION file at $VERSION_FILE" >&2
  exit 1
fi

CURRENT="$(tr -d '[:space:]' < "$VERSION_FILE")"
if [[ ! "$CURRENT" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Invalid current VERSION: $CURRENT" >&2
  exit 1
fi

IFS='.' read -r major minor patch <<< "$CURRENT"

case "$1" in
  patch)
    patch=$((patch + 1))
    ;;
  minor)
    minor=$((minor + 1))
    patch=0
    ;;
  major)
    major=$((major + 1))
    minor=0
    patch=0
    ;;
  set)
    if [[ $# -ne 2 || ! "$2" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      echo "set requires a semantic version, e.g. set 1.2.3" >&2
      exit 1
    fi
    echo "$2" > "$VERSION_FILE"
    echo "Version updated: $CURRENT -> $2"
    exit 0
    ;;
  *)
    usage
    exit 1
    ;;
esac

NEXT="${major}.${minor}.${patch}"
echo "$NEXT" > "$VERSION_FILE"
echo "Version updated: $CURRENT -> $NEXT"
