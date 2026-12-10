# proton-fsr4-lite

Proton-CachyOS **`cachyos-11.0-20261203-nightly`** with one small patch, in two flavours.
Pick the runtime in Steam and the game gets **FSR 4.1.2** without any launch options.

| Runtime (shows in Steam) | Asset | Injection |
| --- | --- | --- |
| **`Proton FSR4 Lite`** — v4.0.0, **stable base** (recommended) | `proton-fsr4-lite-stable.tar.xz` | **None** — Wine replaces the game's FidelityFX DLLs |
| **`Proton FSR4 Lite (beta)`** — v4.1.0, nightly base | `proton-fsr4-lite-beta.tar.xz` | **None** |
| **`Proton FSR4 Lite + Opti`** — v3.0.0, nightly base | `proton-fsr4-lite-opti.tar.xz` | OptiScaler as `dxgi.dll` |

Why two bases: the nightly carries a newer Wine, and that newer Wine makes nProtect
GameGuard exit immediately in HELLDIVERS 2 (1–2 s, exit code 0) while the stable base runs
it. The stable build reaches the same FSR 4.1.2 via a small backport of `protonfixes`'
local-path support (50 lines, see `proton-fsr4-lite-stable.patch`).

### Where the upscaler swap is applied

The SDK upscaler is only swapped in when the game ships its own FidelityFX **loader**
(`amd_fidelityfx_loader_dx12.dll`). A game that links the upscaler DLL directly has no
version negotiation, and swapping it for another SDK version kills it on start —
HELLDIVERS 2 ships `bin/amd_fidelityfx_upscaler_dx12.dll` (4.0.3) with **no loader** and
exited after 1 s, exit code 0. Cyberpunk 2077 ships both, so it gets 4.1.2 normally.

Overrides: `FSR4_FFX4=1 %command%` forces the swap, `FSR4_FFX4=0 %command%` disables it,
`NO_FSR4=1 %command%` disables everything (identical to stock Proton-CachyOS).


## How it works

`proton` normally needs env vars per game. The patch adds one block before
`protonfixes.setup_upscalers(...)`:

```python
if os.environ.get("NO_FSR4", "") != "1":
    g_session.compat_config.add("ffx4")
    ffx4 = os.environ.get("FSR4_FFX4_VERSION", "4.1.2")
    lite = os.environ.get("FSR4_UPSCALER_DLL") or os.path.join(
        os.environ.get("HOME", "/home/deck"),
        ".local/share/fsr4/amd_fidelityfx_upscaler_dx12.dll",
    )
    if os.path.isfile(lite):
        parts = ffx4.split(":") if ":" in ffx4 else [ffx4] * 3
        ffx4 = f"{parts[0]}:{parts[1]}:{lite}"
    g_session.env.setdefault("PROTON_FFX4_UPGRADE", ffx4)
```

`setup_upscalers()` installs into `compatdata/<appid>/pfx/drive_c/windows/system32/umu/`,
Proton exports `WINE_UPSCALER_REPLACE=ffx4`, and the CachyOS Wine build loads those
DLLs instead of the game's own. `PROTON_FFX4_UPGRADE` takes `fg:loader:upscaler`,
and any of the three may be **an absolute path to a local DLL** — that is how the
lighter RDNA2 build is injected without bundling it here.

The `+ Opti` build additionally sets `PROTON_USE_OPTISCALER` and
`PROTON_OPTISCALER_CONFIG="Upscalers.Dx12Upscaler=fsr4;Upscalers.Fsr4DoNotLoadAmdxc64=true"`.

## RDNA2: stock vs Lite (important)

By default the runtime installs **AMD's stock FSR 4.1.2** — full model, 57.6 MB. That is
not the lightest build. The Lite network is a **separate DLL** from AMD's SDK 2.4:

| Build | Size | md5 | Cost |
| --- | --- | --- | --- |
| stock `4.1.2` (what Proton downloads) | 57,664,272 | `c9b73b38f9f2744c7096de53429db6eb` | baseline |
| `4.1.2l-exact` (AMD Lite, same picture) | 39,603,200 | `703f79665e7964e103d8e4e2eb0ff081` | ~13–22 % less upscaler time |
| `4.1.2l-lossy` (Lite + retrained, different picture) | 52,067,840 | `7fd0ea8bc4ca6eb405bc41e1c86283af` | faster still |

