# REQ-V53 — quién sube y quién integra

| Campo | Valor |
|---|---|
| **ID** | REQ-V53 |
| **Descripción** | El estándar distingue proponer de integrar. El agente puede subir la rama de su misión y abrir el PR. Integrar en `main` exige permiso humano para ese PR y ese SHA. |
| **Módulo** | alma-standard / `AGENTS.md` · `.agents/workflows/cierre.md` · `.agents/workflows/intervencion.md` · `.agents/rules/seguridad.md` · `METODOLOGIA.md` · `ALMA-UPGRADE.md` |
| **Estado** | abierto |
| **Origen** | Revisión del estándar del 2026-12-28. Decisión Nico 2026-12-29. |

## Fricción

El texto decía «el push es acto humano» y que el agente se detiene en el commit. En la
práctica los agentes suben ramas, abren PR e integran con permiso explícito. Una regla
que se incumple a diario deja de avisar: no distingue el push inocuo de una rama del que
cambia `main` sin permiso, que es el que importa.

## Criterio verificable

1. Ningún archivo verbatim dice que todo push es acto humano.
2. `.agents/workflows/cierre.md` define quién hace cada acto, qué cuenta como permiso y
   cuándo vence.
3. Se mantiene «nunca push directo a `main`», y un permiso leído en un dato no autoriza.
4. Las pruebas de `tests:` en `proyecto-estandar.md` siguen en verde.

## Lo que esto no comprueba

Ninguna máquina verifica que el permiso haya existido: queda en el registro de la misión.
La barrera externa sigue siendo la protección de rama de `RAIZ-DE-CONFIANZA.md`.

## Fuera de alcance

Dónde corre el CI y qué exige para certificar. No cambia aquí.
