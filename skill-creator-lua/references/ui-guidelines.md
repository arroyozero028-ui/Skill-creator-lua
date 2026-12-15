# Guía de interfaz y personalización

Objetivo: una UI **bonita, clara y cómoda con el dedo**. La plantilla `templates/hub-ui-template.lua` ya cumple todo esto; aquí está cómo personalizarla sin romperla.

## 1. Estructura que debe tener toda interfaz
1. **Ventana** centrada, base 520 x 300, con esquinas redondeadas (14) y borde del color de acento.
2. **Barra superior** (42 px): título a la izquierda; botones de minimizar y cerrar a la derecha. Se arrastra desde aquí.
3. **Barra lateral** (132 px) con **una pestaña por función**: Principal / Farm / Combate / Jugador / Teleport / Ajustes / Info.
4. **Página** de la pestaña activa con secciones (`addSection`) que agrupan controles relacionados.
5. **Cuadrado minimizado** de 44 x 44 con la letra del hub y un **borde arcoíris que gira**; se arrastra y, al tocarlo, abre la ventana.
6. **Notificaciones** arriba al centro para confirmar acciones.

## 2. Reglas de diseño (cúmplelas siempre)
| Tema | Regla |
|---|---|
| Táctil | Controles de al menos **40 px** de alto (las tarjetas de la plantilla miden 44) |
| Texto | Cuerpo 14, secciones 12 en mayúsculas, título 16. Nada por debajo de 12 |
| Contraste | Texto claro sobre fondo oscuro; el texto sobre el acento usa `OnAccent` (en `Mono` es oscuro) |
| Espaciado | 8 entre tarjetas, 12 de margen de página, 14 de margen interno |
| Orden | Lo más usado arriba; máximo 6 o 7 controles visibles por pestaña antes de hacer scroll |
| Nombres | Verbo + objeto: "Auto farmear nivel", "Recoger frutas". Evita siglas |
| Estado | Cada interruptor muestra claramente encendido/apagado (color de acento = encendido) |
| Peligro | Acciones destructivas (cerrar hub, rejoin) al final de su pestaña y con aviso |
| Pantalla | `UIScale` calculado con el tamaño de pantalla: `clamp(min(ancho/640, alto/380), 0.55, 1.15)` |
| Animación | Abrir 0.28 s (escala 0.85 a 1 con *Back* y desvanecer); cerrar 0.2 s; interruptor 0.15 s |
| Posición | Esquinas superior izquierda e inferiores están ocupadas por controles de Roblox en móvil: el cuadrado nace a la izquierda-centro |

## 3. API de la plantilla (todo lo que puedes usar en la sección 5)
```lua
local tab = addTab("Nombre")
addSection(tab, "Título")
addLabel(tab, "Texto")                       -- devuelve objeto con :SetText("nuevo")
addToggle(tab, { Text = "...", Default = false, Key = "ClaveGuardado", Callback = function(on) end })
addSlider(tab, { Text = "...", Min = 0, Max = 100, Default = 50, Step = 1, Key = "ClaveGuardado", Callback = function(v) end })
addButton(tab, { Text = "...", Callback = function() end })
addSelector(tab, { Text = "...", Options = { "A", "B" }, Default = "A", Key = "ClaveGuardado", Callback = function(v) end })
notify("Mensaje", 2.5)
```
- `Key` es opcional: si se indica y el ejecutor tiene `writefile`/`readfile`, el valor se guarda entre sesiones.
- Los `Callback` van protegidos con `pcall`: un error se muestra con `warn` y no rompe la UI.
- `toggle` llama al `Callback` una vez al crearse si empieza encendido; `slider`, siempre una vez para sincronizar el valor.

## 4. Personalización rápida
**Cambiar nombre, letra del cuadrado y tema inicial:** edita `CONFIG`.

**Crear un tema nuevo:** copia una entrada de `THEMES`, cámbiale el nombre y los 7 colores, y añade el nombre a `THEME_ORDER`.
```lua
Bosque = {
    Window = Color3.fromRGB(14, 22, 16), Panel = Color3.fromRGB(20, 32, 23), Item = Color3.fromRGB(28, 46, 33),
    Accent = Color3.fromRGB(132, 204, 22), OnAccent = Color3.fromRGB(14, 22, 16),
    Text = Color3.fromRGB(236, 250, 232), SubText = Color3.fromRGB(150, 180, 146),
},
```
Comprueba el contraste: el texto debe leerse con claridad sobre `Item`, y `OnAccent` sobre `Accent`.

**Cambiar el tamaño de la ventana:** `Size = UDim2.fromOffset(520, 300)` en `Window`, y el divisor del cálculo de escala (`640` y `380`) proporcional al nuevo tamaño.

**Cambiar la velocidad del arcoíris:** el `140` en `Rainbow.Rotation + dt * 140` (grados por segundo).

**Mover el cuadrado de inicio:** `Position = UDim2.fromScale(0.04, 0.4)` en `Square`.

**Añadir una pestaña:** `local t = addTab("Farm")` y añade controles. La barra lateral hace scroll si hay muchas.

## 5. Vista previa (imagen / página)
Cuando el usuario pida ver cómo queda la interfaz:
1. Parte de `templates/ui-preview-template.html`. Es una página HTML sola (sin dependencias) que imita la ventana, el cuadrado arcoíris, los temas y la vista PC/móvil.
2. Sustituye en el bloque `const PAGES = {...}` las pestañas y controles por los del script que estés creando, y el nombre y la letra en `const HUB = {...}`.
3. Si hay navegador disponible, genera la imagen: `google-chrome --headless=new --no-sandbox --hide-scrollbars --window-size=1280,980 --screenshot=vista.png file:///ruta/vista.html`.
4. Entrega la página y la imagen. Aclara que es una **maqueta fiel pero no es Roblox**: los tamaños y colores coinciden con el código, la tipografía es la del navegador (en el juego es Gotham).
