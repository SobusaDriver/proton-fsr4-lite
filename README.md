# proton-fsr4-lite

Single-file repack of **Proton-CachyOS** with the **AMD FSR 4.1.2 driver** baked in
(`amdxcffx64.dll`, from Adrenalin 26.10.1) and one `FSR` switch for the FSR4 model.

| In Steam | Base | Driver |
| --- | --- | --- |
| **Proton FSR4 Lite** (`proton-fsr4-lite`) | `cachyos-11.0-20261204-slr` | FSR 4.1.2 bundled at `files/share/fsr4/amdxcffx64.dll` |

One archive: extract it into `compatibilitytools.d` and pick the tool. No launch options
needed, no OptiScaler, no injected loader, nothing downloaded on first run.

## Install

```bash
cd ~/.local/share/Steam/compatibilitytools.d          # or ~/.steam/steam/...
tar -xf proton-fsr4-lite.tar.xz
```

Restart Steam, then per game: **Properties → Compatibility → `Proton FSR4 Lite`**.

Check the driver reached the prefix:

```bash
md5sum ~/.local/share/Steam/steamapps/compatdata/<appid>/pfx/drive_c/windows/system32/amdxcffx64.dll
# d044b9133f11a5e4c6d286455215c419 = FSR 4.1.2
```

## The `FSR` switch (optional)

Put it in the game's **Launch Options**, or leave `FSR` unset:

| Launch option | Resulting `FSR4_MODEL` | Model | Use |
| --- | --- | --- | --- |
| *(none)* | `int8_rdna2` | `FSR4-i8-2` (Navi2, RDNA 2) | **default**: strongest model supported by the current RDNA 2 GPU (RX 6000 / 680M) |
| `FSR=full %command%` | `int8_rdna2` | `FSR4-i8-2` | same as default, explicit |
| `FSR=auto %command%` | *(unset)* | driver picks by itself (measured on 680M: `FSR4-i8`, generic INT8) | let the driver choose |
| `FSR=lite %command%` | `int8_lite` | `FSR4L-i8` (INT8 Lite) | lighter/faster, slightly lower quality in motion |
| `FSR4_MODEL=<model> %command%` | as given | any model in the DLL | explicit override; wins over `FSR` |

Unset and `FSR=full` map to the RDNA 2 model (`FSR4-i8-2`), the most powerful model the
680M/RX 6000 supports. On other GPU families set `FSR4_MODEL` explicitly (`fp8` for RDNA 4,
`int8` for RDNA 3). To see which model is actually running, add
`PROTON_FSR4_INDICATOR=1 %command%` (e.g. `FSR4-i8-2 Upscale 4.1.2 …`).

Driver precedence: the bundled `files/share/fsr4/amdxcffx64.dll` (or
`~/.local/share/fsr4/amdxcffx64.dll` if the bundled copy is missing) is set as
`PROTON_FSR4_UPGRADE`; a stale `PROTON_FSR4_UPGRADE=1` left in old launch options is replaced
by it. `PROTON_FSR4_UPGRADE=0` disables the upgrade, and
`PROTON_FSR4_UPGRADE=/abs/path/amdxcffx64.dll` uses your own DLL instead.

## What actually happens

On every launch the patched `proton` script (`proton-fsr4-lite.patch`):

1. resolves the driver (`files/share/fsr4/amdxcffx64.dll`, else the `~/.local/share/fsr4` blob)
   and sets `PROTON_FSR4_UPGRADE` to it;
2. maps `FSR` to `FSR4_MODEL` unless `FSR4_MODEL` is already set: none/`full` →
   `int8_rdna2`, `lite` → `int8_lite`, `auto` → unset (driver chooses);
3. lets CachyOS' own `protonfixes.setup_upscalers` copy the driver to
   `compatdata/<appid>/pfx/drive_c/windows/system32/amdxcffx64.dll` and export
   `WINE_UPSCALER_REPLACE=fsr4`.

The game keeps its own FidelityFX DLLs; only the FSR4 **driver** underneath is replaced,
which is why games without a FidelityFX loader (HELLDIVERS 2) work with no injection.

## Build the bundle yourself

```bash
./build-bundle.sh path/to/amdxcffx64.dll        # or an Adrenalin win11-c .exe (needs 7z)
```

Without an argument it picks a driver from `.artefacts/` or `~/.local/share/fsr4/`.

- **Base**: downloads and verifies `cachyos-11.0-20261204-slr` (cached in `.artefacts/`).
- **Patch**: `proton-fsr4-lite.patch`.
- **Driver**: `amdxcffx64.dll` from
  `Packages/Drivers/Display/WT6A_INF/B026676/amdxcffx64.dll` inside
  `whql-amd-software-adrenalin-edition-26.10.1-win11-c.exe` — FSR 4.1.2, FileVersion
  `2.4.0.4370`, MD5 `d044b9133f11a5e4c6d286455215c419`.
- **Output**: `.artefacts/proton-fsr4-lite.tar.xz` + `.sha256`.

Requires `curl tar xz python3 patch` (and `7z` only when passing an `.exe`).

## Compatibility notes (680M, RDNA 2, SteamOS)

- **Default (no launch options)**: `FSR4-i8-2` (`int8_rdna2`) — the RDNA 2 model.
  `FSR=auto` leaves it to the driver (measured on the 680M: `FSR4-i8`, generic INT8);
  `FSR=lite` gives `FSR4L-i8`.
- **HELLDIVERS 2**: with this base (`cachyos-11.0-20261204-slr`) + driver 4.1.2 + `FSR=full`
  (`int8_rdna2`), it runs and the watermark reads
  `FSR4-i8-2 Upscale 4.1.2 … Source: Driver` (verified 29-dec-2026 in the ship menu).
  The earlier "4.1.2 crashes HD2" result in [docs/fsr4-hd2.md](docs/fsr4-hd2.md) came from
  the old 20261015 base and is superseded.
- HD2's own `amd_fidelityfx_upscaler_dx12.dll` (4.0.3) is untouched; the upgrade goes through
  the driver path.
- Games without FSR 3.1 (DLSS/XeSS-only or older FSR) still need OptiScaler; this bundle does
  not include it.

## Provenance

- Base: `proton-cachyos-11.0-20261204-slr-x86_64.tar.xz`, SHA-512
  `107a7eed1eff32bd603abc770d384a2db06299e1eeeed73d90b102c0cc294407a5dfb1ed3770a519a1dc21c5142ccf1325f3aee4904073f8e141fa2abfb9754c`
- Driver: `amdxcffx64.dll` from AMD Adrenalin 26.10.1 (`win11-c`), FSR 4.1.2 (FileVersion
  `2.4.0.4370`), MD5 `d044b9133f11a5e4c6d286455215c419`, bundled at
  `files/share/fsr4/amdxcffx64.dll`.

## Logbook

What was tested for HELLDIVERS 2 and what is still open:
[docs/fsr4-hd2.md](docs/fsr4-hd2.md).

## Licensing

Proton is BSD-3-Clause (Valve); CachyOS changes and `protonfixes` are GPL-3.0. The bundled
`amdxcffx64.dll` is AMD's proprietary driver binary from Adrenalin 26.10.1 — included in
this bundle for personal use only, not licensed for redistribution. Not affiliated with
Valve, CachyOS or AMD.
