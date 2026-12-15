# Eye Care Themes for OpenIDEA

A port of the [Eye Care Themes IntelliJ plugin](https://github.com/cnsharp/eye-care-themes-intellij) to [OpenIDEA](https://openidea.sh).

## About this port

OpenIDEA is **not** an IntelliJ Platform IDE. Its themes are *data-only* plugins:
a `plugin.toml` plus JSON files, with no WebAssembly, no code and no permission
requests — the same model as an IntelliJ `.theme.json` plus an editor scheme.
Kotlin/Java plugins and `plugin.xml` cannot be loaded there, so this sibling
project is a data rewrite rather than a Gradle retarget.

Five preset light themes are provided; each tints the IDE chrome **and** the
editor background instead of the default all-white UI.

| Theme | Color | Theme id |
| ----- | ----- | -------- |
| Light Green | `#C7EDCC` | `eyecare-green` |
| Almond Yellow | `#FAF9DE` | `eyecare-yellow` |
| Pink Sand | `#FDE6E0` | `eyecare-pink` |
| Sky Blue | `#DCEAF5` | `eyecare-blue` |
| Lavender | `#E6E6FA` | `eyecare-lavender` |

Text, borders, selection, accents and syntax colours keep the Islands Light
base; hover surfaces use a slightly deeper tint so controls stay visible.

## Install and apply

There is no build step — the package *is* this folder.

1. OpenIDEA → **Settings → Plugins → ⚙ → Install Plugin from Disk…** and select
   this project folder (or point at `plugin.toml` / a zip of the folder).
2. In **Settings → Plugins**, select *Eye Care Themes*. It starts as *Needs
   permission* — click **Review Permissions… → Allow**. This theme plugin
   requests no capabilities, but a plugin must still be approved once before
   its themes are registered; until then they appear in no theme menu.
3. Press **Apply** next to the theme you want. The same list appears in
   **Settings → Appearance → Theme** and in **Quick Switch Scheme → Theme**,
   under their own names (*Light Green*, *Almond Yellow*, *Pink Sand*, *Sky
   Blue*, *Lavender*), grouped after the built-in themes.

To iterate without reinstalling, place or symlink the folder under
`<project>/.openidea/plugins/eye-care-themes/` (or use `openidea-plugin link`)
and use **Reload Plugins**. A newly linked folder also needs the one-time
**Review Permissions… → Allow** above.

## Packaging

There is no build step (this is a data-only plugin), but `package.sh` bundles
the folder into a single `.oiplugin` under `dist/`. It reads `id` and `version`
from `plugin.toml` and runs check → build → pack → check:

```sh
./package.sh                                  # unsigned package (for local install)
./package.sh --key acme.key --publisher cnsharp   # signed package
```

The output is `dist/<id>-<version>.oiplugin` (e.g.
`dist/cnsharp.eyecare-0.1.0.oiplugin`). It needs the `openidea-plugin` CLI
(from OpenIDEA); set `OPENIDEA_PLUGIN_CLI` if it is not on `PATH`.

Local installs normally use the **unsigned** package. A **signed** package is
only accepted if its publisher is registered in the IDE's market index —
signing with `cnsharp` alone yields `unknown publisher "cnsharp"` until that
publisher is registered via a marketplace `index.json`.

### Releasing

`.github/workflows/release.yml` **builds** the signed package; publishing is
done manually. Trigger it by pushing a tag that matches the `version` in
`plugin.toml` (e.g. `v0.1.0`), or via **Run workflow**. It:

1. reads `id`, `version` and `name` from `plugin.toml`, derives the publisher
   from the id's first dotted segment (`cnsharp.eyecare` → `cnsharp`), and
   checks the tag against the manifest version;
2. installs the `openidea-plugin` CLI and writes the signing key from the
   `OPENIDEA_SIGNING_KEY` repository secret;
3. builds the **signed** package `dist/<id>-<version>.oiplugin`;
4. uploads it as a workflow artifact named from the `name` field (slugified,
   e.g. `eye-care-themes`), and deletes the key.

Download the `.oiplugin` from the Actions run and publish it yourself. The
workflow needs no `contents: write` permission — only the
`OPENIDEA_SIGNING_KEY` secret. Note that a signed package is only installable
once the publisher key is registered in a marketplace index the IDE trusts —
that registration is part of your publishing setup, not this build.

## Known differences from the IntelliJ version

- **No status-bar switcher.** OpenIDEA themes are selected through the IDE's
  own theme picker; the WASM plugin API has no call to apply a theme at run
  time, so a color-chip widget cannot switch themes.
- **No Custom… color picker or persistence of a custom color.** Theme files
  are static JSON, so arbitrary colours cannot be injected into IDE surfaces
  at run time. Use the five presets, or edit a theme file and reload it.
- **No translated theme names.** OpenIDEA shows the `name` from the theme JSON;
  the IntelliJ version localized names through `DynamicBundle`.
- **Welcome screen** tinting is a side effect of tinting the IDE surfaces;
  OpenIDEA has no separate Welcome-screen key.

## Project layout

```
eye-care-themes-openidea/
├── plugin.toml                    # manifest: 5 [[contributes.themes]]
├── package.sh                     # check → build → pack into dist/
└── themes/
    ├── eyecare-green.theme.json   # UI colours
    ├── eyecare-green.scheme.json  # editor colours
    ├── eyecare-yellow.theme.json / .scheme.json
    ├── eyecare-pink.theme.json / .scheme.json
    ├── eyecare-blue.theme.json / .scheme.json
    └── eyecare-lavender.theme.json / .scheme.json
```

Theme JSON is validated by OpenIDEA when the plugin loads; errors (with file
and line) appear in *Settings → Plugins*. See the
[OpenIDEA theme documentation](https://github.com/l0ng-ai/openidea/blob/main/plugins/themes.md)
for the full token reference.

## License

MIT — see [LICENSE](LICENSE).
