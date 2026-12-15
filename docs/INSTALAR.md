# Instalar la skill y subirla a GitHub

## A. Instalar la skill en Claude

1. Obtén el archivo `skill-creator-lua.skill`. Es un `.zip` que contiene la carpeta `skill-creator-lua/` con `SKILL.md` dentro.
   - Si no lo tienes, comprime tú la carpeta `skill-creator-lua/` (la que tiene `SKILL.md`) en un `.zip`.
2. En Claude abre **Personalizar → Skills** y sube el archivo.
   - Que puedas subir skills depende de tu plan y de la configuración de tu organización.
3. Pruébala con un pedido concreto, por ejemplo:
   - *"Crea un script para Delta con velocidad, salto infinito y una interfaz verde."*
   - *"Este script me da error en Delta: [pega el error y la línea]."*

## B. Subirla a GitHub

Crea primero un repositorio vacío en GitHub (botón **New**, nombre `Skill-creator-lua`, sin README). Después, desde la carpeta del repositorio:

```bash
git init
git add .
git commit -m "Skill-creator-lua: skill para crear scripts Lua de Roblox con Delta"
git branch -M main
git remote add origin https://github.com/TU_USUARIO/Skill-creator-lua.git
git push -u origin main
```

Cambia `TU_USUARIO` por tu usuario de GitHub.

### Ver la vista previa en la web (opcional)
En el repositorio: **Settings → Pages → Branch: `main` / carpeta `/ (root)`**. La maqueta quedará en
`https://TU_USUARIO.github.io/Skill-creator-lua/preview/`.

## C. Usar los scripts en Delta

1. Copia el bloque ` ```lua ` completo que te entregue la skill.
2. En Delta pega el código en el editor y pulsa **Execute**.
3. Toca el cuadrado para abrir o minimizar (en PC también la tecla `RightShift`).
4. Si algo falla, copia el **mensaje de error exacto** de la consola de Roblox (en PC con **F9**, en móvil escribiendo `/console` en el chat) y envíaselo a la skill.

## D. Personalizar rápido

| Quiero... | Dónde |
|---|---|
| Cambiar nombre, letra del cuadrado o tema | `CONFIG` al inicio del script |
| Crear un tema de colores nuevo | `THEMES` (copia una entrada y añade el nombre a `THEME_ORDER`) |
| Añadir pestañas y controles | Sección 5 del script (`addTab`, `addToggle`, `addSlider`, `addButton`, `addSelector`) |
| Ver cómo queda antes de pegarlo | Edita `HUB` y `PAGES` en `preview/index.html` y ábrelo en el navegador |

Guía completa de medidas y temas: `skill-creator-lua/references/ui-guidelines.md`.
