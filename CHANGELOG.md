# CHANGELOG — alma-standard

Todo cambio nombra su origen. Un cambio sin origen registrado no entra (SAD-08).

Convención: cuando la versión exige un paso del dueño en `ALMA-UPGRADE.md`, la fila
lleva **migración: sí** en la columna «Por qué».

## v0.1.16 — 2026-12-29

Tres controles que existían de nombre y no detenían lo que decían detener, y la regla
de quién sube y quién integra.

| | Qué | Por qué |
|---|---|---|
| **V-52 · secretos** | `verificadores/secretos.sh` reconoce ocho formatos más en un texto suelto, en `--diff` y en árbol: token fino de GitHub (`github_pat_`), Groq, token de bot de Telegram, Hugging Face, NVIDIA, Stripe (secretas y restringidas, live y test), secreto de cliente de Google OAuth y URL con usuario y clave adentro. En una URL, una clave que es solo un marcador (`${VAR}`, `$VAR`, `<algo>`) no cuenta como clave. La salida sigue mostrando ruta y línea, nunca el valor. Casos por formato en `verificadores-estandar/casos-secretos.sh` (uno que falla y sus parecidos que pasan, en los dos modos; las claves de prueba se arman al correr) | REQ-V52 · Autorización Nico 2026-12-29 · una clave de estos proveedores, sin `token=` delante, pasaba en verde · **migración: sí** |
| **V-52 · integridad** | `verificadores/integridad.sh`, paso nuevo del piso en `.github/workflows/certificacion.yml`: descarga el manifest publicado en el release de la versión que el proyecto declara y compara con él los archivos verbatim del índice. No confía en `.alma/manifest.sha256` (si existe y difiere, falla) ni lee variables de entorno. Sin red, sin release o con un manifest ilegible **falla** y dice que no pudo comprobar, distinguiendo «SIN RED» de «archivo cambiado». Sin versión declarada, falla. El propio estándar se reconoce por el remoto del clon y se declara como no comprobado. No va en el hook. Casos sin red en `verificadores-estandar/casos-integridad.sh` | REQ-V52 · Autorización Nico 2026-12-29 · un PR que solo vaciaba un verificador quedaba en verde · **migración: sí** |
| **V-52 · excepciones** | `verificadores/excepciones.sh`, paso nuevo del piso: cada excepción de la sección «Excepciones declaradas» lleva `excepcion-revision: AAAA-MM-DD`. Avisa desde 30 días antes, falla al día siguiente del vencimiento, y falla si la fecha falta, no es válida, si la sección falta o está vacía, si hay texto antes de la primera excepción, o si hay más de un `proyecto-*.md` en la raíz (también en integridad). `ninguna` sigue pasando. `dod-revision:` no cambia. Sin `date -d`. Casos con la fecha de hoy fija en `verificadores-estandar/casos-excepciones.sh`. La plantilla de proyecto trae el campo | REQ-V52 · Autorización Nico 2026-12-29 · «cuándo se revisa» era prosa y ninguna excepción vencía · **migración: sí** |
| **V-53** | El agente puede subir su rama y abrir el PR; integra solo con permiso humano para ese PR y ese SHA. Nadie empuja directo a `main`; un tag o un release piden permiso aparte. `AGENTS.md`, `.agents/workflows/cierre.md` (sección «Ancla»), `.agents/workflows/intervencion.md`, `.agents/rules/seguridad.md`, `METODOLOGIA.md`, `ALMA-UPGRADE.md` | REQ-V53 · Decisión Nico 2026-12-29 · el texto decía «el push es acto humano» y la práctica era otra |

## v0.1.15 — 2026-12-17

Experimento, **sin cambio normativo**: no toca `.agents/rules/` ni ESP-006. La enmienda
de ESP-006 llega solo tras ~5 misiones de interfaz sin falsos positivos.

| | Qué | Por qué |
|---|---|---|
| **MIS-2013** | `herramientas/capturas/arbol.mjs`: árbol de accesibilidad por pantalla (`ariaSnapshot` de Playwright) normalizado a texto estable (uuid, fechas, horas, tiempos relativos, hex, números largos, `data-volatil`); cinco reglas que fallan (`control-sin-nombre`, `imagen-sin-alt`, `campo-sin-etiqueta`, `encabezado-salta-nivel`, `main-multiple`); lista de pantallas desde un archivo fijo del consumidor; golden por pantalla con `--pantallas` (declaradas) y `--actualizar` (solo esas); veredicto final `veredicto: pasa\|falla` con conteos y lo no comprobado, salida ≠ 0 si falla. Páginas de prueba en `herramientas/capturas/fixtures/arbol/`, tests en `herramientas/capturas/test/`, README de la herramienta | Decisión Nico 2026-12-05 (paquete «retro-aos-rune-icm», puntos 3.1 y 3.2), confirmada 2026-12-09 · primera de dos misiones (la segunda: la consola lo adopta) · **migración: no** |
| **MIS-2298** | `herramientas/capturas/lib/arbol.mjs`: `parsearArbol` acepta las líneas que YAML cita entera (`- 'heading "a: b" [level=1]'` con `''` escapado; `- "heading \"a: b\" [level=1]"` con `\"` y `\\`) y las interpreta igual que las sin comillas; antes `encabezado-salta-nivel` daba el falso positivo `h- → h2` por no reconocer la línea. Sin cambio en otras reglas ni en el umbral. Casos en `herramientas/capturas/test/arbol.test.mjs` (comillas simples, dobles, escapes y control sin comillas) | Hallazgo de MIS-2295 (consola, 2026-12-16) · decisión Nico 2026-12-16: arreglarlo aquí, aparte de la tanda de la consola · sin versión publicada · **migración: no** |

## v0.1.14 — 2026-12-06

