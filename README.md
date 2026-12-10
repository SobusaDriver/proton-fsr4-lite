# proton-fsr4-lite

Two renamed repacks of **Proton-CachyOS**, nothing else. Select one in Steam and the game
gets the same FSR 4 that Proton-CachyOS installs by itself — no launch options, no DLLs in
game folders, no injected loader, no OptiScaler.

| In Steam | Base | Why |
| --- | --- | --- |
| **`Proton FSR4 Lite`** | `cachyos-11.0-20261015-slr` (stable) | the base that runs nProtect GameGuard titles (HELLDIVERS 2) |
| **`Proton FSR4 Lite (beta)`** | `cachyos-11.0-20261203-nightly` | newer Wine, GameGuard titles exit in 1–2 s |

## What actually happens (CachyOS' own mechanism)

Unmodified upstream code, on every launch:

```python
g_session.compat_config.add("fsr4")                    # unconditional
g_session.check_environment("PROTON_FSR4_UPGRADE", "fsr4")
protonfixes.setup_upscalers(...)                       # -> downloads the FSR4 driver
```

That installs **one** DLL into the prefix:

```
compatdata/<appid>/pfx/drive_c/windows/system32/amdxcffx64.dll   (4.1.1, 65 657 608 B)
```

and exports `WINE_UPSCALER_REPLACE=fsr4`. The game keeps its own FidelityFX DLLs; only the
FSR4 **driver** underneath is replaced, which is why games without a FidelityFX loader
(HELLDIVERS 2) work, and why there is nothing to crash: the driver API is stable between
versions.

The only difference from upstream in this archive is the tool's name in
`compatibilitytool.vdf` and its `version` line. `proton` and `protonfixes/` are byte-identical
to Proton-CachyOS (verify with `diff`).

## Install

```bash
cd ~/.local/share/Steam/compatibilitytools.d          # or ~/.steam/steam/...
tar -xf proton-fsr4-lite.tar.xz          # Proton FSR4 Lite
tar -xf proton-fsr4-lite-beta.tar.xz     # optional
```

Restart Steam, then per game: **Properties → Compatibility → `Proton FSR4 Lite`**.

Check it installed:

```bash
ls ~/.local/share/Steam/steamapps/compatdata/<appid>/pfx/drive_c/windows/system32/amdxcffx64.dll
```

## The driver DLL is the only knob

There is no community build of `amdxcffx64.dll` — the FSR4 speed patches out there
(`exact`, `4.1.2l-*`, cyboman) target `amd_fidelityfx_upscaler_dx12.dll`, i.e. the SDK
upscaler, not the driver. Anything that swaps that upscaler needs a loader in the game and
breaks titles that link it directly.

### Drop-in driver blob (no flags)

If `~/.local/share/fsr4/amdxcffx64.dll` exists, both runtimes install it as the FSR4
**driver** (`system32/amdxcffx64.dll`) on every launch, tracked so Proton does not overwrite
it. Nothing is injected into the game and no launch option is needed.

To build such a blob:

1. Extract `amdxcffx64.dll` from an AMD Adrenalin package
   (`Packages/Drivers/Display/*/B0*/amdxcffx64.dll`; Adrenalin 26.10.1 ships **4.1.2**,
   FileVersion `2.4.0.4370`).
2. Optionally force a provider: see
   <https://github.com/skare-sandbox/fsr4-free-model-selection-patch> — its documented
   `IsSupported` gates are `FSR4` `0x1108e0`, `FSR4-i8` `0x112360`, **`FSR4L-i8` (lite)
   `0x112b80`**, `FSR4-i8-2` (Navi2) `0x1135f0`. Writing `mov al,1; ret` (`B0 01 C3`) over
   the lite gate makes the lite model the one selected, without any environment variable.
3. Copy it to `~/.local/share/fsr4/amdxcffx64.dll`.

The AMD binary is not redistributed here.

### Bundled driver

A build of this runtime can also carry the driver itself at
`files/share/fsr4/amdxcffx64.dll`; the tool then installs it with no local blob and no
flags. That file is AMD's binary, so it is not part of the published assets — drop your
own copy there, or keep it at `~/.local/share/fsr4/amdxcffx64.dll`.

If you ever have another driver DLL, the nightly build accepts a local path without any patch
(`protonfixes` upstream supports absolute paths):

```
PROTON_FSR4_UPGRADE=/home/deck/amdxcffx64.dll %command%
```

Pin a manifest version instead: `PROTON_FSR4_UPGRADE=4.1.1 %command%`. Disable the upgrade
entirely: `PROTON_FSR4_UPGRADE=0 %command%`.


## Provenance

- Stable: `proton-cachyos-11.0-20261015-slr-x86_64.tar.xz`, SHA-512
  `0b46e290b08bc7b45265742cd72debbd69644875f99beef5f699aa06f61848c2e340a83d8ca0f570074d6faadf8acd0827c090c68b9688ed493a41858505365f`
- Beta: `proton-cachyos-11.0-20261203-base-237-g3b83c4d8-x86_64.tar.xz`, SHA-512
  `4c8381f1047c90a9b7c747b20c91aff950fdd77aabf0a2d218b2990eb7ffe021b85e29e2ddcf5656af45a33b532836c073911a0f60ee7118247a8da71b9a4fbd`
- Both verified before repacking. Nightly base is a CI snapshot: no QA, no rollback channel.


## Compatibility notes (tested on Legion Go S, 680M)

- **HELLDIVERS 2 rejects any FSR4 driver newer than 4.1.1.** With 4.1.2 (unpatched, or with
  the lite gate forced) the game exits after ~1 s with code 0. With 4.1.1 — what upstream
  installs — it runs for hours. Replacing the game's own upscaler DLL with 4.1.2 also dies
  (11 s) even though the file is an official AMD build.
- The runtime is therefore left as upstream: driver 4.1.1, game DLLs untouched.

## Licensing

Proton is BSD-3-Clause (Valve); CachyOS changes and `protonfixes` are GPL-3.0; the FidelityFX
DLL is AMD's and is downloaded by Proton at runtime, not redistributed here. Not affiliated
with Valve, CachyOS or AMD.
