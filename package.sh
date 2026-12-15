#!/usr/bin/env bash
set -euo pipefail

# Package the Eye Care Themes plugin into a .oiplugin bundle.
# By default the package is unsigned: OpenIDEA only trusts signatures from
# publishers registered in its market index, and "cnsharp" is not one of them,
# so a signed package is refused on install ("unknown publisher").
# To sign, pass --key FILE --publisher ID (only for a publisher the IDE trusts).
# Usage: ./package.sh [--key FILE --publisher ID]
# Override the CLI path with OPENIDEA_PLUGIN_CLI if it's not on PATH.

cd "$(dirname "$0")"

CLI="${OPENIDEA_PLUGIN_CLI:-$(command -v openidea-plugin 2>/dev/null || true)}"
if [ -z "$CLI" ] || [ ! -x "$CLI" ]; then
  CLI="$HOME/.cargo/bin/openidea-plugin"
fi
if [ ! -x "$CLI" ]; then
  echo "error: openidea-plugin CLI not found (set OPENIDEA_PLUGIN_CLI)" >&2
  exit 1
fi

KEY=""
PUBLISHER=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --key) KEY="$2"; shift 2 ;;
    --publisher) PUBLISHER="$2"; shift 2 ;;
    *) echo "error: unknown argument: $1" >&2; exit 1 ;;
  esac
done
if { [ -n "$KEY" ] && [ -z "$PUBLISHER" ]; } || { [ -z "$KEY" ] && [ -n "$PUBLISHER" ]; }; then
  echo "error: --key and --publisher must be given together" >&2
  exit 1
fi

echo "==> validating package"
"$CLI" check .

echo "==> building"
"$CLI" build .

# Read the package id and version from the manifest so the output name stays
# in sync with plugin.toml.
manifest_value() {
  local key="$1"
  sed -nE "s/^[[:space:]]*$key[[:space:]]*=[[:space:]]*\"([^\"]+)\".*/\1/p" plugin.toml | head -n 1
}
PLUGIN_ID="$(manifest_value id)"
VERSION="$(manifest_value version)"
if [ -z "$PLUGIN_ID" ] || [ -z "$VERSION" ]; then
  echo "error: could not read id/version from plugin.toml" >&2
  exit 1
fi

echo "==> packing"
OUT="dist/${PLUGIN_ID}-${VERSION}.oiplugin"
mkdir -p dist
if [ -n "$KEY" ]; then
  "$CLI" pack --key "$KEY" --publisher "$PUBLISHER" --out "$OUT"
else
  "$CLI" pack --out "$OUT"
fi

echo "==> verifying output"
"$CLI" check "$OUT"
