#!/usr/bin/env bash
set -euo pipefail

# Publish / update the plugin entry in the OpenIDEA community registry.
#
# Flow:
#   1. openidea-plugin check on the signed package (abort on any error)
#   2. cd ../../openidea-plugins, switch to (or create) branch feat/<pluginId>
#   3. create or maintain plugins/<pluginId>.toml (add/update the [[versions]] entry)
#   4. git commit and push
#
# Only the plugin entry is touched. Publisher registration (publishers/<id>.toml)
# is intentionally NOT handled here — do that once, separately.
# Override the CLI path with OPENIDEA_PLUGIN_CLI if it's not on PATH.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

CLI="${OPENIDEA_PLUGIN_CLI:-$(command -v openidea-plugin 2>/dev/null || true)}"
if [ -z "$CLI" ] || [ ! -x "$CLI" ]; then
  CLI="$HOME/.cargo/bin/openidea-plugin"
fi
if [ ! -x "$CLI" ]; then
  echo "error: openidea-plugin CLI not found (set OPENIDEA_PLUGIN_CLI)" >&2
  exit 1
fi

manifest_value() {
  sed -nE "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*\"([^\"]+)\".*/\1/p" plugin.toml | head -n 1
}
PLUGIN_ID="$(manifest_value id)"
VERSION="$(manifest_value version)"
if [ -z "$PLUGIN_ID" ] || [ -z "$VERSION" ]; then
  echo "error: could not read id/version from plugin.toml" >&2
  exit 1
fi

PKG="dist/${PLUGIN_ID}-${VERSION}.oiplugin"
if [ ! -f "$PKG" ]; then
  echo "error: $PKG not found — run ./package.sh first" >&2
  exit 1
fi

# 1. Validate the package exactly as the IDE would on install.
echo "==> openidea-plugin check $PKG"
if ! "$CLI" check "$PKG"; then
  echo "error: package check failed; registry not updated" >&2
  exit 1
fi

SHA="$(shasum -a 256 "$PKG" | awk '{print $1}')"
REPO_URL="$(git remote get-url origin)"
REPO_URL="${REPO_URL%.git}"
case "$REPO_URL" in
  git@github.com:*) REPO_URL="https://github.com/${REPO_URL#git@github.com:}" ;;
esac
PKG_URL="${REPO_URL}/releases/download/v${VERSION}/$(basename "$PKG")"

# 2. Registry checkout and branch.
REGISTRY="$(cd "$SCRIPT_DIR/../../openidea-plugins" && pwd)"
if [ ! -d "$REGISTRY/.git" ]; then
  echo "error: $REGISTRY is not a git repository" >&2
  exit 1
fi
cd "$REGISTRY"
BRANCH="feat/${PLUGIN_ID}"
echo "==> registry: $REGISTRY, branch: $BRANCH"
if git show-ref --verify --quiet "refs/heads/$BRANCH"; then
  git switch "$BRANCH"
else
  git switch -c "$BRANCH"
fi

# 3. Create or maintain plugins/<pluginId>.toml.
#    - new file: repository + one [[versions]] entry
#    - existing file: replace the matching version's entry, or append a new one
TOML="plugins/${PLUGIN_ID}.toml"
mkdir -p plugins
python3 - "$TOML" "$VERSION" "$PKG_URL" "$SHA" "$REPO_URL" <<'PY'
import pathlib, sys

path, version, package, sha, repo = sys.argv[1:]
p = pathlib.Path(path)
if p.exists():
    lines = p.read_text().splitlines()
else:
    lines = [f'repository = "{repo}"']

entry = [
    '[[versions]]',
    f'version = "{version}"',
    f'package = "{package}"',
    f'sha256 = "{sha}"',
]

out, i, replaced = [], 0, False
while i < len(lines):
    if lines[i].strip() == '[[versions]]':
        j = i + 1
        block = []
        while j < len(lines) and lines[j].strip() != '[[versions]]':
            block.append(lines[j])
            j += 1
        if any(l.strip() == f'version = "{version}"' for l in block):
            out.extend(entry)
            replaced = True
        else:
            out.append('[[versions]]')
            out.extend(block)
        i = j
    else:
        out.append(lines[i])
        i += 1

if not replaced:
    if out and out[-1].strip():
        out.append('')
    out.extend(entry)

p.write_text('\n'.join(out).rstrip() + '\n')
PY
echo "==> updated $TOML"
cat "$TOML"

# 4. Commit and push (only the plugin entry).
git add "$TOML"
if git diff --cached --quiet; then
  echo "==> no changes to commit"
else
  git commit -m "Update ${PLUGIN_ID} to ${VERSION}"
  echo "==> pushing $BRANCH to origin"
  git push -u origin "$BRANCH"
fi