The driver used by the non-OptiScaler FSR 3.1 path (`amdxcffx64.dll`) has **no Lite
variant** — 4.0.0 and 4.1.1 only; 4.1.1 is already what Proton installs.

To make the runtime use the Lite build automatically, put it here once:

```bash
mkdir -p ~/.local/share/fsr4
cp 4.1.2l-exact/amd_fidelityfx_upscaler_dx12.dll ~/.local/share/fsr4/amd_fidelityfx_upscaler_dx12.dll
```

or point at it per game: `FSR4_UPSCALER_DLL=/path/to/dll %command%`.
Get the builds from
[zgauthier2000/fsr4-shader-performance-overrides](https://github.com/zgauthier2000/fsr4-shader-performance-overrides)
(asset `fsr4.1.2-igpu-cyboman-rdna2-*`; not redistributed here).

## Verified on SteamOS (Legion Go S, Radeon 680M)

Both builds were installed into `~/.local/share/Steam/compatibilitytools.d/` on SteamOS and
their upscaler path was executed against a scratch prefix (no game launch involved):

```
lite source md5: 703f79665e7964e103d8e4e2eb0ff081
size 39603200  md5 703F79665E7964E103D8E4E2EB0FF081   # 4.1.2l-exact in the prefix
check: True                                            # no re-download on next launch
fg: 29679376                                           # stock 4.1.2 framegen
```

Wine redirects the game's `amd_fidelityfx_*` loads to those files
(`WINE_UPSCALER_REPLACE=ffx4`), so nothing is injected into the game.

## Install

```bash
cd ~/.local/share/Steam/compatibilitytools.d          # or ~/.steam/steam/...
tar -xf proton-fsr4-lite.tar.xz          # vanilla
tar -xf proton-fsr4-lite-opti.tar.xz     # optional
```

Restart Steam, then per game: **Properties → Compatibility → `FSR4 4.1.2`** (or
`FSR4 4.1.2 + Opti`).

Verify after the first launch:

```bash
ls ~/.local/share/Steam/steamapps/compatdata/<appid>/pfx/drive_c/windows/system32/umu/
md5sum .../umu/amd_fidelityfx_upscaler_dx12.dll   # 703f7966… if Lite is in use
```

## Which games benefit

- **Vanilla:** only games that already use **FSR 3.1** by DLL name (D3D12). Transparent
  swap: same menu entry, FSR 4.1.2 output.
- **`+ Opti`:** also DLSS / FSR 2 / XeSS games (OptiScaler creates the FSR path), plus
  the overlay. D3D12 only.
- **Neither:** games without any upscaler, Vulkan titles, D3D11 titles.
- **Anti-cheat** (EAC, BattlEye, GameGuard, NetEase): use neither.

Opt out: `NO_FSR4=1 %command%` · pin another FSR4: `FSR4_FFX4_VERSION=4.1.1 %command%`

## Base and provenance

- Base: `proton-cachyos-11.0-20261203-base-237-g3b83c4d8-x86_64.tar.xz` from
  [CachyOS/proton-cachyos](https://github.com/CachyOS/proton-cachyos/releases/tag/cachyos-11.0-20261203-nightly),
  SHA-512 verified before patching:
  `4c8381f1047c90a9b7c747b20c91aff950fdd77aabf0a2d218b2990eb7ffe021b85e29e2ddcf5656af45a33b532836c073911a0f60ee7118247a8da71b9a4fbd`
- Changed per build: one block in `proton`, tool name in `compatibilitytool.vdf`, a marker
  in `version`. Everything else byte-identical.
- Nightly base: no QA, no rollback channel.

## Licensing

Proton is BSD-3-Clause (Valve); CachyOS changes and `protonfixes` are GPL-3.0; OptiScaler
is GPL-3.0 and downloaded at runtime; the FidelityFX DLLs are AMD's and are **not**
redistributed here. Licence files in the archive are untouched. Not affiliated with
Valve, CachyOS or AMD.
