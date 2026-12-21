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
