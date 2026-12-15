---
name: skill-creator-lua
description: Crea, corrige y verifica scripts Lua (Luau) para Roblox pensados para el ejecutor Delta (Android, iOS y PC), con interfaz (UI) bonita, táctil y personalizable. Úsala cuando el usuario pida un script, hub, menú, GUI, autofarm o utilidad para Roblox/Delta, o cuando pegue un script o un error de Delta para arreglarlo.
---

# Skill-creator-lua

Escribe scripts Luau para Delta con una interfaz agradable y que hayan pasado como mínimo **dos rondas de verificación** antes de entregarse.

## Mapa de archivos (lee cada uno solo cuando el paso lo pida)

| Archivo | Cuándo leerlo |
|---|---|
| `templates/hub-ui-template.lua` | Siempre que el script lleve interfaz. Es el punto de partida. |
| `templates/minimal-script.lua` | Script sin interfaz (un bucle, un aviso, una acción repetida). |
| `references/delta-api.md` | Antes de usar cualquier función propia del ejecutor. |
| `references/luau-rules.md` | Al escribir código. |
| `references/patterns.md` | Teleports, bucles de farmeo, remotes, reaparición, guardado. |
| `references/ui-guidelines.md` | Al personalizar la interfaz (temas, tamaños, animaciones). |
| `references/verification.md` | En el paso 5. Siempre. |
| `references/safety.md` | Si el pedido toca cuentas, datos, webhooks o código remoto. |
| `tools/check_lua.py` | Pasada A de verificación. |

## Reglas de oro

1. **Honestidad primero.** No puedes ejecutar Roblox ni Delta desde aquí. Nunca escribas "probado en Delta", "100% funcional" ni "sin errores". Escribe qué verificaste (rondas A, B y C) y pide al usuario el error exacto si algo falla.
2. **Un solo archivo.** El script final es un único `.lua` autocontenido que se pega completo en Delta. Sin `require` de archivos locales.
3. **Nunca asumas que una función del ejecutor existe.** Detéctala con `attempt()` + `type(x) == "function"` (ver plantilla) y ten plan B o avisa en la UI.
4. **Nunca inventes nombres del juego** (remotes, NPCs, islas, misiones, rutas). Búscalos en la web (paso 2). Si no los encuentras, di que son "por confirmar" y búscalos en tiempo de ejecución con `FindFirstChild` en vez de adivinar.
5. **Móvil primero.** Cada función debe poder usarse con el dedo: botones de al menos 40 px de alto y ninguna función que dependa solo del teclado.
6. **Nada que se cuelgue.** Todo bucle lleva bandera `State.Running` y `task.wait()`. Todo `Connect` se guarda en el `Maid`.
7. **El script debe poder cerrarse limpio** (`Hub.Destroy()` o `Stop()`), y volver a ejecutarlo no debe duplicar nada.
8. **Idioma del usuario** para textos de la UI, comentarios y respuesta (español por defecto).

## Flujo obligatorio

### Paso 1 · Entender el pedido
Extrae: **juego** (nombre o PlaceId), **funciones** que quiere, **plataforma** (móvil o PC) y **estilo de UI**. Si falta algo esencial (por ejemplo, el juego), haz **una sola** pregunta corta. Si no es esencial, asume, y escribe tus supuestos al entregar.

### Paso 2 · Investigar en la web (obligatorio si hay búsqueda disponible)
Usa búsqueda y lectura de páginas. Mínimo **2 fuentes** por dato incierto y **1 fuente oficial** por cada clase de la API de Roblox que uses por primera vez.

- **API de Roblox / Luau**: `create.roblox.com/docs` (referencia de clases y servicios) y `luau.org`. Busca: `Roblox <Clase> <Propiedad>`.
- **Datos del juego** (nombres de remotes, NPCs, jefes, islas, ítems): wiki del juego + repositorios públicos de scripts + DevForum. Busca: `<juego> wiki <tema>`, `<juego> script remotes`.
- **Funciones del ejecutor**: lee `references/delta-api.md` y contrasta con documentación del estándar UNC/sUNC. Los sitios promocionales de ejecutores son poco fiables: úsalos solo como pista, nunca como prueba.
- Anota las URLs usadas en un comentario `-- Fuentes:` al inicio del script.
- Si el juego cambió de versión, una fuente vieja puede estar mal: prefiere la más reciente y dilo.
- Si **no** hay búsqueda disponible: dilo claramente y marca todo dato del juego como "por confirmar".

### Paso 3 · Diseñar (mentalmente, en 5 líneas)
Lista: qué pestañas tendrá la UI (una por función: Farm, Combate, Jugador, Teleport, Ajustes), qué estado necesita cada una (`Features.X`), qué bucles hacen falta y qué funciones del ejecutor usa (para detectarlas).

