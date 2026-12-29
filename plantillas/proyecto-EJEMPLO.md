# proyecto-<nombre>.md

> Único archivo editable de la capa de proyecto (OPS-05). Extiende el estándar,
> **nunca lo contradice**. Fuera de su alcance: `../.agents/rules/seguridad.md` y reducir la DoD.

## Ancla de versión

Estándar: `alma-standard v0.0.0` · tag remoto: `<tag>`

El piso lee esta línea: descarga el manifest publicado de ese tag y compara con él los
archivos verbatim. Mientras diga `<tag>` no hay contra qué comparar, y eso **falla**:
no declarar la versión no exime. Las dos versiones de la línea tienen que coincidir.

## Identidad

Qué es este proyecto, en dos líneas. Para quién y con qué propósito.

## Stack

Lenguaje y versión mínima · framework · base de datos · frontend, si lo hay.
Dependencias que un agente necesita conocer antes de escribir la primera línea.

## Comandos ejecutables

```
setup:  <comando>
correr: <comando>
tests:  <comando>
lint:   <comando>
```

Deben funcionar copiados y pegados. Un comando que no corre es peor que ninguno.

## Runtime de CI (opcional)

El job `certificacion` instala PHP y Composer si declaras `php: N.N` **o** si
existe `composer.json` con `require.php`. `anexo:` (más abajo) es el anexo de
*stack* — raíces y rutas secretas — y **no** enciende este runtime.

```
php: 8.3
php-extensiones:
```

- **`php:`** — formato `N.N`. Presente y válido: el job instala esa versión y
  corre `composer install` (con dev). Ausente: el anexo no corre. Inválido: el
  job falla. `verificadores/catalogo.sh` no mira este campo.
- **`php-extensiones:`** — opcional, CSV para `setup-php`. Vacío = las del build.
- Si tu DoD no necesita PHP, **no copies estas líneas**.

El anexo no crea `.env` ni `APP_KEY`: eso lo resuelve tu `tests:`.

## Catálogo de interfaz

Campos que lee `verificadores/catalogo.sh`. **La ausencia de `interfaz:` falla:** no se
interpreta el silencio.

`maqueta:` se exige presente y **no se comprueba que responda** — ninguna máquina puede
hacerlo sin levantar la aplicación. Es declarativo, y su condición de salida está escrita
en `verificadores/catalogo.sh`. Los demás se comprueban de verdad.

```
andamiaje: AGENTS.md, CLAUDE.md, METODOLOGIA.md, .agents/, .githooks/, .github/, verificadores/, proyecto-*.md, .alma/, docs/
anexo: laravel
interfaz: si
componentes: resources/views/components, app/Livewire
catalogo: docs/catalogo.md
tokens: resources/css/tokens.css
tokens-base: <ruta de la hoja base si hay capa de marca; si no, borrar esta línea>
maqueta: <ruta de la maqueta en desarrollo>
origen: desde cero
mapa: pendiente
mapa-origen: <alma-serena@sha · sha256 hash — solo si mapa: es una ruta; si pendiente, borrar esta línea>
```

`mapa:` es obligatorio con `interfaz: si`. Valores: `pendiente` (aviso; **FALLA** si el
catálogo se declara `conforme`) o la ruta de la copia fija (docs/mapa.md). Con ruta,
`mapa-origen:` declara procedencia y hash:
`alma-serena@<sha-del-commit-de-la-ESP> · sha256 <hash>`. El verificador exige que el
sha256 del archivo coincida; no comprueba que ese hash sea el del mapa aceptado en la ESP.

`tokens-base:` es **opcional**. Si el proyecto no tiene capa de marca, **borra la línea**
entera (no dejes el marcador). Si está, apunta a la hoja base (p. ej. la del paquete
adoptado); `tokens:` es la capa de marca que solo redefine nombres `--alma-*` ya
presentes en la base. El verificador exige esa inclusión y lee la unión en el resto de
comprobaciones.

`andamiaje:` es la **lista blanca**: lo que el estándar aportó y no es producto. Todo lo
demás es producto — así `genesis` no depende de una lista de extensiones que siempre deja
algo fuera.

`anexo:` dice qué anexo de stack aplica — de ahí salen las raíces conocidas y las rutas
secretas conocidas. `ninguno` es válido si tu stack aún no tiene anexo, y entonces el
verificador **lo dice**: no puede comprobar lo que no tiene con qué comparar.

`componentes:` es una **lista** de raíces. Declarar una y dejar otra fuera era la fuga:
el componente se escribía en la raíz no declarada y ninguna comprobación se disparaba.

`interfaz: no` es una respuesta válida y cierra la comprobación. Declararlo en falso es
una mentira humana, y queda registrada como tal.

## Perímetro

```
rutas_secretas: .env, .env.local, storage/claves/
herramientas: <las que la misión puede usar; lo no declarado no está disponible>
```

**Lo que el estándar comprueba de `rutas_secretas`:** que esas rutas no entren al
repositorio y estén ignoradas, y que ninguna ruta secreta **conocida del anexo** quede
fuera de la lista. Que el agente no pueda leerlas es del Runtime y del entorno — lo que
se le entrega—, **no de este archivo**.

**Sobre `herramientas`:** el efecto externo **se deriva** de ellas y no se afirma. Y un
intérprete de propósito general —`bash`, `sh`, `python`, `node`— **deriva las cinco
clases**, no ninguna: si te entregaron una shell, te entregaron todo efecto posible.

## Excepciones declaradas

Una por bloque. Sin este formato no es excepción: es incumplimiento.

- **Qué** se excepciona · **por qué** · **qué lo compensa** · **cuándo se revisa**
- excepcion-revision: AAAA-MM-DD

`excepcion-revision:` es la fecha que el piso compara con el día de hoy: avisa desde 30
días antes y **falla desde el día siguiente**. Va una por excepción, dentro de su
bloque. «Cuándo se revisa» puede seguir diciendo de qué depende; la fecha es lo que se
lee. Si el proyecto no tiene excepciones, esta sección dice solo `ninguna` —vacía o
ausente, falla: no se interpreta el silencio—.

## Notas de dominio

Vocabulario propio, invariantes de negocio, cosas que un agente no puede deducir
leyendo el código.
