# FSR 4 en HELLDIVERS 2 — qué se probó y qué queda

Actualizado: 10-dic-2026 · consola: Legion Go S (Ryzen Z2 Go, Radeon 680M, RDNA2, SteamOS)

Objetivo de la sesión: meter **FSR 4.1.2** en HD2 con el mecanismo de CachyOS (driver en
el prefix, sin flags, sin tocar archivos del juego). **Resultado: no es posible hoy.**

## Estado actual de la consola (lo que funciona)

| Pieza | Valor |
| --- | --- |
| `Helldivers 2/bin/amd_fidelityfx_upscaler_dx12.dll` | **4.0.3** `3C05C3D8CD29DB65E035D6B17DDDFE29` |
| `compatdata/553850/pfx/.../system32/amdxcffx64.dll` | **4.1.1** `398EA93C15D554EFB7ECE1F4CD057554` |
| Backup del driver | `...amdxcffx64.dll.bak-4.1.1` |
| Backup del upscaler | `...amd_fidelityfx_upscaler_dx12.dll.bak` |
| Runtime instalado | `proton-fsr4-lite` (v6.1.0, base estable 20261015, bloque driver-only) |
| Mapeo de 553850 | `proton-fsr4-lite` |
| Launch options | `PROTON_LOG=1 /home/deck/.local/bin/mako-run %command%` (quitar `PROTON_LOG=1` si molesta) |
| Blob 4.1.2 | **eliminado** de `~/.local/share/fsr4/` → el runtime usa el manifiesto (4.1.1) |

Con esto HD2 arranca y usa FSR4 **4.1.1** por driver, igual que Proton-CachyOS de stock.

## Artefactos guardados (en el Mac, `.artefacts/`, gitignored)

| Archivo | MD5 | Qué es |
| --- | --- | --- |
| `amdxcffx64_4.1.1_original.dll` | `398EA93C…` | driver que usa CachyOS |
| `amdxcffx64_4.1.2_original.dll` | `D044B913…` | driver 4.1.2 (2.4.0.4370) extraído de Adrenalin 26.10.1 |
| `amdxcffx64_4.1.2_litegate.dll` | `D28E9CC2…` | idem, gate `FSR4L-i8` forzado true |
| `amdxcffx64_4.1.2_navi2gate.dll` | `D48BAE8F…` | idem, gate `FSR4-i8-2` (Navi2) forzado |
| `amd_fidelityfx_upscaler_dx12.dll` | `C9B73B38…` | SDK upscaler 4.1.2 |
| `amd_fidelityfx_loader_dx12.dll` | `08561837…` | SDK loader 4.1.2 |
| `amd_fidelityfx_framegeneration_dx12.dll` | `3F3592DB…` | SDK framegen 4.1.2 |

Fuente del driver: `whql-amd-software-adrenalin-edition-26.10.1-win11-c.exe` →
`Packages/Drivers/Display/WT6A_INF/B026676/amdxcffx64.dll` (FileVersion `2.4.0.4370`).
Gates documentados por `skare-sandbox/fsr4-free-model-selection-patch`: `FSR4` `0x1108e0`,
`FSR4-i8` `0x112360`, `FSR4L-i8` `0x112b80`, `FSR4-i8-2` `0x1135f0`.

## Experimentos y resultados

| # | Configuración | Cómo | Resultado |
| --- | --- | --- | --- |
| 1 | driver 4.1.1 + upscaler 4.0.3 | stock CachyOS | ✅ **funciona** |
| 2 | driver 4.1.1 + upscaler 4.1.2 (archivo en `bin/`) | swap de archivo | ❌ crash a 11 s |
| 3 | driver 4.1.2 vanilla + upscaler 4.0.3 | blob driver-only | ❌ crash a 2 s |
| 4 | driver 4.1.2 + gate Lite forzado | blob parcheado | ❌ crash a 1 s |
| 5 | driver 4.1.2 + gate Navi2 forzado | blob parcheado | ❌ crash a 1 s |
| 6 | set completo 4.1.2 (driver + upscaler + loader + framegen) | archivos en `bin/` + blob | ❌ crash a 1 s |
| 7 | set completo con `PROTON_LOG=1` | intento de log | crash igual; **no se generó** `steam-553850.log` |

