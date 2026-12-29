# FSR 4 en HELLDIVERS 2 — qué se probó y qué queda

Actualizado: 10-dic-2026 · consola: Legion Go S (Ryzen Z2 Go, Radeon 680M, RDNA2, SteamOS)

Objetivo de la sesión: meter **FSR 4.1.2** en HD2 con el mecanismo de CachyOS (driver en
el prefix, sin flags, sin tocar archivos del juego). **Resultado: no es posible hoy.**
_(Superado el 29-dic-2026: ver la última sección.)_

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

## Actualización 10-dic: por qué todo experimento de driver era inútil

Medido en vivo, con watermark (`FSR_WATERMARK=1`): **HD2 escala con su propio DLL, no con el driver.**

| Evidencia | Dato |
| --- | --- |
| DLL del juego | `FileVersion 4.0.3.604`, `AMD FidelityFX (DirectX) Upscaler Library`, **0 referencias a loader**, md5 `3C05C3D8…` |
| Driver instalado en la prueba | `2.4.0.4541` (Adrenalin 26.11.2, md5 `59B5C253…`), gates parcheados: Navi2 true, **FSR3 false** |
| Watermark en pantalla | **`FSR3 upscale`**, build 9-dic-2025 |

Si HD2 consumiera los providers del driver, con el gate FSR3 en `false` y Navi2 en `true` el
watermark habría dicho FSR4 (o no habría FSR). Dijo FSR3 → **el escalado sale del DLL 4.0.3 del
juego**; el driver se carga (shim `amdxc64`) pero no participa.

Consecuencias:
- Ningún cambio de driver (4.1.1, 4.1.2 4370/4541, con o sin gates forzados) altera nada en HD2.
- El único camino sería sustituir el DLL del juego → crashea (sin loader + GameGuard).
- FSR 4 en HD2 depende de que Arrowhead actualice su SDK. Techo actual: **FSR 3.1.x**.

### Bug propio encontrado por el camino

El fichero `version` del runtime llevaba un espacio final (`... driver-only) \n`); Proton lo
marcaba `CRIT: Version string ... is invalid` en cada arranque y las pruebas de 4.1.2 crasheaban
por eso. Corregido: `1792530497 proton-fsr4-lite`.

### Logs

El log de Proton se llama `steam-<appid>-<nombre-del-runtime>.log` (sufijo de versión), no
`steam-<appid>.log`. Y `PROTON_LOG=1` en launch options no llega a Proton; hay que usar
`user_settings.py` dentro del runtime.

### RVAs de los gates en 2.4.0.4541 (para forzar modelos)

`lite 0x112ac0` · `navi2 0x113530` · `fp8 0x110820` · `fsr3 0x110950` (en 4370 eran
`0x112b80`, `0x1135f0`, `0x1108e0`, `0x110a10`). Parche: `mov al,1; ret` = `B0 01 C3` (activar),
`xor al,al; ret` = `32 C0 C3` (desactivar).

### Estado final de la consola

- Driver `4.1.1` (`398EA93C…`, el del manifiesto = CachyOS stock), tracking válido.
- Uppsaler del juego `4.0.3` (`3C05C3D8…`), original.
- Sin blobs en `~/.local/share/fsr4/`, sin `user_settings.py`, logs borrados.
- Runtime `proton-fsr4-lite` sigue disponible y es útil solo en juegos con loader.

---

## Actualización 29-dic-2026: HD2 sí corre FSR 4.1.2 (supera lo anterior)

Misma consola (Legion Go S, 680M, SteamOS), con:

- Base `cachyos-11.0-20261204-slr` (Proton-CachyOS)
- Driver `amdxcffx64.dll` 4.1.2 de Adrenalin 26.10.1, MD5 `D044B913…`
- `FSR4_MODEL=int8_rdna2` (FSR4-i8-2)
- Tool parcheado `proton-fsr4-lite` (nombre en Steam: `Proton FSR4 Lite`), HD2 mapeado a él

Resultado en el menú de la nave con `PROTON_FSR4_INDICATOR=1`:

```
FSR4-i8-2 Upscale 4.1.2  DRS 2.00x  Source: Driver
```

Captura: `~/Pictures/fsr412_prueba_HD2.png` en la consola.

Revisión de la conclusión anterior:

- Con la base 20261015 los intentos de 4.1.2 crasheaban (probablemente por el `version` con
  espacio final, ya corregido, y/o el shim viejo). Con 20261204 + modelo Navi2 forzado
  funciona y el watermark confirma que escala el driver.
- El DLL del juego sigue siendo su `amd_fidelityfx_upscaler_dx12.dll` 4.0.3 (no se tocó).
- El bundle `proton-fsr4-lite.tar.xz` lleva la base 20261204, el driver 4.1.2 dentro
  (`files/share/fsr4/amdxcffx64.dll`) y el switch `FSR=full|lite` (ver README).

### Auto (sin `FSR`) medido el 29-dic-2026

HD2 lanzado con `proton-fsr4-lite` (bundle v7.0.0) y sin `FSR=…` (solo `mako-run`):
watermark `FSR4-i8 Upscale 4.1.2  DRS 1.70x  Source: Driver` → el driver elige el
INT8 genérico (`FSR4-i8`). Con `FSR=full` se fuerza `FSR4-i8-2` (modelo RDNA2).
Captura: `~/Pictures/fsr412_default_HD2.png`.

### Corrección 29-dic-2026 (tarde): default = `FSR4-i8-2`

Por defecto (sin `FSR` en opciones de inicio) el bundle v7.0.1 fuerza `FSR4_MODEL=int8_rdna2`
→ `FSR4-i8-2`. El comportamiento anterior (sin `FSR` → auto del driver → `FSR4-i8`) queda
disponible con `FSR=auto %command%`. `FSR=lite %command%` sigue dando `FSR4L-i8`.

Verificado en vivo con v7.0.1 sin `FSR` (solo `mako-run`): watermark
`FSR4-i8-2 Upscale 4.1.2  DRS 1.70x  Source: Driver`. Captura:
`~/Pictures/fsr412_default_i8-2_HD2.png`.

### A/B driver 2.4.0.4370 (26.10.1) vs 2.4.0.4541 (26.12.1) — 29-dic-2026

Medido con MangoHud (CSV, `log_interval=100`) en el menú de la nave de HD2 con el bundle
v7.0.1 (`FSR4-i8-2 Upscale 4.1.2`, escena GPU-bound sin cap: ~1200 fps, GPU 99%), ventana de
45 s (`t=45..90 s` de cada arranque):

| DLL | fps mediana | fps media (>300) | frametime mediana | p99 ft | filas <300 fps |
| --- | --- | --- | --- | --- | --- |
| `2.4.0.4370` (26.10.1, bundle actual) | 1218.3 | 1238.9 | 0.821 ms | 36.7 ms | 15/448 |
| `2.4.0.4541` (26.12.1, MD5 `75A0E0D5…`) | 1228.8 | 1223.5 | 0.814 ms | 37.5 ms | 27/448 |

Sin diferencia medible: mediana +0.9%, media recortada -1.2% (ruido); los hitches de
~25–40 ms aparecen en ambos. Ambas DLL dan el mismo watermark `FSR4-i8-2 Upscale 4.1.2`.
El bundle v7.0.2 pasa a empaquetar `2.4.0.4541` (último de 26.12.1) aunque no haya mejora
medible. Logs: `.artefacts/fsr-fps-ab/`.
