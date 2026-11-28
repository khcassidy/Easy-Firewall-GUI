#!/bin/sh
# Build the distributable tarball:  ./build.sh  ->  dist/easyfw-<version>.tar.gz
# The version comes from VERSION = "..." in src/easyfw.
set -e
cd "$(dirname "$0")"

VERSION=$(sed -n 's/^VERSION = "\(.*\)"$/\1/p' src/easyfw)
[ -n "$VERSION" ] || { echo "build: no VERSION in src/easyfw"; exit 1; }
NAME="easyfw-$VERSION"

echo "Checking sources..."
for f in src/easyfw src/easyfw-gui src/easyfw-tray; do
  python3 -c "import ast,sys; ast.parse(open(sys.argv[1]).read(), sys.argv[1])" "$f"
done
for f in src/install.sh src/uninstall.sh src/rc.firewall; do sh -n "$f"; done
command -v xmllint >/dev/null && xmllint --noout src/org.easyfw.policy
command -v desktop-file-validate >/dev/null && \
  desktop-file-validate src/easyfw.desktop src/easyfw-tray.desktop

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
mkdir "$STAGE/$NAME"
for f in src/*; do
  case "$f" in */__pycache__) continue ;; esac
  cp -p "$f" "$STAGE/$NAME/"
done
cp -p README.md "$STAGE/$NAME/"

mkdir -p dist
rm -f "dist/$NAME.tar.gz" "dist/$NAME.tar.gz.sha256"
tar --sort=name --owner=0 --group=0 --numeric-owner \
    -czf "dist/$NAME.tar.gz" -C "$STAGE" "$NAME"
(cd dist && sha256sum "$NAME.tar.gz" > "$NAME.tar.gz.sha256")

echo
echo "Built dist/$NAME.tar.gz"
tar -tzvf "dist/$NAME.tar.gz"