Notas de los experimentos:
- Los 4 tiempos distintos (✅/11 s/2 s/1 s) muestran que cuanto más 4.1.2 metes, antes muere.
- GameGuard no escribió sus `.erl` en el intento de 23:49 → apunta a fallo en el registro de
  providers (`UpdateFfxApiProvider`/`Ex`), no al anticheat.
- `protonfixes.log` confirma que el driver 4.1.2 **sí se instaló** (`Automatic fsr4 upgrade
  enabled`) y que no fue sobrescrito.
- Exports de 4.1.1 y 4.1.2 son idénticos (2 funciones), así que no es un fallo de carga.

## Conclusión

HD2 carga su propio upscaler **4.0.3** (sin loader) y habla con el driver vía `ffx_api`. El
driver **2.4.0** (4.1.2) registra providers de otra generación que el 4.0.3 no consume → aborta.
CachyOS acierta porque **sirve 4.1.1 (2.3.0.2913)**, no porque tenga un truco.

En Windows funciona porque allí se instala el set coherente de Adrenalin y el upgrade de FSR4
va por **whitelist** de juegos; HD2 no está en ella, así que usa su propio 4.0.3 sin tocar el
backend nuevo. Mezclar generaciones a mano crashea igual.

Contexto upstream:
- `CachyOS/proton-cachyos#325` (abierto): pide driver nuevo; loathingKernel responde que la
  nightly ya acepta `PROTON_FSR4_UPGRADE=<ruta absoluta>` (lo que usamos).
- `CachyOS/proton-cachyos#340` (**merged**): `PROTON_FSR4_MODEL` — selección de modelo sobre
  el DLL 4.1.2.
- `loathingKernel/proton-upscalers`: añadió SDK 4.1.2 (30-oct) pero **ningún driver 4.1.2**.

## Pendiente (para mañana)

1. **Eje no probado: Wine nightly + driver 4.1.2.** El shim `amdxc64`/vkd3d de la nightly es
   más nuevo. Probabilidad baja (~15 %). Coste ~15 min (rebuild runtime nightly + 400 MB).
2. **`PROTON_LOG=1` no generó log.** Averiguar por qué (¿`mako-run` limpia env? ¿Steam no pasa
   la asignación?) y conseguir el log antes de seguir con pruebas a ciegas.
3. **Upgrade seguro de HD2: upscaler 4.0.3 → 4.1.1** con driver 4.1.1 (misma generación, sin
   riesgo). 2 min.
4. **4.1.2 donde sí entra:** juegos con loader (p.ej. Cyberpunk 2077) usando el blob
   `D044B913…` en `~/.local/share/fsr4/amdxcffx64.dll`.
5. Revisar si AMD publica un driver 4.1.2 que HD2 acepte (o si alguien porta el 2.4 a 2.3).

## Comandos útiles

Reinstalar el blob de driver 4.1.2 (para juegos con loader):

```bash
mkdir -p ~/.local/share/fsr4
cp amdxcffx64_4.1.2_original.dll ~/.local/share/fsr4/amdxcffx64.dll
```

Volver HD2 a stock si algo queda raro:

```bash
P=~/.local/share/Steam/steamapps/compatdata/553850/pfx/drive_c/windows/system32
cp "$P/amdxcffx64.dll.bak-4.1.1" "$P/amdxcffx64.dll"
G=~/.local/share/Steam/steamapps/common/Helldivers\ 2/bin
cp "$G/amd_fidelityfx_upscaler_dx12.dll.bak" "$G/amd_fidelityfx_upscaler_dx12.dll"
rm -rf ~/.local/share/fsr4/amdxcffx64.dll
```

Comprobar qué driver hay instalado:

```bash
md5sum ~/.local/share/Steam/steamapps/compatdata/553850/pfx/drive_c/windows/system32/amdxcffx64.dll
# 398EA93C… = 4.1.1 (CachyOS) · D044B913… = 4.1.2
```
