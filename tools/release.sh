#!/bin/sh
#
# Build, test and package the DSH plugin bundle.
# Env:
#   VERSION   release version (default: package.json version)
#   DIST      output directory (default: dist)
#
set -eu
cd "$(dirname "$0")/.."

VERSION=${VERSION:-$(node -p "require('./package.json').version")}
VERSION=${VERSION#v}
DIST=${DIST:-dist}

rm -rf "$DIST"

node --check index.js
node test/plugin.test.mjs

NAME="dsh-alarmd-${VERSION}"
mkdir -p "$DIST/$NAME"
cp -a package.json index.js cordis.patch.yml locale icon.svg \
    README.md README.zh-CN.md LICENSE TODO.md skills "$DIST/$NAME/"
tar -C "$DIST" -czf "$DIST/${NAME}.tar.gz" "$NAME"
( cd "$DIST" && sha256sum "${NAME}.tar.gz" > "${NAME}.tar.gz.sha256" )
rm -rf "$DIST/$NAME"

echo "package: $DIST/${NAME}.tar.gz"
echo "sha256:  $DIST/${NAME}.tar.gz.sha256"
