# Skill-creator-lua

Una skill para que Claude cree **scripts Lua (Luau) para Roblox con el ejecutor Delta**: con interfaz bonita y táctil, órdenes claras y un proceso de verificación de al menos dos rondas.

![Vista previa de la interfaz](preview/vista-previa.svg)

> **Vista previa interactiva:** descarga el repositorio y abre `preview/index.html` en tu navegador (o activa GitHub Pages, ver `docs/INSTALAR.md`). Cambia de tema y de pestaña, mueve los deslizadores y toca el cuadrado arcoíris.

## Qué hace

| | |
|---|---|
| **Crea scripts** | Un solo archivo `.lua` que se pega completo en Delta (móvil o PC). |
| **Investiga** | Antes de escribir, consulta la documentación de Roblox y las páginas del juego para no inventar nombres ni funciones. |
| **Verifica 2 o más veces** | Pasada A (comprobador automático), B (cada API contra su documentación) y C (ejecución mental). Si algo falla, corrige y repite desde el principio. |
| **Interfaz lista** | Ventana con pestañas, interruptores, deslizadores, botones, selector de tema, notificaciones y un cuadrado minimizado con borde arcoíris que gira. 4 temas incluidos. |
| **Corrige errores** | Pega el error exacto de Delta y la skill localiza la causa y arregla lo mínimo. |

## Estructura

```
Skill-creator-lua/
├── skill-creator-lua/            <- la skill (esta carpeta es la que se instala)
│   ├── SKILL.md                  órdenes y flujo obligatorio
│   ├── references/
│   │   ├── delta-api.md          funciones del ejecutor y cómo detectarlas
│   │   ├── luau-rules.md         sintaxis, trampas y errores típicos
│   │   ├── patterns.md           teleport, bucles de farmeo, remotes...
│   │   ├── ui-guidelines.md      medidas, temas, cómo personalizar
│   │   ├── verification.md       las 3 pasadas y el registro
│   │   └── safety.md             límites
│   ├── templates/
│   │   ├── hub-ui-template.lua   script con interfaz completa
│   │   ├── minimal-script.lua    script sin interfaz
│   │   └── ui-preview-template.html   maqueta de la interfaz
│   └── tools/check_lua.py        comprobador estructural (sin dependencias)
├── preview/                      vista previa (SVG y acceso a la maqueta HTML)
└── docs/INSTALAR.md              cómo instalarla y subirla a GitHub
```

## Instalación rápida

1. Comprime la carpeta `skill-creator-lua/` (la que contiene `SKILL.md`) en un `.zip`.
2. En Claude: **Personalizar → Skills → Subir skill** (si tu plan u organización lo permite).
3. Pídele algo como: *"Hazme un script para Delta con autofarm y una interfaz azul"*.

Pasos detallados y comandos de GitHub en [`docs/INSTALAR.md`](docs/INSTALAR.md).

## Cómo trabaja (resumen del flujo)

1. **Entiende** el pedido (juego, funciones, móvil o PC, estilo).
2. **Investiga** en la web (mínimo 2 fuentes por dato incierto).
3. **Escribe** a partir de la plantilla con interfaz.
4. **Verifica** en rondas A + B + C. Se entrega tras **dos rondas seguidas sin hallazgos**.
5. **Entrega** con el código, qué se verificó y qué queda por confirmar.
6. **Itera** con el error exacto que pegues.

## Probar el comprobador

```bash
python3 skill-creator-lua/tools/check_lua.py --selftest        # 29 pruebas internas
python3 skill-creator-lua/tools/check_lua.py mi_script.lua     # revisa tu script
```

Detecta `end` que faltan, paréntesis sin cerrar, `!=` / `&&` / `++`, `wait()` obsoleto, `while true` sin espera y `loadstring` sin `pcall`.
**No** es un compilador de Luau ni revisa las API de Roblox.

## Límites (honestidad)

- **No se puede ejecutar Roblox ni Delta desde Claude.** La skill reduce mucho el riesgo con sus tres pasadas, pero no sustituye una prueba real. Si algo falla, pega el error exacto.
- No hay una lista oficial de lo que Delta soporta en cada versión. La skill detecta las funciones en tiempo de ejecución y tiene plan B para cada una.
- Los nombres de remotes, jefes e islas de cada juego cambian con las actualizaciones: la skill los busca y marca como "por confirmar" los que no pueda comprobar.
- El Anti-AFK de la plantilla usa `VirtualUser`, que según la documentación de Roblox ya no se mantiene: está marcado como experimental.
- Usar ejecutores incumple las normas de Roblox y puede causar sanciones a la cuenta. Descarga Delta solo de su web oficial.

## Licencia

MIT. Ver [`LICENSE`](LICENSE).
