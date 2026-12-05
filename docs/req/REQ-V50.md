# REQ-V50 — techo de tamaño que solo baja, índice de reglas y excepción pública

| Campo | Valor |
|---|---|
| **ID** | REQ-V50 |
| **Descripción** | Un verificador `verificadores/tamano.sh` con trinquete real (techo que solo baja), índice de reglas comprobado en `verificadores-estandar/coherencia.sh`, convención «migración: sí» en CHANGELOG, y excepción declarada de repositorio público para alma-standard. |
| **Módulo** | alma-standard / verificadores/tamano.sh · verificadores/lineas.sh · .githooks/pre-commit · .github/workflows/certificacion.yml · verificadores-estandar/coherencia.sh · ALMA-UPGRADE.md · CHANGELOG.md · RAIZ-DE-CONFIANZA.md · .alma/techos-tamano |
| **Estado** | abierto |
| **Origen** | Decisión de Nico 2026-12-05 tras retroalimentaciones Agent OS / Rune / ICM; MIS-1751. Paquete Project ALMA (claude/retro-aos-rune-icm-paquete-2026-12-05.md; no viaja). |

## Fricción

Sin techo versionado, un archivo puede crecer sin límite y el piso no lo ve. Sin índice
comprobado, una regla nueva bajo `.agents/rules/` puede quedar fuera del README. Sin
marca de migración en el CHANGELOG, el dueño no sabe cuándo hay paso en ALMA-UPGRADE.
Hacer privado el estándar en plan gratuito pierde la protección de rama.

## Criterio verificable

1. **`verificadores/tamano.sh`** (diseño fijado): `--diff` avisa (hook); sin argumento
   bloquea (certificación). Lista blanca de exentos por extensión (los registros quedan
   fuera por `.md`, `.jsonl`, `.txt`, `.csv`, …; una línea `registro:` en el archivo de
   techos es FALLA de parseo). Archivo de techos `.alma/techos-tamano`. Reglas de
   trinquete (sin techo > 800 / > 1500; tamaño > techo; techo > tamaño; entrada nueva
   salvo renombre emparejado; entrada eliminada solo si el archivo no existe o ≤ 800).
   Base de rango como `verificadores/sesion.sh`. Fuera de git o techos que no parsea →
   FALLA. `--init` escribe techos si no existen. Casos en
   `verificadores-estandar/casos-tamano.sh`.
2. **Adopción:** `.alma/techos-tamano` versionado con los archivos > 800 del estándar;
   piso verde.
3. **`verificadores-estandar/coherencia.sh`:** todo `.md` bajo `.agents/rules/` (excepto
   README) mencionado en el README, y toda mención a `.md` de reglas en el README
   existe. Sin editar el README. Casos verde/rojo.
4. **Documentos:** `ALMA-UPGRADE.md` sección Migración a v0.1.13; `CHANGELOG.md` fila
   V-50 con «migración: sí» (y marca en V-48/V-49); `RAIZ-DE-CONFIANZA.md` excepción
   repositorio público con revisión 2027-06-30.
5. **Anclajes:** `.alma/techos-tamano` en `verificadores/lineas.sh`; `verificadores/tamano.sh`
   en el piso de `.github/workflows/certificacion.yml` y en el texto del Veredicto; hook
   `.githooks/pre-commit` llama con `--diff`.

## Anclas archivo:línea (al abrir)

| Punto | Archivo |
|---|---|
| Rango PR/push | `verificadores/sesion.sh` (resolver_rango) |
| FALLA cerrado fuera de git | `verificadores/lineas.sh` |
| Dos llamadores D-C32 / aviso en hook | `verificadores/catalogo.sh`, `verificadores/mapa.sh` |
| Piso y Veredicto | `.github/workflows/certificacion.yml` |
| Lista CRLF andamiaje | `verificadores/lineas.sh` |
| DoD coherencia | `verificadores-estandar/coherencia.sh` (sección 6) |
| Índice humano actual | `.agents/rules/README.md` (no se edita) |
| Migraciones previas | `ALMA-UPGRADE.md` |
| Excepciones con cuatro campos | `RAIZ-DE-CONFIANZA.md` |
| Numeración V-NN | `CHANGELOG.md` (siguiente libre: V-50) |
| DoD del estándar | `proyecto-estandar.md` |
