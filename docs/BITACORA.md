# KrotoBridge — Bitácora

La bitácora registra hitos, cambios de alcance, decisiones y validaciones. Añadir una entrada por cada sesión de trabajo significativa. No registrar credenciales ni datos sensibles.

## 2026-12-20 — Investigación técnica inicial

### Kick
- La documentación oficial confirma OAuth 2.1 con Authorization Code + PKCE S256 y servidor OAuth en id.kick.com.
- Scopes identificados: user:read, channel:read, channel:rewards:read, channel:rewards:write, chat:write y events:subscribe.
- La API enumera endpoints para listar/crear/editar/eliminar recompensas, consultar canjes, aceptar y rechazar canjes.
- Eventos documentados: chat.message.sent, channel.reward.redemption.updated, livestream.status.updated y livestream.metadata.updated.
- Los webhooks llevan ID de evento ULID, timestamp, tipo, versión y firma. La firma debe verificarse con clave pública dinámica de Kick.
- La API ofrece POST /public/v1/chat y la documentación registra soporte de respuestas a mensajes; falta fijar el campo exacto del OpenAPI.
- La API de canjes pendientes podría ayudar a reconciliar tras desconexiones; su alcance/retención debe probarse.

### Cloudflare
- Se selecciona como primera candidata a prototipar: Worker HTTPS (workers.dev) como callback OAuth y webhook; almacenamiento temporal persistente; polling HTTPS saliente desde Minecraft.
- Esta topología evita que el Worker tenga que abrir conexión al servidor y evita exponer puertos del hosting.
- Se compararán Durable Objects con SQLite y Queues. Queues entrega al menos una vez, por lo que se exige deduplicación/idempotencia.

### Hardcore Revive
- La ficha pública confirma una build 1.21.1 NeoForge 1.9.2 y documenta /revive player <name> y /revive lives <name> add|remove <n>.
- La ficha indica dependencia en cliente y servidor: KrotoBridge puede ser server-side, pero Hardcore Revive requiere que los clientes también lo tengan.
- Pendiente inspeccionar el JAR exacto para confirmar sintaxis real, resultado y método fiable para detectar éxito.

### NeoForge
- Documentación 1.21.1 consultada para configuración y networking.
- Se mantiene el requisito de no registrar clases cliente ni exigir KrotoBridge en clientes vanilla.

### Resultado y límites
- Se creó docs/INVESTIGACION_TECNICA.md con fuentes y hallazgos.
- Se actualizó la arquitectura para reflejar Worker + polling saliente como primera hipótesis.
- No se ha creado aún scaffold ni código funcional.
- No se da por confirmado el campo reply-to, el contrato completo de roles ni la reconciliación de canjes offline.
- No se promete ejecución exactamente una vez; se conservará NEEDS_REVIEW ante resultados ambiguos.

### Próximos pasos
1. Obtener OpenAPI completo y cerrar contratos de chat/rewards/events.
2. Descargar/inspeccionar Hardcore Revive 1.9.2.
3. Fijar Gradle, Java y MDK de NeoForge 1.21.1.
4. Crear scaffold y probar carga en servidor dedicado.
5. Prototipar Worker y flujo de webhook/polling antes de conectar recompensas reales.

## 2026-12-20 — Scaffold inicial NeoForge

### Archivos añadidos
- settings.gradle y build.gradle con ModDevGradle.
- gradle.properties fijando Minecraft 1.21.1, NeoForge 21.1.268 y Java 21.
- Punto de entrada Java KrotoBridgeMod sin referencias a clases cliente.
- Metadata neoforge.mods.toml declarando carga server-side.
- .gitignore para builds, datos locales y secretos.
- GitHub Actions para compilar con Java 21 y Gradle 8.14.3.

### Decisiones de prudencia
- No se añadió todavía Hardcore Revive como dependencia Gradle obligatoria: falta verificar mod ID, coordenadas/repositorio y contrato binario del JAR 1.9.2.
- No se añadieron comandos ni interfaces hasta validar el scaffold compilando.
- No se incluyó Gradle Wrapper porque el JAR del wrapper es binario y esta primera carga de archivos se hizo mediante GitHub Contents API; CI instala Gradle 8.14.3 directamente.
- No se ha ejecutado todavía una build local ni se ha confirmado el resultado de GitHub Actions. El scaffold es código inicial, no una build verificada.

## 2026-12-21 — Scripts Windows y guía de Cloudflare/Kick

### Archivos añadidos
- Build-KrotoBridge.ps1: comprueba Java 21, instala Eclipse Temurin JDK 21 mediante winget si falta, descarga Gradle 8.14.3, ejecuta clean build y copia el JAR instalable a dist.
- Compilar-KrotoBridge.cmd: lanzador de doble clic para el script PowerShell.
- docs/CLOUDFLARE_Y_KICK.md: preparación de Cloudflare workers.dev, aplicación Kick, scopes, secretos, webhook, Durable Objects SQLite y conexión prevista con el servidor.

### Validación
- La ejecución inicial de GitHub Actions para el scaffold terminó en SUCCESS con Java 21 y Gradle 8.14.3.
- El script PowerShell todavía requiere prueba en Windows real/limpio.
- La guía deja explícito que el Worker funcional aún no está implementado: no registrar callback/webhook ni desplegar el Worker de ejemplo hasta recibir el código final.
- No se solicitan ni guardan credenciales. Client Secret y tokens deben introducirse directamente como secretos de Cloudflare.

### Próximo paso
- Probar Build-KrotoBridge.ps1 en Windows 10/11.
- Implementar el Worker y su contrato de polling/OAuth/webhooks.
- Implementar la conexión del mod con el Worker; el scaffold actual no contiene aún comandos ni funciones de integración.
