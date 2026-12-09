# fsr4

Proton-CachyOS **`cachyos-11.0-20261203-nightly`** with one small patch, in two flavours.
Pick the runtime in Steam and the game gets FSR 4.1.2 without any launch options.

| Runtime (shows in Steam as) | What it does | Injection |
| --- | --- | --- |
| **`FSR4 4.1.2`** — asset `fsr4.tar.xz` | Adds `ffx4` + pins `PROTON_FFX4_UPGRADE=4.1.2`, so Wine swaps the game's FidelityFX DLLs for **FSR 4.1.2**. Same idea as CachyOS' built-in FSR4, but 4.1.2 instead of the 4.1.1 driver. | **None** |
| **`FSR4 4.1.2 + Opti`** — asset `fsr4-opti.tar.xz` | The above **plus** OptiScaler as `dxgi.dll`, FSR4 selected, SDK path. Creates an FSR path in games that only ship DLSS/FSR2/XeSS, and gives you the overlay. | `dxgi.dll` injected |

The vanilla build is the default recommendation: no DLL injection, no anti-cheat
exposure beyond Wine's own DLL replacement, ~57 MB per prefix instead of ~100 MB.

## What the patch does

`proton` normally needs env vars per game. The shipped builds add one block right
before `protonfixes.setup_upscalers(...)`:

```python
# vanilla (fsr4)
if os.environ.get("NO_FSR4", "") != "1":
    g_session.compat_config.add("ffx4")
    g_session.env.setdefault("PROTON_FFX4_UPGRADE", os.environ.get("FSR4_FFX4_VERSION", "4.1.2"))
    log("fsr4: FSR4 4.1.2 upscaler requested (vanilla, no OptiScaler)")
```

```python
# + OptiScaler (fsr4-opti) appends:
    g_session.compat_config.add("optiscaler")
    g_session.env.setdefault("PROTON_USE_OPTISCALER", "default")
    g_session.env.setdefault("PROTON_OPTISCALER_CONFIG",
        "Upscalers.Dx12Upscaler=fsr4;Upscalers.Fsr4DoNotLoadAmdxc64=true")
```

`setup_upscalers()` then installs the DLLs into
`compatdata/<appid>/pfx/drive_c/windows/system32/umu/`, Proton exports
`WINE_UPSCALER_REPLACE=ffx4`, and the CachyOS Wine build loads those instead of the
game's own `amd_fidelityfx_*` DLLs. That is the whole mechanism — no injection in the
vanilla build.

Installed components (per prefix):

| Component | Version |
| --- | --- |
| `amd_fidelityfx_upscaler_dx12.dll` | 4.1.2 |
| `amd_fidelityfx_framegeneration_dx12.dll` | 4.1.2 |
| `amd_fidelityfx_loader_dx12.dll` | 4.1.2 |
| `amdxcffx64.dll` (driver, always on in CachyOS Proton) | 4.1.1 |
| OptiScaler + its ini | only in `fsr4-opti` |

Patches: [`fsr4.patch`](fsr4.patch), [`fsr4-opti.patch`](fsr4-opti.patch).

## Install

```bash
cd ~/.local/share/Steam/compatibilitytools.d          # or ~/.steam/steam/...
tar -xf fsr4.tar.xz          # vanilla
# tar -xf fsr4-opti.tar.xz   # optional, instead or as well
```

Restart Steam, then per game: **Properties → Compatibility → Force the use of a
specific Steam Play compatibility tool → `FSR4 4.1.2`** (or `FSR4 4.1.2 + Opti`).

Verify after the first launch:

```bash
ls ~/.local/share/Steam/steamapps/compatdata/<appid>/pfx/drive_c/windows/system32/umu/
```

## Which games benefit

- **Vanilla:** only games that already use **FSR 3.1** by DLL name (D3D12). There the
  swap is transparent: same menu option, FSR 4.1.2 output.
- **`+ Opti`:** additionally games with DLSS / FSR 2 / XeSS, where OptiScaler creates
  the FSR path. D3D12 only. Gives overlay + per-game settings.
- **Neither:** games with no upscaler at all, Vulkan titles, and D3D11 games (they fall
  back to FSR 2.2/3.1 inside OptiScaler, or stay untouched in vanilla).
- **Anti-cheat** (EAC, BattlEye, GameGuard, NetEase): use neither. The vanilla build does
  not inject, but DLL replacement is still tampering territory — the `+ Opti` build is
  the risky one.

Opt out: `NO_FSR4=1 %command%` · pin another FSR4 build: `FSR4_FFX4_VERSION=4.1.1 %command%`

## Optional: tuned iGPU shaders

The installed 4.1.2 DLLs are AMD's stock builds. For RDNA2 iGPUs (680M, Steam Deck) a
community project ships faster `4.1.2l-*` builds:
<https://github.com/zgauthier2000/fsr4-shader-performance-overrides> (not bundled).
Copy its `amd_fidelityfx_upscaler_dx12.dll` over
`compatdata/<appid>/pfx/drive_c/windows/system32/umu/amd_fidelityfx_upscaler_dx12.dll`.

## Base and provenance

- Base: `proton-cachyos-11.0-20261203-base-237-g3b83c4d8-x86_64.tar.xz` from
  [CachyOS/proton-cachyos](https://github.com/CachyOS/proton-cachyos/releases/tag/cachyos-11.0-20261203-nightly),
  verified against its published SHA-512 before patching:
  `4c8381f1047c90a9b7c747b20c91aff950fdd77aabf0a2d218b2990eb7ffe021b85e29e2ddcf5656af45a33b532836c073911a0f60ee7118247a8da71b9a4fbd`
- Changed per build: one block in `proton`, tool name in `compatibilitytool.vdf`, a
  marker in `version`. Everything else byte-identical.
- CI nightly base: no QA, no rollback channel. "Uninstall" = pick another tool or delete
  the folder.

## Licensing

Proton is BSD-3-Clause (Valve); CachyOS changes and `protonfixes` are GPL-3.0;
OptiScaler is GPL-3.0 and is downloaded at runtime by Proton; the FidelityFX DLLs are
AMD's and are not redistributed here. All licence files in the archive are untouched.
Not affiliated with or endorsed by Valve, CachyOS or AMD.
