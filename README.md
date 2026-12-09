# fsr4lite

A repack of **Proton-CachyOS `cachyos-11.0-20261203-nightly`** with one small patch:
when you pick this runtime in Steam, every game launched with it automatically gets
**OptiScaler + FSR 4.1.2** (SDK upscaler path, no `amdxc64`) installed into its Wine
prefix.

No launch options, no DLLs copied into game folders. Select the runtime, launch the
game, enable DLSS/FSR/XeSS in the game's own graphics menu, press `Insert` for the
OptiScaler overlay.

## What the patch does

`proton` normally needs `PROTON_USE_OPTISCALER=1 PROTON_FFX4_UPGRADE=4.1.2` per game.
This build adds one block right before `protonfixes.setup_upscalers(...)`:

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

Plus `WINE_OPTISCALER_NAME=dxgi.dll`, and FSR4 forced onto the SDK path where the
4.1.2 models live instead of the `amdxc64` driver path.

Patch: [`fsr4lite.patch`](fsr4lite.patch).

## Install

```bash
cd ~/.local/share/Steam/compatibilitytools.d          # or ~/.steam/steam/...
tar -xf fsr4lite.tar.xz
```

Restart Steam, then per game: **Properties → Compatibility → Force the use of a
specific Steam Play compatibility tool → `FSR4 Lite`**.

Verify after the first launch:

```bash
ls ~/.local/share/Steam/steamapps/compatdata/<appid>/pfx/drive_c/windows/system32/umu/
# expect OptiScaler.dll + amd_fidelityfx_*.dll
```

## Requirements and limits

- The game must expose **DLSS, FSR 2/3.1 or XeSS** in its graphics menu — that is the
  hook OptiScaler injects into. A game with no upscaler gets nothing.
- **D3D12 only** for FSR4. DX11 titles fall back to FSR 2.2/3.1 inside OptiScaler;
  Vulkan titles are not covered.
- RDNA2 runs the INT8 model; 4.1.2 carries the lighter INT8 path for low-power APUs.
- **Do not use this runtime for games with anti-cheat** (EAC, BattlEye, GameGuard,
  NetEase). DLL injection is a ban risk there.
- OptiScaler writes into the prefix only, never the game's install folder.

Opt out per game: `NO_FSR4LITE=1 %command%`
Pin another FSR4 build: `FSR4LITE_FFX4_VERSION=4.1.1 %command%`

## Optional: tuned iGPU shaders

The installed 4.1.2 DLLs are AMD's stock builds. For RDNA2 iGPUs (680M, Steam Deck)
this project publishes faster `4.1.2l-*` builds:
<https://github.com/zgauthier2000/fsr4-shader-performance-overrides> (not bundled
here). Copy `amd_fidelityfx_upscaler_dx12.dll` over
`compatdata/<appid>/pfx/drive_c/windows/system32/umu/amd_fidelityfx_upscaler_dx12.dll`.

## Base and provenance

- Base: `proton-cachyos-11.0-20261203-base-237-g3b83c4d8-x86_64.tar.xz` from
  [CachyOS/proton-cachyos](https://github.com/CachyOS/proton-cachyos/releases/tag/cachyos-11.0-20261203-nightly),
  verified against its published SHA-512 before patching:
  `4c8381f1047c90a9b7c747b20c91aff950fdd77aabf0a2d218b2990eb7ffe021b85e29e2ddcf5656af45a33b532836c073911a0f60ee7118247a8da71b9a4fbd`
- Changed: one block in `proton`, tool names in `compatibilitytool.vdf`, a marker in
  `version`. Everything else byte-identical.
- It is a CI nightly base: no QA, no rollback channel. Pick a different tool for the
  game to "uninstall".

## Licensing

Proton is BSD-3-Clause (Valve); CachyOS changes and `protonfixes` are GPL-3.0;
OptiScaler is GPL-3.0 and is downloaded at runtime; the FidelityFX DLLs are AMD's and
are not redistributed here. All licence files in the archive are untouched. Not
affiliated with or endorsed by Valve, CachyOS or AMD.
