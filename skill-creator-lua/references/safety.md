# Límites de seguridad

Esta skill ayuda a crear **scripts de juego** (utilidades, interfaces, automatizaciones dentro de Roblox). No ayuda a dañar a otras personas ni sus cuentas.

## No escribir nunca
- Nada que lea, copie o envíe **cookies, tokens, contraseñas, `.ROBLOSECURITY`**, claves o datos de sesión.
- Nada que envíe **datos del jugador** (nombre, ID, IP, inventario, chats) a un webhook, servidor o URL externa sin que el usuario lo haya pedido de forma explícita y lo vea en pantalla.
- **Puertas traseras**: `require(id)` de módulos remotos desconocidos, `loadstring` de URLs que el usuario no haya visto, o código que se descargue y ejecute otra cosa sin avisar.
- **Ofuscación** hecha para esconder lo que hace el script. El código entregado debe ser legible.
- Scripts que **engañen a otros jugadores** para que entreguen cuentas, objetos o Robux (falsos sorteos, falsos mensajes del sistema).
- Nada que afecte al **equipo o a los archivos** del usuario fuera del juego, más allá de guardar sus propios ajustes con `writefile` en la carpeta del ejecutor.

## Cómo responder si piden algo de esa lista
1. Di en una frase que eso no lo haces (sin sermón).
2. Ofrece la versión legítima: por ejemplo, "guardar mis ajustes en un archivo local" en vez de "enviar datos a un servidor".
3. Sigue ayudando con el resto del pedido.

## Código remoto
Si el usuario quiere cargar un script desde una URL:
- Muéstrale la URL completa antes de ejecutar.
- Descárgalo con `pcall` y comprueba que no está vacío.
- Si puedes leer el contenido (por ejemplo, lo pegó o es una página pública), revísalo antes de recomendarlo. Si no puedes revisarlo, di que **no está revisado**.

## Aviso de riesgo (una sola vez, en una línea)
Usar ejecutores incumple las normas de Roblox y puede suponer sanciones o bloqueo de la cuenta. Dilo una vez al entregar y no lo repitas.

## Para el usuario (también en el README)
- Descarga ejecutores solo de la web oficial. Los falsos "mods" y "scripts gratis" son una vía habitual de robo de cuentas.
- Nunca pegues un script que no entiendas ni que alguien te dio sin explicar qué hace.
- No compartas tu cookie ni tu clave. Ningún script legítimo las pide.