### Paso 4 · Escribir
1. Copia `templates/hub-ui-template.lua` (o `minimal-script.lua`) y **conserva** sus secciones 0, 2 y 3 (anti doble ejecución, `Maid`, `Compat`, UI).
2. Cambia `CONFIG` (nombre, letra del cuadrado, tema).
3. Escribe tu lógica en la sección 4 y tus pestañas en la sección 5, usando solo los controles de la plantilla (`addToggle`, `addSlider`, `addButton`, `addSelector`, `addLabel`, `addSection`, `notify`).
4. Reglas de código:
   - `task.wait` / `task.spawn` / `task.delay`. **Nunca** `wait`, `spawn`, `delay`.
   - `pcall` alrededor de: `loadstring`, `HttpGet`/`request`, funciones del ejecutor, `FireServer`, `InvokeServer`, `writefile`, `readfile`.
   - `WaitForChild(nombre, tiempoMax)` siempre con tiempo máximo y comprobando `nil`.
   - Nunca guardes `Character`, `Humanoid` ni `HumanoidRootPart` en variables fijas: usa funciones `getHumanoid()` / `getRoot()` que consulten en el momento (el personaje renace).
   - Bucle de farmeo: comprobar `State.Running` **y** que el toggle siga activo en cada vuelta; salir con `return`/`break` si falta el personaje o el objetivo.
   - Menos de ~120 `local` en el mismo nivel (el límite de Lua es 200). Agrupa en tablas (`Features`, `State`).
   - Sin `print` en bucles. Para avisar al usuario usa `notify()`.
   - Detalles y ejemplos en `references/luau-rules.md` y `references/patterns.md`.

### Paso 5 · Verificar (mínimo 2 rondas completas)
Sigue `references/verification.md`. Resumen:

- **Pasada A, automática:** `python3 tools/check_lua.py script.lua`. Cero `ERROR`; revisa cada `AVISO`.
- **Pasada B, contra documentación:** lista **cada** API de Roblox y del ejecutor que usa el script y confírmala en su documentación (nombre exacto, mayúsculas, parámetros, si funciona en cliente). Búscala en la web si no la tienes verificada.
- **Pasada C, ejecución mental:** recorre el checklist: arranque, abrir/minimizar la UI, activar y desactivar cada control, reaparecer, doble ejecución, cerrar el hub, ejecutar sin una función del ejecutor.
- **Revisión independiente (obligatoria si el script pasa de ~300 líneas o lleva interfaz):** si tienes forma de lanzar un subagente o revisor, pásale **solo el archivo** y la lista de categorías de la pasada C, **sin tus conclusiones**, y pídele hallazgos con línea y escenario. En esta skill, esa revisión encontró 6 fallos reales (ajustes guardados, orden de arranque, táctil) que las tres pasadas propias no habían visto. Si no puedes lanzar un revisor, dilo en el resumen.
- **Bucle de corrección:** si cualquier pasada encuentra algo → corrige → **vuelve a empezar por la pasada A**. Solo se entrega tras **dos rondas consecutivas (A+B+C) sin hallazgos**.
- Anota el resultado para el usuario: nº de rondas y qué se corrigió.

### Paso 6 · Entregar
Responde en este formato (breve):

```
**Script:** <nombre> - <qué hace en una línea>
**Cómo usarlo:** 1) Copia el código. 2) Delta > pega > Execute. 3) Toca el cuadrado o usa <ToggleKey> para abrir/cerrar.
**Verificación:** <N> rondas · corregí: <lista> · No pude probarlo en Delta.
**Supuestos / por confirmar:** <lista o "ninguno">
**Código:** <un solo bloque ```lua completo>
**Si falla:** pega aquí el error exacto (F9 en PC, o escribe /console en el chat en móvil) y la línea.
```

Si el pedido incluía diseño de interfaz, entrega también una **vista previa** en HTML/imagen que imite la UI (ver `references/ui-guidelines.md`, sección "Vista previa").
Menciona **una sola vez**, en una línea, que usar ejecutores incumple las normas de Roblox y puede causar sanciones a la cuenta. No lo repitas ni sermonees.

### Paso 7 · Iterar con errores del usuario
1. Pide el **mensaje exacto** y el **número de línea** (o el nombre de la función).
2. Reproduce el fallo leyendo el código: identifica la causa raíz, no el síntoma.
3. Corrige lo mínimo. No reescribas lo que funciona.
4. Repite los pasos 5 y 6 con el script corregido, e indica qué línea cambió y por qué.

## Qué NO hacer
Ver `references/safety.md`. En corto: nada que robe cookies, tokens o contraseñas; nada que envíe datos del jugador a webhooks; nada de `require(id)` ni `loadstring` de URLs desconocidas sin mostrarle la URL al usuario; nada ofuscado a propósito para ocultar lo que hace; nada que dañe fuera del juego.
