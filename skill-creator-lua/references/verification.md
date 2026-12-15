# Verificación: mínimo 2 rondas completas

Una **ronda** = pasadas A + B + C. Se entrega solo cuando dos rondas **consecutivas** terminan sin hallazgos. Si una pasada encuentra algo: se corrige y se vuelve a empezar por A (la corrección puede haber roto otra cosa).

> Límite real: aquí no se puede ejecutar Roblox ni Delta. Estas pasadas reducen mucho el riesgo, pero no sustituyen una prueba real. Dilo así al entregar.

## Pasada A · Automática
```
python3 tools/check_lua.py script.lua
```
- [ ] 0 `ERROR`.
- [ ] Cada `AVISO` está corregido o justificado por escrito (ej.: "el bucle espera en la función X").
- [ ] Si el script supera ~150 `local` en el nivel principal, agrupar en tablas.

Qué cubre: cierres de `end`/`until`, paréntesis, errores de otros lenguajes (`!=`, `&&`, `++`), `wait()` obsoleto, `while true` sin espera, `loadstring`/`HttpGet` sin `pcall`.
Qué **no** cubre: nombres de variables mal escritos, APIs inexistentes, lógica. Para eso están B y C.

## Pasada B · Contra la documentación
Construye esta tabla con **cada** API usada (Roblox y ejecutor) y completa la columna de fuente buscando en la web:

| API usada | Existe y se escribe así | Parámetros/valor de retorno correctos | Funciona en cliente | Fuente |
|---|---|---|---|---|
| `Humanoid.UseJumpPower` | sí | booleano | sí | create.roblox.com/docs/... |

- [ ] Todas las filas con fuente. Una API sin fuente = **no verificada** = buscar o quitar.
- [ ] Mayúsculas y minúsculas exactas (`FindFirstChildOfClass`, `JumpRequest`, `GroupTransparency`...).
- [ ] Nombres propios del juego (remotes, NPCs, carpetas) con fuente web; los no confirmados están marcados "por confirmar" y se buscan en tiempo de ejecución.
- [ ] Cada función del ejecutor se detecta con `attempt()` y tiene plan B.

## Pasada C · Ejecución mental
Recorre el script como si lo ejecutaras, en este orden, y comprueba cada línea:

**Arranque**
- [ ] Ejecutarlo dos veces seguidas no duplica la UI ni los bucles (anti doble ejecución).
- [ ] Funciona si `LocalPlayer.Character` aún es `nil`.
- [ ] Funciona si `gethui`, `writefile` o `setclipboard` no existen.

**Interfaz**
- [ ] La ventana abre con animación y se ve completa en pantalla pequeña (móvil horizontal ~ 800 x 360).
- [ ] Minimizar deja el cuadrado visible; tocarlo abre; arrastrarlo no abre.
- [ ] Cada pestaña muestra su página y solo esa.
- [ ] Cambiar de tema actualiza **todos** los colores (nada queda con el color antiguo).
- [ ] El texto cabe en cada control (nombres largos no se salen).

**Lógica de cada función**
- [ ] Activar: hace lo esperado. Desactivar: **deja todo como estaba** (ver `original` en la plantilla).
- [ ] Reaparecer con el interruptor activado: sigue funcionando.
- [ ] No hay bucle sin `task.wait` ni sin `State.Running`.
- [ ] Si falta el objetivo (NPC muerto, objeto no encontrado) el bucle no se cae: `return` o `continue`.
- [ ] Cada `FireServer`/`InvokeServer`/`loadstring`/`HttpGet` va en `pcall`.

**Ajustes guardados** (los fallos más fáciles de pasar por alto)
- [ ] Apagar un interruptor (ej. Notificaciones), cerrar y volver a ejecutar: **se respeta el "apagado"** (el `Callback` se llama también con `false`).
- [ ] Un archivo de ajustes con un tipo incorrecto (`"Speed": true`) **no rompe** el arranque: cada control convierte con `tonumber(x) or Default`.
- [ ] Cada control con `Key` sincroniza su lógica con el valor guardado **al crearse** (toggle, slider y selector).
- [ ] Si falla algo a mitad del script, **volver a ejecutarlo limpia lo ya creado** (el hub se registra en `getgenv()` al principio, no al final).

**Táctil**
- [ ] Arrastrar un deslizador con el dedo no hace scroll de la página a la vez (`ScrollingEnabled = false` durante el arrastre; por confirmar en dispositivo).
- [ ] Solo el dedo que empezó el arrastre mueve la ventana o el deslizador (el joystick no interfiere).

**Cierre**
- [ ] `Hub.Destroy()` vuelca los ajustes pendientes, desconecta todo, borra la UI y restaura valores del personaje.
- [ ] Tras cerrar, volver a ejecutar funciona como la primera vez (también si se hace en menos de 1 segundo).

## Clasificación de errores (para el resumen)
| Tipo | Ejemplo |
|---|---|
| Sintaxis | `end` que falta, `!=` |
| API | Propiedad con mayúscula incorrecta, función que no existe |
| Nulo | `.Character.Humanoid` sin comprobar |
| Bucle | `while true` sin espera |
| Lógica | Desactivar no restaura el valor original |
| UI | Texto fuera de la tarjeta, color sin tema |

## Registro de verificación (se incluye al entregar)
```
Ronda 1: A (2 errores: línea 41 falta end; línea 88 wait()) · B (1 API sin fuente: X) · C (sin hallazgos) -> corregido
Ronda 2: A ok · B ok · C ok
Ronda 3: A ok · B ok · C ok   <- 2 rondas limpias consecutivas
No probado en Delta.
```