Primer tag después de `v0.1.13`. Incluye [#31](https://github.com/alma-serena/alma-standard/pull/31) (MIS-1841: clave SSH opcional para paquetes privados en `certificacion`).

| | Qué | Por qué |
|---|---|---|
| **MIS-1841** | `.github/workflows/certificacion.yml`: dos pasos opcionales antes de `composer install` (anexo PHP activo y secret `ALMA_DEPLOY_KEY_SSH` no vacío): clave al agente SSH y `github.com` en `known_hosts` con la clave de host publicada, huella ed25519 verificada; sin `ssh-keyscan`. Sin el secret, no corren. Guía en `.agents/rules/anexos/laravel.md` (deploy key de solo lectura, repositorio `vcs` con URL `git@github.com:…`) | Decisión Nico 2026-12-06 (ruta A) · consola: `composer install` fallaba con `alma/ui-laravel` por ruta local y `COMPOSER_AUTH` vacío · MIS-1825 bloqueada por el hook OPS-07 n1 · **migración: sí** |

## v0.1.13 — (sin tag aún)

PR de V-50 y V-51. Tag y release: acto posterior de Nico.

| | Qué | Por qué |
|---|---|---|
| **V-51** | `.github/workflows/certificacion.yml`: con anexo PHP activo, el catálogo (piso bloqueante) corre después de `setup-php` + `composer install`; sin anexo, conserva su lugar tras secretos. Casos `verificadores-estandar/casos-certificacion-orden.sh`. `verificadores/catalogo.sh` sin debilitar | REQ-V51 · MIS-1786 · diagnóstico MIS-1759 (catálogo antes de `vendor/` en CI) · Decisión Nico 2026-12-05 · **migración: sí** |
| **V-50** | `verificadores/tamano.sh` (techo que solo baja; `--diff` avisa / sin arg bloquea; `--init`; `.alma/techos-tamano`), piso en `.github/workflows/certificacion.yml` y hook; índice de reglas en `verificadores-estandar/coherencia.sh` §6; casos `verificadores-estandar/casos-tamano.sh` y `verificadores-estandar/casos-coherencia-indice.sh`; excepción «repositorio público» en `RAIZ-DE-CONFIANZA.md` | REQ-V50 · MIS-1751 · Decisión Nico 2026-12-05 · **migración: sí** |

## v0.1.12 — 2026-11-26

Primer tag después de `v0.1.11`. Incluye [#26](https://github.com/alma-serena/alma-standard/pull/26) (MIS-971, MIS-983) y [#27](https://github.com/alma-serena/alma-standard/pull/27) (V-49).

| | Qué | Por qué |
|---|---|---|
| **V-49** | Ancla de la base de interfaz: regla en `.agents/rules/diseno.md` (§1, §4 E.4 dos modos de tema, §9 filas 7/11/13/14/15), anexo `.agents/rules/anexos/laravel.md` (`vcs` + versión exacta, `path` prohibido, flujo de cambio de versión y desarrollo con `dev-<rama>`), `verificadores/catalogo.sh` (comprobaciones 7, 11 adaptada a `@media dark` y `[data-tema="claro"]`, 13, 14, 15 con `php -r`), casos en `verificadores-estandar/casos.sh` y migración a v0.1.12 en `ALMA-UPGRADE.md` | REQ-V49 · Decisión Nico 2026-11-25; incidente MIS-1165 (la base servida por `path` sin merge) · **migración: sí** |
| **MIS-971** | Herramienta versionada `herramientas/capturas/`: Playwright captura 1440/390 × claro/oscuro, archivo de medidas (desborde, contraste WCAG, clic menores de 24 px), fixtures de prueba y README. `proyecto-estandar.md` declara `herramientas/` en el andamiaje. `verificadores-estandar/coherencia.sh` excluye node_modules/vendor al barrer referencias | Consola 2.3.3: agentes que tocan interfaz se revisan con capturas; MIS-753 dejó scripts sueltos en TEMP sin versionar |
| **MIS-983** | `sha256sum`/`shasum` de `verificadores/mapa.sh`, `verificadores-estandar/casos-mapa.sh` y `verificadores-estandar/manifest.sh` leen `</dev/null`; caso `verde-prod-stdin-cerrado` corre el mapa con stdin cerrado | El CI local lanza bash sin descriptor de entrada válido: `sha256sum` fallaba con «Bad file descriptor», el hash salía vacío y `verde-prod` daba rojo |

## v0.1.11 — 2026-11-16

Primer tag después de `v0.1.10`. Incluye [#23](https://github.com/alma-serena/alma-standard/pull/23) (V-46), [#24](https://github.com/alma-serena/alma-standard/pull/24) (V-47) y [#25](https://github.com/alma-serena/alma-standard/pull/25) (V-48).

| | Qué | Por qué |
|---|---|---|
| **V-48** | Artefacto obligatorio mapa de pantallas y flujos: plantilla del mapa en plantillas/, `verificadores/mapa.sh` (modo `--esp` y modo producto), campos `mapa:` / `mapa-origen:` y `pantallas:` en la misión. `verificadores/catalogo.sh` invoca el modo producto. Con `mapa: pendiente` no hay `conforme`. Ajustes tras el primer mapa real (ESP-005 / MIS-349): mermaid mixto (nodo con/sin `["nombre"]` en la misma arista), `Interfaz` también en celda de tabla, nota Windows LF/`git show`, detección CRLF en el script, casos verde/rojo; guardia CRLF en una línea; Interfaz sin distinguir mayúsculas | Decisión Nico 2026-10-02 (A7) confirmada 2026-11-16 (A + c). ESP-007 aceptada sin mapa; WorldWeaver mapa ACEPTADO. REQ-V48 · **migración: sí** |
| **V-47** | `verificadores/andamiaje.sh` y `verificadores/catalogo.sh` leen la ruta del manifest con `sed -E 's/^[0-9a-f]{64} [ *]//'`: aceptan el separador de texto (`  `) y el binario (` *`). Ya no colapsan espacios dentro de la ruta | Un manifest regenerado en Git Bash usa ` *`; con él `andamiaje` daba 8 FALLAS falsas (rutas con `*` delante) y `catalogo` derivaba mal. `sha256sum -c` (hook) ya aceptaba los dos. Medido sobre el árbol de `695e0fd` |
| **V-46** | Antes de un tag que cambie el workflow guardia-main.yml: prueba positiva en guardia-prueba (PR mergeado verde sin issue + push directo rojo con issue). Los dos run IDs van al CHANGELOG de esa versión. Sin eso no se etiqueta | v0.1.10 publicó la guardia; la prueba que demuestra que la alarma se entrega llegó después del texto de esa versión y no se reescribe |

## v0.1.10 — 2026-11-01

Primer tag después de `v0.1.9`. Incluye [#20](https://github.com/alma-serena/alma-standard/pull/20) (V-43) y [#21](https://github.com/alma-serena/alma-standard/pull/21) (V-44). El CHANGELOG había numerado V-44 como v0.1.11 antes de existir el tag; se publica como v0.1.10.

| | Qué | Por qué |
|---|---|---|
| **V-43 · MIS-014 · #20** | El anexo de runtime también se enciende si hay composer.json con require.php parseable (N.N). El campo php: explícito gana. Cache de vendor/ antes del composer install. Piso y DoD sin cambio | Un proyecto con Composer no debería necesitar un segundo interruptor para que la DoD encuentre vendor/. Medido: copiloto main, job rojo, piso verde |
| **V-44 · MIS-015 · #21** | Workflow guardia-main.yml: en cada push a main, por cada commit, la API de PRs asociados. Sin PR mergeado: 3 intentos con 10 s; si sigue vacío, el job falla y abre (o comenta) un issue. Merge commit y squash pasan. Rebase merge no verificado: se apaga en el repo. Convención: nunca push directo a main; la guardia lo hace visible, no lo impide | A15: main de copiloto sin protección. Un check rojo y un issue no son candado, pero dejan de ser silencio. La API puede tardar segundos en asociar el SHA del merge |
| **V-45** | `gh issue create/comment/list` llevan `--repo`. Sin checkout, `gh` sin `--repo` muere: `fatal: not a git repository`. Si la entrega falla: `ALARMA NO ENTREGADA` y exit 1. Sin etiqueta. `permissions` explícitos: contents/pull-requests read, issues write | Medido: guardia-prueba run 41262275712. El job detectó el push (intento 3) y no abrió issue |

---

## v0.1.9 — 2026-10-25

El primer run de `certificacion` en un consumidor Laravel (copihuelpe, run
40210232087) pasó el piso y murió en `vendor/autoload.php`. El workflow
verbatim no instalaba PHP ni Composer. A la vez, el barrido de secretos
castigaba un `.env` local ignorado, y la regla de un único trailer chocaba
con lo que inyecta el editor.

| | Qué | Por qué |
|---|---|---|
| **V-40 · H-e** | Campo `php:` (`N.N`) en `proyecto-<nombre>.md` activa el anexo de runtime: `setup-php` fijado por SHA y `composer install` con `COMPOSER_AUTH` solo en ese paso. Independiente de `anexo:`. Inválido → FALLA. El anexo no crea `.env` ni `APP_KEY` | El job distribuido evaluaba `php artisan test` sobre un runner sin `vendor/`. Un secret de repo no llega al job si el workflow no lo declara. Medido: 40210232087, piso verde, DoD exit 255 |
| **V-41 · I-01-H1** | `verificadores/secretos.sh` (árbol) barre `git ls-files --cached --others --exclude-standard`, filtra rutas ausentes en disco, mantiene las exclusiones. Sin repo git: FALLA. `--diff` no cambia. Ajuste: el prefijo de ruta no pasa por `sed` (`#` y `&` en el nombre) | El `grep` sobre el disco incluía `.env` ignorados. Un proyecto real no podía cerrar misión sin borrar su `.env`. En CI no hay `.env`; el daño era local. El `sed` del prefijo interpretaba `#` como delimitador y `&` como el match |
| **V-42 · I-01-H4** | `AGENTS.md` permite trailers de agente (cualquier capitalización, también los que inyecta el editor) y prohíbe URLs de sesión. `verificadores/sesion.sh` revisa el rango del PR o del push y corre como hook `commit-msg` | La regla de un único trailer la rompía el editor. Nadie miraba los mensajes. Una URL de sesión apunta a una conversación privada: no es registro |

Hallazgo abierto (no entra en esta versión): `actions/checkout@v4` sigue
sin fijarse por SHA. El resto de acciones nuevas sí. Otra versión.

---

## v0.1.8 — 2026-10-01

Identidad visual comprobable: el verificador deja de mirar solo el color. Decisiones
E.1–E.5 de la revisión de identidad visual 2026-09-30 (ESP-006).

| | Qué | Por qué |
|---|---|---|
| **V-35** | `verificadores/catalogo.sh` extiende la comprobación 6: **6b** número+unidad fuera de `var()`, **6c** `font-*`/`line-height`/`letter-spacing` no-`var()`, **6d** unidad pegada a interpolación Blade. Exentos: `0` y `%`. `.agents/rules/diseno.md` §4 lo documenta | §4 ya prohibía literales de tipografía y espaciado; el script solo miraba color. Medido en WorldWeaver: quince literales en ocho pantallas que el verde no veía |
| **V-36** | Bloque `roles-tokens` (17 roles) en `.agents/rules/diseno.md`; el verificador comprueba por sufijo `--alma-<rol>` en la unión base+marca. Aviso en convergencia, falla en conforme. Recomendados sin máquina: acento, media, tema oscuro, medidas de layout | Sin roles con nombre cada consumidor inventaba el suyo. La revisión fijó el piso comprobable |
| **V-37** | Campo opcional `tokens-base:` en la plantilla y en el verificador: toda propiedad `--alma-*` de `tokens:` debe existir en la base (**FALLA**). El anexo Laravel documenta `@import` + solo overrides. Las demás comprobaciones leen la unión | Hace falta capa de marca sin copiar la base; sin el campo el verificador no podía exigir inclusión de nombres |
| **V-38** | Contraste AA medido en pares de rol (ambos temas): 4.5 texto/acción/acento/sobre-acción; 3.0 `color-borde-control`. No resoluble → aviso con nombre. `outline: none\|0` sin `:focus-visible` en el mismo archivo → **FALLA** | Borde decorativo medido a 1.45:1; acento al límite. Sin medición el verde no afirmaba contraste ni foco de teclado |
| **V-39** | `.agents/rules/diseno.md` §7: la maqueta renderiza roles de token (contraste, escala, ambos temas). §9 nombra lo humano nuevo: jerarquía tipográfica, acento decorativo, calidad de marca, movimiento reducido, proporción en el marco. `verificadores-estandar/casos.sh` (14 casos) entra a `tests:` | Lo que la máquina no mide necesita nombre y ancla visual; sin casos el verificador nuevo no se puede hacer fallar `[C-16]` |

---

## v0.1.7 — 2026-09-27

Dos campos que el estándar exigía y nadie leía, encontrados por usar el estándar en el
primer proyecto que adopta una base.

| | Qué | Por qué |
|---|---|---|
| **V-32** | `verificadores/catalogo.sh` **lee `origen:`** —exigido cuando `interfaz: si`, y con una de las dos formas de `.agents/rules/diseno.md` §1: `desde cero`, o una base **con su versión**— y exige `maqueta:` presente. Y cualquier campo cuyo valor conserve el marcador de la plantilla es **FALLA** | `origen` y `maqueta` se declaraban y ningún verificador los miraba: escribirlos o no daba el mismo resultado, que es `[V-6]` una capa más abajo. El daño está medido: `plantillas/proyecto-EJEMPLO.md` traía `maqueta: /dev/catalogo` como ejemplo, WorldWeaver lo copió, nadie lo cambió, y esa ruta no existía —la que responde es `/alma-ui/maqueta`—. No fue deriva: fue un valor plausible que nadie comprobaba. De ahí que el chequeo general no sea «la maqueta es correcta» sino «este campo sigue sin rellenar», que es mecánicamente cierto y cubre **todos** los campos copiados, no solo el que se descubrió |
| **V-33** | `plantillas/proyecto-EJEMPLO.md` deja de traer una ruta plausible en `maqueta:` y trae un marcador. Su encabezado deja de afirmar que se comprueban todos los campos que lista | La plantilla plantaba el valor y afirmaba que se verificaba. Dos afirmaciones falsas que se sostenían entre ellas: la primera sobrevivía porque la segunda decía que alguien la miraba |
| **V-34** | La fila **Maqueta** de `.agents/rules/anexos/laravel.md` pasa a revisión humana, y `.agents/rules/diseno.md` §9 la nombra en «lo que ninguna máquina comprueba» | Esa fila prescribía `grep` de la ruta en `routes/` más `app()->environment()`. Medido sobre WorldWeaver con `alma/ui-laravel`: la ruta vive en `routes/maqueta.php` **del paquete** y la guarda de entorno está en su *service provider*, no dentro de la ruta. Las dos mitades fallan sobre una implementación correcta, y un chequeo que da rojo sobre código bueno es el que alguien desactiva —`.agents/rules/diseno.md` §4 ya lo dice de otra forma—. La causa es que el estándar se escribió cuando no existía ninguna base: «una ruta de la propia aplicación» no tenía competencia. Condición de salida declarada `[D-C41]`: se comprobará cuando haya forma de distinguir una maqueta propia de una que aporta la base, sin grepear `vendor/` |

---

## v0.1.6 — 2026-09-23

Dos precisiones que salieron de revisar si el estándar llega hasta la interfaz. Llega; lo
que no llegaba era nada de lo que alimentarse —y donde no podía comprobar, callaba.

| | Qué | Por qué |
|---|---|---|
| **V-30** | `.agents/rules/anexos/laravel.md` nombra `alma/ui-laravel`, no `alma/ui`, como base recomendada de este stack | Lo que ese anexo recomienda es Blade, Livewire y un tema de Tailwind: específico de un stack por construcción. Un nombre neutro sobre contenido de un solo stack es el defecto que `[V-2 / D-C21]` ya corrigió en las cinco reglas, que eran Laravel de principio a fin bajo nombres universales. Aquí el mismo defecto estaba escrito **en futuro** —«cuando exista `alma/ui`»— y por eso todavía era gratis: renombrar sin consumidores cuesta esta línea; con el paquete instalado, cuesta un renombre en cada proyecto que lo declare. El contrato neutro no se pierde, porque nunca estuvo en el nombre: es el bloque `roles-canonicos` de `.agents/rules/diseno.md`, diez roles sin una línea de código, que es lo que `verificadores/catalogo.sh` lee |
| **V-31** | `verificadores/catalogo.sh` **avisa** cuando el anexo declarado existe pero no trae bloque `raices-componentes`, y **falla** si en ese estado el catálogo se declara `conforme` | Había tres estados, no dos. `anexo: ninguno` avisaba; un anexo declarado que no existe fallaba; y un anexo que **existe y no declara raíces** —`.agents/rules/anexos/android.md` lo está a propósito— caía por la primera rama con la lista vacía y sin una línea que lo dijera. La comprobación 0b recorre esa lista: vacía, no recorre nada, y el control que `.agents/rules/diseno.md` §3 justifica con «una lista que escribe quien se beneficia de que sea corta no es un control» desaparecía sin ruido. Medido sobre un repo de prueba con `anexo: android`: antes, `0 aviso/s` y un `ok` que afirmaba «ninguna raíz conocida existe» —verdad porque la lista estaba vacía, no porque comprobara algo—. La severidad sigue la máquina del piso de diez roles `[D-C45]`: **entrar** así es legítimo, porque el anexo se deriva de la primera misión real del stack y exigirlo por delante es el error que D-C45 ya corrigió; **reclamar conformidad** así, no, porque es un estado que exime sin condición de salida comprobable `[D-C41]` |

---

## v0.1.5 — 2026-09-16

Dos precisiones que salieron de usar el estándar, no de leerlo.

| | Qué | Por qué |
|---|---|---|
| **V-28** | El paso 3 de `.agents/workflows/migracion-estandar.md` manda borrar con `git rm`, y dice que la comprobación mira el índice | `verificadores/andamiaje.sh` lee `git ls-files`. Un `rm` a secas deja la entrada indexada, así que el verificador sigue acusando huérfanos que ya no están en el disco. Apareció en el primer upgrade real: la instrucción normativa decía mal cómo borrar |
| **V-29** | `RAIZ-DE-CONFIANZA.md` gana la matriz de plataforma, **antes** de los cinco puntos, con lo medido y lo no medido separados | El documento advertía de una sola limitación —el punto 4 en cuenta personal— y hay una combinación entera donde no funciona nada: en cuenta personal con repositorio privado, GitHub responde 403 a la protección de rama. Un lector seguía cinco pasos irrealizables sin nada que se lo dijera, y un paso irrealizable se salta y deja de leerse `[V-14]`. La fila de organización queda **sin comprobar** y escrita como tal: una tabla con una celda honesta vale más que tres con una de memoria |

---

## v0.1.4 — 2026-09-15

El segundo hallazgo del primer upgrade real, también encontrado antes de ejecutarlo.

| | Qué | Por qué |
|---|---|---|
| **V-27** | `.github/workflows/manifest.yml` comprueba si existe el generador antes de hacer nada. Si no está, el run sale limpio explicando que este repositorio no publica manifest sino que lo descarga | El workflow viaja dentro de `.github/workflows/` y publicar un manifest es un acto del estándar, no de quien lo adopta. Hasta `v0.1.1` era solo inútil en un consumidor; con el generador mudado a `verificadores-estandar/` pasó a **fallar** en cuanto alguien etiquetara `v*`. Y no había salida: `verificadores/andamiaje.sh` exime `.github/workflows/`, el manifest lo lista, así que quedaría listado, presente y roto — imposible de borrar sin romper la integridad. La condición es sobre lo que hay, no sobre quién se es: preguntar «¿soy el estándar?» es el escape que `[V-19]` borró |

---

## v0.1.3 — 2026-09-15

Un hallazgo del primer upgrade real, encontrado antes de ejecutarlo.

| | Qué | Por qué |
|---|---|---|
| **V-26** | `verificadores/andamiaje.sh`: falla si bajo una raíz del manifest hay un archivo que el manifest no lista. Corre en el hook y en el piso. El paso 3 de `.agents/workflows/migracion-estandar.md` manda borrar lo que salió del conjunto | El upgrade reemplaza lo verbatim, pero nada borra lo que dejó de pertenecer: el hook comprueba que lo listado coincida, no que no sobre nada. `v0.1.2` sacó dos archivos de `verificadores/`, y en un consumidor se habrían quedado ahí para siempre — quien corriera el viejo coherencia.sh vería otra vez las 109 fallas de un problema ya resuelto. El manifest ya es la enumeración, así que no hace falta recordar el anterior: basta que no sobre nada `[D-C46]`. Con una excepción declarada y sus cuatro campos — `.github/workflows/` admite añadidos porque la plataforma fija esa ruta, y un proyecto tiene que poder poner ahí su propia CI |

---

## v0.1.2 — 2026-09-15

Las cuatro deudas que dejó el **primer consumidor real**. Ninguna se descubrió leyendo:
todas aparecieron al instalar el estándar en un proyecto de verdad y ver qué se rompía.
El hilo común es el mismo en las diez filas — donde había una declaración, ahora hay una
derivación o una comprobación.

| | Qué | Por qué |
|---|---|---|
| **V-16** | La viñeta de evidencia de `AGENTS.md` se ensancha: toda medición se cita junto al corpus sobre el que corrió | La regla cubría los runs de certificación, no las mediciones ad-hoc, y por ahí se coló un conteo de hallazgos cuyo corpus incluía la salida de quien medía. Una medición así se confirma sola: es `C-15` en forma de medición. No abre número de decisión — es el alcance que a la regla le faltaba |
| **V-17** | `AGENTS.md` fija la atribución: un único `Co-Authored-By`, sin URL de sesión | La convención no estaba escrita, así que la fijaba el arnés de cada sesión —los commits de `v0.1.x` llevan dos líneas, los posteriores ninguna, y ninguna de las dos cosas fue una decisión—. Eso es un actor no declarado escribiendo en el registro. La URL no viaja porque el repositorio es público y apunta a una sesión privada: una cita que ningún lector puede seguir |
| **V-18 · H-H11** | El nivel 2 se parte en **piso no declarable** —puente, `verificadores/secretos.sh`, `verificadores/catalogo.sh`— más la **DoD que el proyecto declara** en `tests:`. Sin `tests:` ejecutable el job falla, salvo excepción con `dod-excepcion-desde:` y `dod-revision:` que el propio job comprueba `[D-C41]`. El veredicto imprime el límite de lo que el verde afirma | `.github/workflows/certificacion.yml` viajaba verbatim y corría sobre el consumidor la DoD documental **del estándar**. En alma-hermes: 109 fallas —98 referencias de material importado, 9 de borradores, 1 de manifest, 1 de CHANGELOG ausente—, ninguna con significado sobre esa instalación. `INSTALACION.md` ya lo admitía en prosa mientras `RAIZ-DE-CONFIANZA.md` mandaba hacer requerido ese mismo check: la prosa avisaba y el mecanismo obligaba. Lo que el verde puede afirmar queda acotado en el propio job, porque `tests:` vive en el repositorio y un commit puede debilitarlo |
| **V-19 · H-H5** | El estándar estrena `proyecto-estandar.md` y pasa por el mismo workflow que impone. Se elimina la salida temprana «árbol del propio estándar» de `verificadores/catalogo.sh` | Esa exención no declaraba condición de salida, que es justo lo que `D-C41` exige. Al someterse el estándar a su propia regla la excepción deja de hacer falta: se borra en vez de documentarse. Medido antes de escribirlo — `verificadores/catalogo.sh` pasa sobre el árbol del estándar sin el escape |
| **V-20** | `verificadores-estandar/coherencia.sh` y `verificadores-estandar/manifest.sh` se mudan a `verificadores-estandar/`, **hermano y no hijo** de `verificadores/` | Son maquinaria del estándar y no DoD del consumidor. Como subdirectorio no servía: `git ls-files -- verificadores` arrastra los hijos, comprobado. Hermano sí queda fuera, y la pertenencia pasa a derivarse de dónde vive el archivo en vez de que alguien la recuerde `[D-C46]`. Un verificador nuevo del consumidor viaja por caer en la carpeta correcta |
| **V-21** | El veredicto del nivel 1 enumera **lo comprobado y lo NO comprobado**, con el comando textual que correrá el job | «Sin descuidos detectados» se lee como «todo bien», y el hook no puede afirmar eso: no corre la DoD del proyecto. Correrla aquí lo haría lento, y un hook lento enseña `--no-verify`, que apaga también el barrido de secretos `[D-C44]`. Así que el nivel 1 no pasa a predecir al nivel 2 — pasa a declarar en qué se diferencia |
| **V-22** | El cierre de misión corre el barrido de secretos **sobre el árbol**, no sobre el diff | De las cuatro comprobaciones de `verificadores/secretos.sh` dos son diff-only. Un secreto que entró en un commit anterior es invisible en local para siempre; la CI lo atrapa, pero ahí ya está en la rama. La ventana sin cubrir es la de en medio — commiteado y sin empujar, la única en que arreglarlo cuesta un `rebase` y no una rotación—, y la cadencia de misión es la que lo caro admite sin enseñar `--no-verify` |
| **V-23 · H-H12** | `plantillas/` entra al bloque verbatim; lo que vive solo en el repositorio del estándar se **enlaza**, no se cita por ruta; y `verificadores-estandar/coherencia.sh` gana la sección **1b**: todo archivo verbatim solo cita rutas del conjunto verbatim | Cuatro archivos que viajan citaban rutas que no viajan, y la sección 1 no las veía porque en el árbol del estándar sí resuelven: solo faltan del otro lado. Un agente en el consumidor recibía la orden de leer archivos que ahí no existen. `ALMA-UPGRADE.md` no viaja porque tres de sus cinco citas apuntan a lo que por diseño se queda: meterlo al bloque no lo arreglaría. Lo que impide la quinta cita rota es 1b, probada también en negativo |
| **V-24 · H-H7** | `verificadores/lineas.sh`: falla si algo que el andamiaje **ejecuta o parsea** tiene CRLF en el índice. Corre en el hook —antes del modo— y en el piso de la CI | Meter `.gitattributes` al bloque verbatim era lo obvio y lo peor: casi todo repositorio ya tiene el suyo, y «verbatim» significa copiar encima — el mismo daño que `INSTALACION.md` documenta haber causado con `AGENTS.md`. Así que se comprueba el efecto y no el mecanismo `[D-C46]`. Con `bash ./x.sh` el CRLF casi nunca grita: `cat .alma/modo-mision` devuelve `aplicacion\r`, ninguna rama del `case` coincide, y el hook acusa un modo inválido sobre un archivo que se ve correcto. Por eso va antes de la comprobación del modo. **No se pudo hacer fallar en el árbol del estándar** —su `.gitattributes` impide la condición—; se probó en negativo sobre un árbol sin normalizar |
| **V-25 · H-H10** | El hook **falla** si el repositorio no declara `user.name` y `user.email` locales. La instalación gana los dos comandos y una fila en su tabla de comprobación | Sin identidad local se hereda la global, y en una máquina con más de una cuenta el primer commit queda atribuido a la equivocada en silencio — le pasó al commit raíz de alma-hermes. Que una identidad sea la **correcta** no es comprobable; que el repositorio la **declare** sí, y es la diferencia entre una decisión y una herencia. Solo nivel 1: la CI no tiene configuración local de git |

### Lo que esta versión demuestra

Los cuatro hallazgos son de la misma familia y ninguno era visible desde dentro: el
estándar se comprobaba a sí mismo con reglas que solo tenían sentido sobre su propio
árbol, y creía estar comprobando a sus consumidores. El arreglo estructural no fue
corregir cuatro archivos — fue que **el estándar pasara a ser su propio primer
consumidor**, con su `proyecto-estandar.md` y su turno en el mismo workflow.

Tres de las comprobaciones nuevas —1b, `verificadores/lineas.sh` y la identidad— tienen la misma
forma: no exigen un archivo ni una declaración, comprueban un efecto. Un proyecto que
lo consiga de otro modo pasa igual `[D-C46]`.

Y una que conviene no olvidar: **`verificadores/lineas.sh` no puede fallar en el repositorio donde
vive.** Su condición la impide el `.gitattributes` del propio estándar. Se verificó en
un árbol sin normalizar, porque un verificador que no se puede hacer fallar no prueba
nada `[C-16]`.

---

## v0.1.1 — 2026-09-07

Corrección de la **primera certificación externa real**. No añade normativa nueva: cierra
la clase de fallo que ese run reveló, y escribe la regla que la generaliza.

| | Qué | Por qué |
|---|---|---|
| **V-10 · D-C47** | El workflow pasa cada verificador a `bash` —igual que hace el hook—, los cuatro scripts pasan a modo `100755` en el índice, y `METODOLOGIA.md` gana la sección «Los dos niveles invocan igual» | El run `34152938074` sobre el commit `11b6d512` falló con `./verificadores-estandar/coherencia.sh: Permission denied` (exit 126). El hook aprobó en verde el mismo árbol: pasaba cada script a `bash`, que ignora el bit, mientras el workflow lo ejecutaba directamente, que lo exige. Sobre Windows con `core.filemode = false` el bit no existe en el sistema de archivos, así que **ninguna comprobación local podía verlo**. El caso incluye a `.githooks/pre-commit`, que tampoco era ejecutable: al clonar en Linux, git lo habría omitido **en silencio** y la prevención local habría desaparecido sin aviso |
| **V-11** | `INSTALACION.md` deja de declararse inedito y gana la seccion «Y el regimen que impone: a `main` no se empuja»; `RAIZ-DE-CONFIANZA.md` gana «La consecuencia que sorprende al dia siguiente» | Configurar la raiz de confianza vuelve `git push origin main` estructuralmente imposible: la comprobacion requerida no ha corrido sobre el commit nuevo y no puede correr, porque corre al empujar. Los dos documentos que llevan a esa configuracion no lo decian, asi que todo proyecto que los siguiera en orden se estrellaria en su segundo commit — nosotros nos estrellamos con la correccion de este mismo CHANGELOG en la mano. Se escribe en los dos: en el instalador porque es quien lo sufre, y en la raiz de confianza porque es quien lo causa |
| **V-12 · D-C48** | El manifest de integridad deja de calcularse y pasa a **publicarse**: lo produce `.github/workflows/manifest.yml` al empujarse un tag, desde `verificadores-estandar/manifest.sh`, y se adjunta al release. El arbol del estandar NO lo lleva y `verificadores-estandar/coherencia.sh` **falla** si aparece. `alma:upgrade` lo descarga en vez de regenerarlo, y `verificadores/catalogo.sh` **deriva de el** que rutas son andamiaje. El conjunto verbatim se declara una sola vez, en el bloque `verbatim` del paso 1 de `INSTALACION.md` | El registro se contradecia: `INSTALACION.md` decia que `verificadores-estandar/coherencia.sh` exige el manifest del estandar, y `ALMA-UPGRADE.md` decia que un checksum calculado contra si mismo no verifica nada. Las dos no podian ser verdad. Un manifest que el proyecto calcula sobre los archivos que se descargo comprueba que coinciden con lo que se descargo, no con lo que el estandar publico: un `alma:upgrade` alterado produce un manifest consistente de archivos alterados. Es la misma linea que ya separaba OPS-07 nivel 1 de nivel 2, aplicada a la integridad. De paso cierra el hueco que `verificadores/catalogo.sh` confesaba en un comentario: su lista blanca de andamiaje estaba escrita de memoria, y al estrenarse olvido dos archivos `[D-C46]` |
| **V-13** | `METODOLOGIA.md` se reordena: la tabla `Situación / Camino` vuelve bajo su encabezado `Caminos infelices`, y las tres secciones de principio —`[D-C47]`, `[D-C46]`, `[D-C41]`— pasan detras de ese bloque. Contenido identico, verificado linea a linea | Al insertarlas en sesiones anteriores quedaron **entre** el encabezado y la tabla que ese encabezado presenta, a 38 lineas de distancia, y ademas mezclaban principios transversales dentro de un bloque sobre excepciones operativas. Se corrige ahora porque ningun proyecto ha instalado todavia `v0.1.0`: es la ultima ventana en que mover texto verbatim cuesta cero atencion humana |
| **V-14** | El paso 4 de `RAIZ-DE-CONFIANZA.md` se reformula por su INTENCION —que ninguna credencial ponga codigo en `main` por su cuenta— con dos formas: restriccion por usuario en organizacion, «Require a pull request before merging» en cuenta personal. Excepcion declarada con sus cuatro campos, y el limite de la compensacion escrito | El paso estaba redactado por su MECANISMO, y ese mecanismo no existe en cuenta personal: la API responde que solo los repos de organizacion admiten restricciones por usuario. Un paso irrealizable se salta y deja de leerse. Al reformularlo aparecio ademas que no era redundante con el paso 1: el SHA de la cabeza de un PR en verde puede empujarse directo a `main`, y la comprobacion requerida se da por cumplida porque literalmente lo esta. El paso 4 cerraba ese atajo, y exigir PR lo cierra igual |
| **V-15**| Las tres secciones de principio de `METODOLOGIA.md` pasan a colgar de un encabezado propio, **«La regla vale lo que vale su comprobación»**, con el criterio de entrada escrito | No eran tres temas sueltos: `[D-C46]` dice que una regla escrita como lista de prohibiciones no se puede comprobar completa; `[D-C41]`, que una exencion sin condicion de salida no se puede comprobar temporal; `[D-C47]`, que una comprobacion que mira otra cosa no comprueba nada y encima dice que si. Es el mismo eje tres veces, y estaba implicito. Un encabezado que agrupa sin decir que agrupa es un cajon, asi que el criterio de entrada va escrito |

### Lo que este fallo demuestra

Es la primera evidencia empírica de que OPS-07 nivel 2 no es ceremonia. El defecto era
invisible desde dentro del working copy —no por descuido, sino porque el entorno local
carecía del concepto que el externo comprueba— y se manifestó en el primer run fuera del
perímetro del agente, sobre un commit ya empujado. Ninguna cantidad de prevención local
lo habría encontrado.

Queda registrado como el argumento de por qué el nivel 1 **no certifica**, escrito por el
propio estándar contra sí mismo.

---

## v0.1.0 — publicada 2026-09-07 · `11b6d512` · tag `v0.1.0`

Primera redacción de los artefactos normativos, derivada del **Documento Maestro de
Diseño ALMA Dev v0.2.1** (2026-08-13). Es el paso 5 de ALMA-PLAN-01, pendiente desde
entonces.

**Origen:** ejercicio de consolidación del proyecto Alma, decisiones D-C19 a D-C23.

### Decisiones que se apartan de v0.2.1, con su razón

| | Qué | Por qué |
|---|---|---|
| **V-1 · D-C20** | `AGENTS.md` se vacía de identidad, stack y comandos; se mudan a `proyecto-<nombre>.md` | EST-01 los pedía dentro, pero eso hacía imposible copiarlo verbatim y dejaba fuera del manifest el archivo con Prompt Defense. Medido: los dos `AGENTS.md` existentes compartían **cero** líneas |
| **V-2 · D-C21** | Reglas separadas en patrón universal + anexo por stack | v0.2.1 ya había establecido «el estándar fija el patrón, no el stack» y lo aplicó solo a `.agents/rules/frontend.md`. Los otros cuatro dejaban fuera a todo proyecto no-Laravel |
| **V-3 · D-C23 → D-C25** | Workflow nuevo: `.agents/workflows/intervencion.md`, **marcado NO NORMATIVO y fuera de v0.1.0** | v0.2.1 se escribió para un agente por misión. El traspaso entre agentes no existía, y D-C17/D-C18 lo requieren. La evaluación adversarial mostró que el archivo no tenía cuatro defectos sueltos: tenía un prerrequisito ausente. Sin certificación externa (OPS-07 nivel 2), un protocolo de intervención es agentes vigilando agentes. Se rediseñó contra el ataque (RI-1 a RI-4) y se dejó escrito sin fuerza normativa |
| **V-4** | La raíz de confianza se declara y se protege en la plataforma | OPS-07 no decía quién vigila la configuración del CI |
| **V-9 · D-C45, D-C46** | Tercera ronda externa (3 roles, 28 hallazgos, 12 bloqueantes): **se enumera lo permitido, nunca lo prohibido**, y el piso de diez roles pasa a ser condición de salida. Más diez correcciones objetivas | El adversario dijo seis veces la misma frase —«**el hueco se movió**»— sobre seis correcciones distintas de la ronda anterior. Todas habían sustituido un vacío por una **lista cerrada**, y una lista cerrada es un vacío con nombres. Y el rol de **misión real**, que usó el estándar en un proyecto con historia, encontró lo que ninguna lectura ni test sintético encontró: **el estándar no se podía commitear a sí mismo**, y **su barrido de secretos volcaba el secreto al contexto del agente** |
| **V-8 · D-C40…D-C44** | Segunda ronda externa (5 roles, 48 hallazgos, 14 bloqueantes): índice inverso del catálogo, condición de salida para los estados que eximen, `rutas_secretas` cableado, hook desacoplado, y el intérprete de propósito general derivando las cinco clases. Más ocho correcciones objetivas, cinco de ellas defectos de código en los verificadores | El quinto rol —**ejecutar y romper los verificadores**— produjo una clase de hallazgo que ninguna lectura encuentra: **los tres scripts decían «ok» cuando no podían comprobar**. Es el fail-open que el estándar existe para prohibir, dentro del código que lo hace cumplir |
| **V-7 · D-C34…D-C39** | Bloque de seguridad: criterio de reparto entre `AGENTS.md` y `.agents/rules/seguridad.md`, perímetro de salida, secretos unificados con obligación de rotación, mapa de verificabilidad con columna «¿falla cerrado hoy?», identidad del ejecutor, y el barrido de secretos extraído a `verificadores/secretos.sh`. `.agents/rules/seguridad.md` pasa de 46 a 173 líneas | v0.2.1 tenía la seguridad del producto y la del agente escritas en archivos distintos, sin criterio de reparto y sin mencionarse — dos mitades de la misma regla, con dos redacciones. Y el estándar tenía perímetro de **entrada** (Prompt Defense) y ninguno de **salida**, pese a que `M1 §21` de alma-spec ya define un régimen normativo GOV completo que capa 1 nunca referenciaba |
| **V-6 · D-C28…D-C33** | Capa de interfaz: catálogo de componentes obligatorio, maqueta viva, regla de cierre, cuatro reglas sin excepción y un verificador propio. `.agents/rules/diseno.md` pasa de 24 a 175 líneas; se añaden `plantillas/catalogo-EJEMPLO.md` y `verificadores/catalogo.sh` | v0.2.1 exigía «una instantánea versionada de la guía de interfaz» y «nunca improvisar componentes que la guía ya define», **sin obligar a que la guía existiera** — si la guía no define nada, nada se improvisa. Origen del hallazgo: daño medido en un proyecto real (varias versiones de la misma tabla, filtros por pantalla, colores literales en código), no razonamiento abstracto |
| **V-5 · D-C26** | Artefacto nuevo: `INSTALACION.md`, más el paso 0 del orden de lectura | v0.2.1 describe qué es el estándar y qué obliga, y nunca describió cómo se instala. Seis hallazgos de dos evaluadores independientes chocaron con el hueco; el más grave, medido: sin `git config core.hooksPath .githooks` el hook de OPS-07 n1 está presente y no se ejecuta — el archivo existe y no atrapa nada |

### Tercera ronda externa `[D-C45, D-C46]`

**Diez correcciones objetivas.** Cinco de la primera tanda: `H-VER-2`/`H-MIS-8` el
cuerpo del propio `verificadores/secretos.sh` disparaba su propio patrón de firmas y **el
primer commit de la instalación fallaba** — el estándar no se podía commitear a sí mismo
sin `--no-verify` · `H-MIS-4` el barrido volcaba la línea completa del secreto a la
terminal y por tanto al contexto del agente, que es **la superficie 4 de D-C36**: el
verificador de los innegociables incumplía los innegociables · `H-VER-1` `RAIZ_ESTANDAR`
relativa dejaba de apuntar al anexo tras el `cd` y el bloque se saltaba en silencio ·
`H-MIS-1` `git config` respondía `fatal: not in a git directory` y había que inventar
`git init` · `H-ADV-8` la frase «el catálogo sigue bloqueando en el nivel 2», siendo que
ese nivel no existe — **tercera frase mía en la sesión que afirmaba una garantía
inexistente**, corregida con nota, no borrada.

Y cinco de la segunda: `H-MIS-5` el barrido fallaba por un `.env` local **ignorado por
git**, obligando a borrarlo para instalar; ahora mira lo **trackeado** · `H-MIS-9` el
modo `--diff` no decía en qué archivo estaba el hit, con ~100 archivos en el primer
commit · `H-MIS-2` el paso 1 sobrescribía el `AGENTS.md` del proyecto sin respaldo ·
`H-MIS-3` la tabla de instalación exigía verde al catálogo sin que ningún paso lo creara
· `H-MIS-7` `.agents/workflows/instruccion.md` fijaba estructura y ninguna ruta.

| | Decisión |
|---|---|
| **D-C45** | **El piso de diez roles canónicos es condición de salida de `en convergencia`, no puerta de entrada.** En el primer recorrido real, un proyecto con dos componentes falló ocho roles: *«habría que inventar ocho componentes que el producto no usa. Estuve a punto de abandonar ahí»*. Y contradecía a D-C33, que promete catalogar lo que hay. Consecuencia asumida y escrita: **casi todo proyecto real nace `en convergencia`** — el estado honesto de quien adopta a mitad de camino |
| **D-C46** | **Se enumera lo permitido, nunca lo prohibido.** `genesis` deja de depender de trece extensiones y pasa a **lista blanca de andamiaje**: lo que el estándar aportó es andamiaje, todo lo demás es producto. Y donde no se puede enumerar lo permitido —las herramientas, porque cualquier intérprete produce cualquier efecto— **no se enumera: se autoriza**. D-C43 dejaba de derivar por nombres (`bash`, `sh`, `python`, `node`) y pasa a alcance firmado por un humano al abrir la misión. `interfaz: no` deja de presentarse como comprobable: el anexo detecta el caso común y nada más, y así se dice |

**Sobre saturación.** Esta ronda produjo **dos clases nuevas** —la lista cerrada como
defecto sistemático de nuestro propio método de corrección, y «el estándar incumpliéndose
a sí mismo al usarse»—. El eje no está saturado y el rol de misión real se queda.

### Segunda ronda externa `[D-C40 … D-C44]`

**Ocho correcciones objetivas** (errores, no preferencias), cinco de ellas de código:
`H-VER-1` archivo temporal de nombre fijo que colgaba el script · `H-VER-2` el patrón
solo veía nombres en minúscula, así que `API_KEY=…` pasaba en verde · `H-VER-3` `--diff`
fuera de un repo git imprimía «sin fallas» · `H-VER-4`/`H-VER-5` sin anclaje a la raíz,
un proyecto roto se certificaba como génesis desde un subdirectorio · `H-CIS-8`
exclusiones asimétricas entre los dos llamadores · `H-LEC-1` la tabla de instalación
exigía `verificadores-estandar/coherencia.sh` en verde, imposible en un proyecto copiado ·
`H-LEC-2` el recuento de «cinco secciones» omitía `interfaz:`.

**Y una corrección de una decisión propia:** D-C39 decía «con CI, un hook inactivo cuesta
velocidad, no seguridad». Es falso como estaba escrito — la corrección está en esa fila,
con su razón, sin borrar la frase original.

| | Decisión |
|---|---|
| **D-C40** | La regla de cierre se comprueba por **índice inverso**: todo archivo bajo una raíz de componentes tiene ficha. La forma anterior se cumplía con una línea en blanco, o escribiendo en una raíz no declarada, o dejándolo al CI —que llama sin `--diff` y nunca corría esa comprobación—. `componentes:` pasa a ser **lista**, y **el anexo del stack declara las raíces conocidas**: si una existe y no está declarada, falla |
| **D-C41** | **Todo estado que exime declara su condición de salida, y es comprobable.** Enunciado una vez en `METODOLOGIA.md` en vez de parcheado por estado. `genesis` falla si hay código de producto; `interfaz: no` falla si existe una raíz conocida — comprobado **antes** de la salida temprana. Uno de los cuatro estados ya cumplía sin que lo dijéramos: `en convergencia`. La regla generaliza el que salió bien |
| **D-C42** | `rutas_secretas` deja de ser capacidad afirmada. El estándar comprueba tres cosas concretas —ninguna ruta declarada trackeada, ninguna ruta secreta conocida del anexo fuera de la lista ni sin ignorar, y el barrido de patrones— y **dice que el resto es del Runtime**. La frase «el agente no las tiene disponibles» se reescribe: era una capacidad que el campo no construía, y dos evaluadores independientes lo vieron |
| **D-C43** | **Un intérprete de propósito general deriva TODAS las clases de efecto.** `bash` no es una herramienta con mapeo acotable: es un entorno. Derivar «ninguna» era la mentira. Rechazada la propuesta del adversario de declarar clases en la misión: reintroduce el campo autodeclarado que `R-054` corrigió |
| **D-C44** | El hook **desacopla la palanca por reversibilidad del daño**: el barrido de secretos bloquea, el catálogo avisa. Un catálogo lento o con deuda enseñaba `--no-verify`, y `--no-verify` apagaba también el único chequeo del archivo sin excepciones. **Corrección (ronda v0.3.0, H-ADV-8):** la primera redacción decía «el catálogo sigue bloqueando en el nivel 2». El nivel 2 **no existe todavía** —`.agents/rules/seguridad.md` lo dice en su propia tabla—, así que en el primer proyecto el catálogo avisa indefinidamente y nadie lo detiene: el bloqueo no se movió al nivel 2, se movió a un piso sin construir. Mientras el nivel 2 no exista, el índice inverso es **detección diferida, no cierre**, y así queda escrito |

**Sobre saturación.** De las siete causas raíz de esta ronda, **una sola es de clase
nueva** —los defectos de ejecución—; las demás son instancias de familias que la primera
ronda ya nombró. Criterio adoptado: *una ronda se repite mientras produzca **clases** de
causa raíz nuevas; cuando solo produce instancias, el eje está saturado y el siguiente
evaluador debe ser de otro tipo.*

### Bloque de seguridad `[D-C34 … D-C39]`

| | Decisión |
|---|---|
| **D-C34** | Reparto **por supervivencia**, no por tema: `AGENTS.md` lleva lo que debe aplicar aunque no se cargue ninguna regla —un agente que rutea mal igual lo lee, es verbatim y primero—; `.agents/rules/seguridad.md` lleva el tratamiento completo en dos mitades declaradas. Rechazado un tercer archivo: repartir en tres lo que ya estaba mal repartido en dos |
| **D-C35** | Perímetro de salida: **toda misión declara qué efectos externos puede producir; sin declaración, ninguno.** Lo que se declara son las **herramientas**; el efecto **se deriva** y nunca se afirma —hereda R-054, que corrige A-02/F-1—. El catálogo cerrado **no se copia**: se delega en `M1 §21` para los proyectos que son Almas. Límite escrito: un hook y un CI ven el diff, no el acto; el perímetro real lo fija lo que se le entrega al agente, y eso es del Runtime |
| **D-C36** | Secretos: **una regla, seis superficies** —log, notificación, mensaje de error, contexto del agente, diff, efecto externo—. Y la colisión que el cruce destapó: `AGENTS.md` prohíbe borrar una línea de un log append-only y este archivo prohíbe un secreto en un log; cuando la segunda se incumple, la primera impide el remedio. Se resuelve con **redacción al anexar** (no en el cierre, que llega tarde) y **rotación obligatoria** cuando ocurre igual. El estándar no decía una palabra sobre rotación |
| **D-C37** | Identidad del ejecutor registrada por misión, más la autoridad bajo la que se ejecutó. Sin ella, «este modelo fue corregido tres veces» es un recuerdo, no un hecho, y OPS-03 y D-C18 se quedan sin sujeto. **No es autenticación** y no se presenta como tal: lo que la hace confiable es el humano que ancló el push. Para Almas se deriva de `C-20`, que es CORE. **Rechazado especificar niveles de acceso**: el dueño dijo que su problema era control de interfaz, no privacidad, y apoyarse en `alma/auth` —capa 5, pre-release— repetiría la inversión de dependencia |
| **D-C38** | El mapa de verificabilidad gana la columna **«¿falla cerrado hoy?»**. Contadas las nueve reglas contra sus cinco filas anteriores, faltaban tres —cubiertas solo por el anexo Laravel— y de las cinco existentes, tres no fallaban cerrado. **Cuenta actual: 9 de 12 filas no fallan cerrado, y ocho apuntan al mismo prerrequisito.** Rechazado degradar a «excepción declarable» las reglas sin verificador: *degradar una norma porque no sabemos comprobarla es dejar que la herramienta decida la norma* |
| **D-C39** | El fail-open de D-C26 **reclasificado**, sin revertir esa decisión: no es un defecto de la instalación, es la consecuencia de que el nivel 2 no exista. `core.hooksPath` no se puede verificar desde el CI —es configuración local del clon— y un archivo marcador sería autodeclaración, rechazada por cuarta vez. El barrido de secretos se extrae a `verificadores/secretos.sh` y lo corren **el hook y el job `certificacion`**. **Corrección (ronda v0.2.0, H-CIS-1):** la primera redacción decía «con CI, un hook inactivo cuesta velocidad, no seguridad». Es falso tal como estaba escrito — el job corre en `push` a `main`, así que cuando barre, el secreto ya está en la rama. La frase solo vale con las **tres** piezas de `RAIZ-DE-CONFIANZA.md` puestas: remoto, `certificacion` como comprobación requerida, y push directo a `main` prohibido. Sin ellas, **el fail-open de D-C26 sigue siendo de seguridad** |

### Bloque de interfaz `[D-C28 … D-C33]`

| | Decisión |
|---|---|
| **D-C28** | El catálogo es **artefacto obligatorio de cada proyecto**; el estándar fija la lista canónica mínima de roles, el contrato de ficha y las reglas; el anexo recomienda la base por stack; el proyecto declara el **origen** de su catálogo. **El estándar no nombra ninguna base concreta** — un paquete compartido es capa 5 y la dependencia debe apuntar hacia abajo, o el primer proyecto Android queda fuera. `alma/ui` nace después, como refactor con dos catálogos delante |
| **D-C29** | Ficha mínima: `rol`, `estado`, `no-usar-cuando`, `excepciones`, más `archivo` como campo mecánico. Lo derivable no se escribe — la maqueta renderiza variantes y estados desde el componente real. El campo `estado` (`vigente` · `en revisión` · `superado por <id>`) existe porque el daño no es solo que nazcan componentes fuera del catálogo: es que convivan tres versiones del mismo |
| **D-C30** | Cuatro reglas **sin excepción** —tokens, un solo `vigente` por rol, la regla de cierre, confirmación destructiva con nombre— y tres con excepción declarable. Criterio explícito: va sin excepción lo que tiene verificador y no cuesta más cumplir que violar. **«Innegociables» queda reservado a `.agents/rules/seguridad.md`** |
| **D-C31** | Maqueta: una fuente, dos representaciones. Ruta viva normativa hoy; publicación estática desde CI **escrita y marcada no exigible** hasta que exista el nivel 2 — la lección de D-C25 aplicada antes de repetir el error |
| **D-C32** | Un verificador, dos llamadores: `verificadores/catalogo.sh` lo invoca el hook local hoy y el job `certificacion` mañana. Seis comprobaciones deterministas y cuatro huecos con nombre; `.agents/rules/diseno.md` deja de declararse «el archivo menos verificable del estándar» |
| **D-C33** | Proyectos con deuda: **congelar y converger.** El catálogo se escribe con lo que hay, la regla de cierre aplica al 100 % para lo nuevo, y la deuda se paga cuando cada pantalla se toca por otra razón. Mientras haya entradas `superado por` con usos vivos el proyecto está **en convergencia** — estado declarado, no suspenso, y medido por el verificador |

**La regla que ordena el bloque, aportada por el dueño:** componente nuevo que no está
en el catálogo entra al catálogo; componente que se actualiza actualiza el catálogo; en
el mismo commit. Su disparo es objetivo —archivos bajo el directorio de componentes
declarado—, y el hueco que deja está escrito: una tabla a mano dentro de una pantalla no
pasa por ese directorio y solo la ve una revisión humana.

### Poda de la ronda externa `[D-C27 · R-7]`

El rol minimalista aportó diez hallazgos, ninguno bloqueante, con una sola tesis
repetida: el estándar guarda ensayo de diseño dentro de archivos que los agentes
cargan. La tesis se acepta y **se aplica con el criterio de carga que el propio
estándar ya declara** en `.agents/rules/README.md` — se poda lo que un agente carga en
cada misión; no se poda lo que lee un humano una vez.

**Aplicado:**

| | Qué |
|---|---|
| H-MIN-6 | La «Nota de diseño, para quien escriba reglas aquí» sale de `AGENTS.md` — el único archivo que se carga en toda misión — y queda registrada abajo |
| H-MIN-1 | El orden de siete pasos se enuncia **una sola vez**, en `.agents/workflows/migracion-estandar.md`. `ALMA-UPGRADE.md` deja de repetirlo y conserva lo suyo: firma, precisiones de los pasos 1, 4 y 5, condiciones de fallo, `--dry-run`, manifest |
| — | `.agents/rules/README.md` tenía **dos** tablas solapadas; queda la operativa («qué escribe la misión → qué regla lee»). El hallazgo no lo nombró |

**Rechazado, con razón:**

| | Por qué no |
|---|---|
| H-MIN-2 · borrar `.agents/rules/anexos/android.md` | El archivo vacío con criterios de llenado es el sitio donde se escribirá la primera regla del stack; una línea en el README no lo es |
| H-MIN-3 · borrar `.agents/rules/README.md` | Se apoya en un hecho falso: «la tabla ya está en AGENTS.md». **No está** — `AGENTS.md` no contiene ninguna tabla de dominios. Borrarlo dejaría al agente sin el criterio de qué regla cargar |
| H-MIN-4 · borrar `.agents/workflows/README.md` | La tabla de `METODOLOGIA.md` va de situación a camino; esta va de workflow a cuándo. Además es donde se declara que `.agents/workflows/intervencion.md` no es normativo |
| H-MIN-5 · borrar «3 · Implementación» | Es la bisagra del ciclo. Sin ella, `METODOLOGIA.md` salta de misión a cierre y el ciclo deja de leerse como ciclo |
| H-MIN-7 · borrar «Pausa y bifurca» de `.agents/rules/paquetes.md` | La regla general y su forma dentro de `packages/` no son la misma frase; se carga solo en misiones de paquete |
| H-MIN-8 · mover el runner autoalojado al CHANGELOG | La razón está pegada a la configuración **a propósito**: es la salida obvia al problema de cuota y la peor. Quien configure la plataforma tiene que tropezar con ella; en el CHANGELOG no la lee |
| H-MIN-9 · mover «qué significa certificado» | `RAIZ-DE-CONFIANZA.md` lo lee un humano una vez, no un agente por misión: no hay coste de contexto que ahorrar, y la distinción es lo que impide llamar certificado a un run local |
| H-MIN-10 · reducir `.agents/workflows/intervencion.md` a ~30 líneas | Superado por D-C25: el archivo pasó a **no normativo** y salió de v0.1.0. Ya no se carga en ninguna misión, y lo que queda es registro de diseño, donde el rationale es el contenido |

### Nota de diseño, para quien escriba reglas del estándar

Movida desde `AGENTS.md` (H-MIN-6). Al redactar una regla, pregúntate **«¿cómo la evade
un optimizador literal?»**, no «¿la cumpliría alguien razonable?». Y recuerda que el
abandono por fricción es un modo de falla tan real como una vulnerabilidad: si cumplir
cuesta más que evadir, la regla está mal diseñada, no el que la evade.

### Pendiente

Se poda cuando algo se cierra. Los dos primeros ítems se cumplieron el 2026-09-07; el
paso 4 de `RAIZ-DE-CONFIANZA.md` y el anclaje de `v0.1.1` salieron de aquí con esa
versión.

- **`.agents/rules/anexos/android.md` sigue vacío a propósito**, hasta la primera
  misión real que lo necesite. Un anexo escrito sin proyecto que lo use es adivinación.
- **El barrido de secretos del nivel 1 sigue mirando el diff**, no el árbol. Queda
  declarado en el veredicto del hook en cada commit, y el cierre de misión cubre el
  árbol `[V-22]`. Cerrarlo del todo exigiría correrlo en cada commit, y eso choca con
  `[D-C44]`.
- **Qué significa «cerrado» para un repositorio cuyo producto son prompts.** alma-hermes
  declara hoy como `tests:` exactamente el piso, así que su verde no diría nada más que
  el piso. Hasta resolverlo, lo honesto es que declare la excepción fechada que
  `[V-18]` prevé.

### Primer consumidor real (alma-hermes) — deudas para v0.1.2

Cinco hallazgos que solo aparecieron al instalar el estándar en un proyecto de verdad
—no en una lectura ni en un test sintético—. Cuatro son del estándar; H-H8 es del
instalador de Hermes y se anota aquí por venir de la misma tanda. Se registran, no se
corrigen: la corrección es una versión, sacarlos de un log append-only no.

- **H-H5 · el modo `estandar` de `.alma/modo-mision` exime sin condición de salida.** La
  salida temprana de la sección 0 de `verificadores/catalogo.sh` devuelve «sin fallas»
  sin comprobar nada en cuanto el modo es `estandar` —o el árbol tiene `AGENTS.md`,
  `INSTALACION.md` y `plantillas/`—, y esa exención no declara condición de salida, a
  diferencia de `genesis`, que falla en cuanto hay código de producto. D-C41 se enunció
  como regla general —«todo estado que exime declara su condición de salida, y es
  comprobable»— y el modo `estandar` la incumple: nada saca a un árbol de ese estado.
- **H-H7 · el estándar exige `.gitattributes` y no lo distribuye.** `METODOLOGIA.md` lo
  pide con `* text=auto eol=lf` —«un `\r` en la shebang es `exit 126` con otro nombre»—,
  pero el bloque verbatim del paso 1 de `INSTALACION.md` no lo lista: copia `AGENTS.md`,
  `CLAUDE.md`, `METODOLOGIA.md`, `.agents/`, `.githooks/`, `.github/workflows/` y
  `verificadores/`, y nada más. Un proyecto que siga la instalación al pie de la letra
  queda sin `.gitattributes`; en Windows los archivos verbatim entran con CRLF y reaparece
  la clase de fallo que V-10/D-C47 ya cerró.
- **H-H8 · `distribution_owned` omitido copia el árbol entero** *(instalador de Hermes, no
  el estándar)*. Si se omite `distribution_owned`, el instalador de perfiles de Hermes no
  restringe a su lista por defecto: copia todas las entradas de primer nivel menos las de
  usuario, con un comentario explícito —«Do NOT narrow to DEFAULT_DIST_OWNED»— que
  contradice su propia documentación. Consecuencia para un perfil ALMA: hay que declarar
  `distribution_owned` explícito, o el estándar entero viajaría dentro del perfil. La
  corrección es de Hermes; se anota aquí para no perderla.
- **H-H10 · el estándar no instala la identidad del ejecutor.** El paso 3 de
  `INSTALACION.md` fija `git config core.hooksPath .githooks`, pero no `user.name` ni
  `user.email`. Un proyecto nuevo en una máquina con identidad global ajena registra
  commits con el autor equivocado en silencio —le pasó a alma-hermes, cuyo commit raíz
  cayó a otra cuenta y hubo que rehacerlo—. D-C37 exige registrar la identidad del
  ejecutor; para que el autor del commit lo refleje, el proyecto necesita identidad local,
  y la instalación no la pone.
- **H-H11 · el nivel 2 distribuido certifica el árbol del estándar, no el del consumidor.**
  El bloque verbatim del paso 1 copia `.github/workflows/`, y el job `certificacion` corre
  en su paso 3 `verificadores-estandar/coherencia.sh` y `verificadores-estandar/manifest.sh`, que comprueban
  la estructura del árbol del estándar —sus referencias internas, `INSTALACION.md`,
  `plantillas/`, `ALMA-UPGRADE.md`, `CHANGELOG.md`—. El propio `INSTALACION.md` ya lo dice
  en el paso 1: coherencia «en un proyecto copiado va a fallar, y ese fallo no significa
  nada». La contradicción es que aun así se distribuye el workflow que la corre como
  comprobación requerida. Evidencia: el primer push de alma-hermes dejó `certificacion` en
  rojo con 109 fallas, y solo la sección 2 —orden de lectura de `AGENTS.md`— en verde. Un
  consumidor queda con tres salidas y dos son malas —rojo permanente, o modificar su raíz
  de confianza, que es justo lo que OPS-07 prohíbe que el commit toque—; la buena exige
  cambio en el estándar: separar «certificar el estándar» de «certificar un consumidor»,
  corriendo en el consumidor solo lo que `INSTALACION.md` ya marca como su DoD
  —`verificadores/catalogo.sh`, `verificadores/secretos.sh` y el puente `CLAUDE.md`—.

**Sobre la numeración —los huecos.** Los identificadores `H-H` son el registro del
trabajo sobre el primer consumidor, no una serie propia de este CHANGELOG; por eso
llegan con saltos. Aquí solo entran los que son deuda del estándar —H-H5, H-H7, H-H10,
H-H11— más H-H8 por venir de la misma tanda. Los que faltan viven fuera de este
registro: H-H1 a H-H4 son defectos de `adapters/hermes.py`, del Runtime de Hermes y no
del estándar, y H-H6 —ligar `HERMES_HOME` no aísla los secretos— se anota en
`proyecto-hermes.md` de alma-hermes. Los números ausentes no corresponden a deudas del
estándar.
