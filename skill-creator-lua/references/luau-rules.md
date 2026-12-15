# Reglas de Luau para scripts de Delta

Luau es el Lua de Roblox. Estas reglas evitan los errores más comunes.

## Sintaxis que SÍ existe en Luau
- `continue` dentro de bucles.
- Asignaciones compuestas: `x += 1`, `x -= 1`, `x *= 2`, `s ..= "texto"`.
- Anotaciones de tipo opcionales: `local n: number = 5`.
- If como expresión: `local color = if activo then verde else rojo`.
- Cadenas con interpolación: `` `Hola {nombre}` ``.
- División entera: `a // b`.
- Librería `task`: `task.wait`, `task.spawn`, `task.defer`, `task.delay`, `task.cancel`.

## Sintaxis que NO existe (error de sintaxis seguro)
| Escribes | Usa en Lua |
|---|---|
| `!=` | `~=` |
| `&&`, `\|\|`, `!x` | `and`, `or`, `not x` |
| `i++` | `i += 1` |
| `// comentario`, `/* */` | `-- comentario`, `--[[ ... ]]` |
| `switch`, `try/catch` | cadena de `if`/`elseif`, `pcall` |
| `goto` | no existe en Luau; reestructura con funciones o `continue` |
| `cond ? a : b` | `if cond then a else b` (expresión) o `cond and a or b` si `a` nunca es `false`/`nil` |

## Esperas y concurrencia
- **Siempre** `task.wait(n)`, nunca `wait(n)` (obsoleto). Fuente: <https://devforum.roblox.com/t/is-wait-or-taskwait-better-what-are-the-pros-and-cons/2840795>
- `task.wait()` sin argumento espera un frame: solo para movimiento suave. Para comprobaciones y ataques usa 0.1 o más.
- Todo `while` infinito necesita `task.wait` dentro y una condición de salida (`State.Running`).
- Para lanzar algo sin bloquear: `task.spawn(function() ... end)`.
- `RemoteFunction:InvokeServer()` puede quedarse esperando para siempre: ejecútalo dentro de `task.spawn` + `pcall`.

## Valores nulos (la causa nº 1 de errores)
- `Instance:FindFirstChild("X")` devuelve `nil` si no existe: **comprueba antes de usar**.
- `WaitForChild("X", 10)` con tiempo máximo; si devuelve `nil`, cancela con elegancia.
- `character and character:FindFirstChild("HumanoidRootPart")` es el patrón seguro.
- El error `attempt to index nil with 'X'` significa que algo antes de `.X` era `nil`.
- `LocalPlayer.Character` puede ser `nil` al arrancar y durante la reaparición.

## Estilo de llamada
- Métodos con dos puntos: `obj:Metodo()`. Propiedades con punto: `obj.Propiedad`.
- `Instance.new("Frame")`: asigna `Parent` **al final** (más rápido y evita reordenar).
- `typeof(x)` conoce los tipos de Roblox (`"Instance"`, `"Vector3"`, `"RBXScriptConnection"`); `type(x)` solo los de Lua.

## Tablas y cadenas
- Las listas empiezan en 1. `#lista` falla si hay huecos (`nil`) en medio.
- `table.insert`, `table.remove`, `table.find(lista, valor)`, `table.unpack`, `table.pack`.
- Concatenar: `"a" .. tostring(n)`. Con un número escrito a mano pon espacios (`5 .. "x"`): `5.."x"` es un error de sintaxis. Con variables no hace falta.
- `string.format("%d", n)` espera un entero; para decimales usa `%.1f`.

## Cliente, no servidor
Los scripts del ejecutor corren en el **cliente**. Cambiar propiedades de objetos del mundo **no** se replica al servidor (solo lo que el cliente controla: su personaje, por ejemplo). Para afectar al servidor hay que usar los RemoteEvents que el propio juego ofrece, con los argumentos exactos que espera (confírmalos en la web; no los inventes).

## Límites y rendimiento
- Lua permite como máximo **200 variables locales activas por función**. Si el nivel principal pasa de ~120 `local`, agrupa en tablas (`State`, `Features`, `UI`).
- No llames a `GetDescendants()` ni `GetChildren()` de contenedores enormes en cada vuelta: guarda el resultado y refréscalo cada pocos segundos.
- No crees instancias (`Instance.new`) dentro de bucles rápidos: reutiliza.
- Guarda **todas** las conexiones (`Connect`) para desconectarlas al cerrar el hub.

## Trampas conocidas de la interfaz (verificadas en la documentación y el DevForum)
| Trampa | Qué hacer |
|---|---|
| Un `UIStroke` hijo **directo** de un `CanvasGroup` **no** se desvanece con `GroupTransparency` (el borde se queda flotando al cerrar). Fuente: <https://devforum.roblox.com/t/grouptransparency-does-not-affect-uistrokes-that-are-parented-to-it/3077614> | Mete el `UIStroke` en un `Frame` hijo transparente que cubra el `CanvasGroup` (la plantilla lo hace con `WinBorder`) |
| Con el trazo centrado sobre el borde, el `CanvasGroup` recorta la mitad exterior | `BorderStrokePosition = Enum.BorderStrokePosition.Inner`, asignado dentro de `pcall` |
| `UIStroke` sobre un `TextButton`/`TextLabel` se aplica al **texto** | `ApplyStrokeMode = Enum.ApplyStrokeMode.Border` para que vaya al borde del objeto |
| Un `UIGradient` hijo de un `UIStroke` colorea el trazo (así se hace el borde arcoíris) | Girar con `Rotation`, no con `Offset` |
| Con varios dedos, `InputChanged` con `UserInputType.Touch` llega de **todos** los dedos | Seguir solo el `InputObject` que empezó el arrastre (`input == dragInput`), nunca cualquier `Touch` |
| `VirtualUser` (Anti-AFK) lleva años sin mantenimiento y "ya no funciona muy bien". Fuente: <https://robloxapi.github.io/ref/class/VirtualUser.html> | Llamarlo en `pcall` y presentarlo como "experimental"; no prometer que evita el kick |
| `Frame` por encima con `BackgroundTransparency = 1` | No bloquea toques salvo que tenga `Active = true` o sea un botón |

## Depuración rápida
| Mensaje | Causa probable |
|---|---|
| `attempt to index nil with 'X'` | Algo antes de `.X` es `nil` (personaje, hijo no encontrado) |
| `attempt to call a nil value` | Función inexistente o mal escrita (mayúsculas), o función del ejecutor ausente |
| `X is not a valid member of Y` | Nombre de propiedad/hijo incorrecto; revisa mayúsculas en la documentación |
| `Expected 'end' (to close 'function'...)` | Falta un `end` |
| `Players.LocalPlayer.PlayerGui is not a valid member` | El script corrió antes de que cargara el jugador; usa `game:IsLoaded()` y `WaitForChild` |
| El juego se congela al ejecutar | Bucle sin `task.wait` |
