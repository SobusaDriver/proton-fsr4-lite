# proton-cachyos-fsr4lite

A repack of Proton-CachyOS with one small patch: when you pick this runtime in
Steam, every game launched with it automatically gets **OptiScaler + FSR 4.1.2
(SDK upscaler path, no `amdxc64`)** installed into its Wine prefix.

| Build | Base | Asset |
| --- | --- | --- |
| **v1.1.0** (recommended) | `cachyos-11.0-20261203-nightly` (`20261203-base-237-g3b83c4d8`) | `proton-cachyos-fsr4lite-11.0-20261203-x86_64.tar.xz` |
| v1.0.0 (stable base) | `cachyos-11.0-20261015-slr` | `proton-cachyos-fsr4lite-11.0-20261015-x86_64.tar.xz` |

The nightly base carries the newer `protonfixes` (local-DLL override support and
`PROTON_OPTISCALER_CONFIG`), a Wine rebase and the newer CachyOS layers. It is a
CI snapshot: no QA, no rollback channel.

No launch options, no DLLs copied into game folders, no per-game setup. Select the
runtime, launch the game, enable DLSS/FSR in the game's own graphics menu, press
`Insert` for the OptiScaler overlay.

## What the patch does

`proton` (the Python launcher script) normally requires you to pass
`PROTON_USE_OPTISCALER=1 PROTON_FFX4_UPGRADE=4.1.2` per game. This build adds one
block right before `protonfixes.setup_upscalers(...)`:

```python
if os.environ.get("NO_FSR4LITE", "") != "1":
    g_session.compat_config.add("ffx4")
    g_session.compat_config.add("optiscaler")
    g_session.env.setdefault("PROTON_FFX4_UPGRADE", os.environ.get("FSR4LITE_FFX4_VERSION", "4.1.2"))
    g_session.env.setdefault("PROTON_USE_OPTISCALER", "default")
    g_session.env.setdefault(
        "PROTON_OPTISCALER_CONFIG",
        "Upscalers.Dx12Upscaler=fsr4;Upscalers.Fsr4DoNotLoadAmdxc64=true",
    )
```

Effect per launch, inside `compatdata/<appid>/pfx/drive_c/windows/system32/umu/`:

| Component | Version |
| --- | --- |
| OptiScaler | latest (`default`) |
| `amd_fidelityfx_upscaler_dx12.dll` | 4.1.2 |
| `amd_fidelityfx_framegeneration_dx12.dll` | 4.1.2 |
| `amd_fidelityfx_loader_dx12.dll` | 4.1.2 |

Plus `WINE_OPTISCALER_NAME=dxgi.dll`, and FSR4 selected with the SDK path instead
of the driver (`amd_ffx` via `amdxc64`), which is where the 4.1.2 models live.

The unmodified patch is in [`fsr4lite.patch`](fsr4lite.patch).

## Install

```bash
cd ~/.local/share/Steam/compatibilitytools.d          # or ~/.steam/steam/...
tar -xf proton-cachyos-fsr4lite-11.0-20261203-x86_64.tar.xz
```

Restart Steam. Then per game: **Properties → Compatibility → Force the use of a
specific Steam Play compatibility tool → `proton-cachyos-fsr4lite-11.0-20261203-x86_64`**
(or the `20261015` build if you prefer the stable base).

Verify after the first launch:

```bash
ls ~/.local/share/Steam/steamapps/compatdata/<appid>/pfx/drive_c/windows/system32/umu/
# expect OptiScaler.dll + amd_fidelityfx_*.dll
```

## Requirements and limits

- The game must expose **DLSS, FSR 2/3.1 or XeSS** in its own graphics menu — that
  is the hook OptiScaler injects into. A game with no upscaler at all gets nothing.
- **D3D12 only** for FSR4. DX11 titles fall back to FSR 2.2/3.1 inside OptiScaler;
  Vulkan titles are not covered.
- RDNA2 runs the INT8 model; the 4.1.2 build carries the lighter INT8 path for
  low-power APUs.
- **Do not use this runtime for games with kernel/user-mode anti-cheat**
  (EAC, BattlEye, GameGuard, NetEase). DLL injection is a ban risk there.
- OptiScaler writes into the prefix, never the game's install folder.

Opt out per game without changing runtime:

```
NO_FSR4LITE=1 %command%
```

Pin a different FSR4 version:

```
FSR4LITE_FFX4_VERSION=4.1.1 %command%
```

## Optional: tuned iGPU shaders

The bundled 4.1.2 DLLs are AMD's stock builds. For RDNA2 iGPUs (680M, Steam Deck)
a community project ships `4.1.2l-exact` / `4.1.2l-lossy` builds with faster
shaders: <https://github.com/zgauthier2000/fsr4-shader-performance-overrides>
(not bundled here — its licence and provenance are its own). Drop
`amd_fidelityfx_upscaler_dx12.dll` from that archive over
`compatdata/<appid>/pfx/drive_c/windows/system32/umu/amd_fidelityfx_upscaler_dx12.dll`.

## Uninstall

Pick any other compatibility tool for the game, or delete the folder from
`compatibilitytools.d`. Nothing is written outside `compatdata`.

## What changed vs upstream

- Base v1.1.0: `proton-cachyos-11.0-20261203-base-237-g3b83c4d8-x86_64.tar.xz` from
  [CachyOS/proton-cachyos](https://github.com/CachyOS/proton-cachyos/releases/tag/cachyos-11.0-20261203-nightly),
  verified before patching:
  `4c8381f1047c90a9b7c747b20c91aff950fdd77aabf0a2d218b2990eb7ffe021b85e29e2ddcf5656af45a33b532836c073911a0f60ee7118247a8da71b9a4fbd`
- Base v1.0.0: `proton-cachyos-11.0-20261015-slr-x86_64.tar.xz` from
  [cachyos-11.0-20261015-slr](https://github.com/CachyOS/proton-cachyos/releases/tag/cachyos-11.0-20261015-slr),
  verified before patching:
  `0b46e290b08bc7b45265742cd72debbd69644875f99beef5f699aa06f61848c2e340a83d8ca0f570074d6faadf8acd0827c090c68b9688ed493a41858505365f`
- `proton`: one inserted block (`fsr4lite`), nothing else.
- `compatibilitytool.vdf`: internal + display name renamed.
- `version`: marker `+fsr4lite` appended.
- Everything else byte-identical to upstream.

Patches: [`fsr4lite-nightly.patch`](fsr4lite-nightly.patch) (v1.1.0 build),
[`fsr4lite.patch`](fsr4lite.patch) (v1.0.0 build).

## Licensing

Proton is BSD-3-Clause (Valve), the CachyOS changes and `protonfixes` are
GPL-3.0, OptiScaler is GPL-3.0 and is downloaded at runtime, the FidelityFX DLLs
are AMD's and are not redistributed here. All licence files shipped in the archive
are untouched. Not affiliated with or endorsed by Valve, CachyOS or AMD.
