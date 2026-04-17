#!/usr/bin/env bash
set -eu

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR"

DATE=$(date +%Y%m%d)
VERSION=$(cat VERSION)
STAGE="tmp/ralph-skill-pkg"
ZIP="dist/ralph-skill-pkg-${DATE}.zip"

rm -rf tmp dist
mkdir -p "$STAGE" dist

# Layout inside zip:
cp -R skills "$STAGE/"
cp -R commands "$STAGE/"
cp build/install.sh "$STAGE/"
cp build/INSTALL.md "$STAGE/"
cp LICENSE "$STAGE/"
echo "$VERSION" > "$STAGE/VERSION"

(
  cd tmp
  zip -qr "$REPO_DIR/$ZIP" "ralph-skill-pkg"
)

# Write sha256 with a relative filename (no "dist/" prefix) so
# `shasum -c` works when run from inside dist/.
(
  cd dist
  shasum -a 256 "$(basename "$ZIP")" > "$(basename "$ZIP").sha256"
)

echo "Built: $ZIP"
echo "       $ZIP.sha256"
shasum -a 256 "$ZIP"
