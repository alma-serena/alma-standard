# REQ-V51 — el catálogo corre después de `composer install` cuando hay anexo PHP

| Campo | Valor |
|---|---|
| **ID** | REQ-V51 |
| **Descripción** | En `.github/workflows/certificacion.yml`, cuando el anexo de runtime PHP está activo, el paso del catálogo (piso, bloqueante) corre después de `setup-php` + `composer install`. Sin anexo PHP, el catálogo conserva su lugar en el piso. No se debilita ninguna comprobación de `verificadores/catalogo.sh`. |
| **Módulo** | alma-standard / `.github/workflows/certificacion.yml` · `verificadores-estandar/` · `CHANGELOG.md` · `ALMA-UPGRADE.md` |
| **Estado** | abierto |
| **Origen** | Diagnóstico MIS-1759 (consola): el piso fallaba siempre en CI con `tokens-base` bajo `vendor/`. Autorización Nico 2026-12-05 · MIS-1786. |

## Fricción

`.github/workflows/certificacion.yml` corría `verificadores/catalogo.sh` en el piso
**antes** del anexo PHP. `verificadores/catalogo.sh` exige que exista `tokens-base`
cuando está declarado (líneas 205-207) y las comprobaciones 13–15 usan `php -r`
(líneas 683-834). Con `tokens-base` bajo `vendor/`, el job falla en CI aunque en
el PC (con `vendor/` ya instalado) dé verde. Medido: consola `main`, run
`47372322699`.

## Causa (archivo:línea)

| Pieza | Dónde |
|---|---|
| Catálogo en el piso, antes del anexo | `.github/workflows/certificacion.yml:51-52` |
| `composer install` del anexo, después | `.github/workflows/certificacion.yml:96-100` |
| `tokens-base` debe existir como archivo | `verificadores/catalogo.sh:205-207` |
| Comprobaciones 13–15 con `php -r` | `verificadores/catalogo.sh:683-834` |
| Interruptor del anexo | `verificadores/anexo-php.sh` (outputs `activar`) |

## Cambio

1. Adelantar la detección del anexo PHP (solo parsea `proyecto-*.md` /
   `composer.json`; no necesita PHP instalado) para poder condicionar el catálogo.
2. Dos pasos de piso «catálogo»:
   - sin anexo (`activar != 'si'`): mismo lugar histórico (tras secretos, antes de
     tamaño/sesión);
   - con anexo (`activar == 'si'`): después de `setup-php` + cache +
     `composer install`.
3. El catálogo sigue siendo piso no declarable y bloqueante; el Veredicto lo sigue
   nombrando. `verificadores/catalogo.sh` no se debilita.
4. Caso en `verificadores-estandar/casos-certificacion-orden.sh` que falle si el
   YAML vuelve a poner el catálogo incondicional antes de `composer install` con
   anexo activo.

## Criterio verificable

1. Con anexo PHP activo, en el YAML el catálogo condicionado a `activar == 'si'`
   aparece después de `composer install` y sigue siendo paso de piso.
2. Sin anexo PHP, el catálogo condicionado a `activar != 'si'` conserva su lugar.
3. Un caso sobre el YAML detecta el orden incorrecto (fixture del orden viejo en rojo;
   workflow actual en verde).
4. CHANGELOG fila V-51 con **migración: sí**; paso en `ALMA-UPGRADE.md`.
