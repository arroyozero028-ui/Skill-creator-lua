# Funciones del ejecutor (Delta) - cómo usarlas sin romper el script

## Principio
Los scripts de Delta corren en el **cliente** de Roblox con funciones extra que Roblox no trae (`loadstring`, `writefile`, `gethui`...). **No hay una lista oficial y fiable de lo que Delta soporta en cada versión.** Por eso:

1. Detecta cada función una sola vez al inicio con `attempt(function() return nombre end)`.
2. Comprueba `type(f) == "function"` antes de llamarla.
3. Ten un plan B o avisa al usuario con `notify()`. Nunca dejes que el script se caiga por una función ausente.

```lua
local function attempt(fn)
    local ok, value = pcall(fn)
    if ok then
        return value
    end
    return nil
end

local Compat = {
    gethui = attempt(function() return gethui end),
    setclipboard = attempt(function() return setclipboard end),
}

if type(Compat.setclipboard) == "function" then
    Compat.setclipboard("texto")
end
```

## Qué se sabe y qué no (estado de las fuentes)
- El estándar **UNC** (nombres comunes de funciones entre ejecutores) figura como **retirado** en su repositorio oficial; su web (scriptunc.org) fue eliminada. Sigue siendo la referencia de nombres que la mayoría de ejecutores copian. Fuente: <https://github.com/unified-naming-convention/NamingStandard>
- **sUNC** es una prueba de compatibilidad que comprueba si un ejecutor cumple esos nombres (documentación: <https://penguins-organization-2.gitbook.io/sunc-docs>). Que un ejecutor pase una prueba no garantiza el mismo comportamiento en cada función.
- Las páginas sobre Delta encontradas al crear esta skill son **promocionales** y no detallan qué funciones soporta. No las uses como prueba.
- Antes de depender de una función concreta, búscala en la web junto con el nombre "Delta" o "UNC" y contrasta con **2 fuentes**.

## Tabla de funciones habituales (todas: detectar antes de usar)

| Función | Para qué | Si falta |
|---|---|---|
| `loadstring(código)` | Ejecutar código desde texto | No cargar scripts externos; avisar |
| `game:HttpGet(url)` | Descargar texto de una URL | Probar `request`/`http_request`; si no, avisar |
| `request` / `http_request` | Peticiones HTTP | Omitir la función de red |
| `getgenv()` | Tabla global que sobrevive entre ejecuciones | Usar `_G` |
| `gethui()` | Contenedor de GUI oculto del juego | `CoreGui` y, si falla, `PlayerGui` |
| `identifyexecutor()` | Nombre y versión del ejecutor | Mostrar "desconocido" |
| `writefile` / `readfile` / `isfile` | Guardar y leer ajustes | No guardar; la UI sigue funcionando |
| `makefolder` / `isfolder` / `listfiles` / `delfile` | Carpetas y archivos | Omitir |
| `setclipboard` | Copiar al portapapeles | Mostrar el texto en la UI |
| `queue_on_teleport` | Reejecutar tras cambiar de servidor | Avisar al usuario |
| `fireclickdetector` / `fireproximityprompt` / `firetouchinterest` | Activar interacciones | Acercar el personaje y avisar |
| `hookfunction` / `hookmetamethod` / `getrawmetatable` / `newcclosure` / `checkcaller` / `getnamecallmethod` | Hooks (avanzado) | Evitar salvo necesidad real; el script debe seguir útil sin ellos |
| `Drawing` | Dibujo 2D sobre la pantalla | Usar `Highlight` o `BillboardGui` |
| `WebSocket` | Conexión websocket | Omitir |
| `getconnections` / `firesignal` | Señales de eventos | Omitir |

## Notas específicas de móvil
- No hay teclado: **todo** control necesita botón en la UI. La tecla de `CONFIG.ToggleKey` es solo un extra en PC.
- Se toca con el dedo: usa `Activated` en botones (sirve para ratón y táctil) y áreas de toque de al menos 40 px.
- Arrastrar un deslizador dentro de un `ScrollingFrame` puede mover también el scroll: mantén los controles horizontales cortos y con margen.
- Evita colocar elementos en la esquina superior izquierda (menú y chat de Roblox) y en las esquinas inferiores (joystick y botón de salto).

## Problemas frecuentes y qué pedir al usuario
Estos puntos salen de una guía de terceros (<https://www.fdaytalk.com/delta-executor-roblox-errors>) y **no están verificados por la documentación oficial de Delta**; úsalos como pistas, no como hechos:

- *"Your Roblox version is outdated"* / el ejecutor no inyecta tras una actualización de Roblox: instalar la última versión de Delta.
- *Delta no ejecuta scripts*: reinstalar desde la web oficial y buscar la opción de instalar dependencias en la sección de arreglos (Configure > Fixes).
- Si el script falla, no adivines: pide el **mensaje exacto** de la consola de Roblox (F9 en PC, `/console` en el chat en móvil) y la línea.
