# KrotoBridge — Investigación técnica inicial

**Fecha de consulta:** 2026-12-20  
**Alcance:** documentación pública oficial de Kick, NeoForge 1.21.1, Cloudflare y ficha pública de Hardcore Revive.  
**Estado:** investigación documental preliminar. No sustituye pruebas de integración ni confirma compatibilidad binaria.

## 1. Kick: OAuth y scopes

Kick documenta OAuth 2.1. El servidor OAuth es https://id.kick.com, separado del host de API. El flujo de autorización de usuario utiliza Authorization Code, state, PKCE S256 y un redirect_uri que debe coincidir exactamente con el registrado. El intercambio de código requiere client_id, client_secret, redirect_uri, code_verifier y grant_type=authorization_code. El token de usuario permite actuar según los scopes concedidos.

Scopes identificados como relevantes:
- user:read
- channel:read
- channel:rewards:read
- channel:rewards:write
- chat:write
- events:subscribe

No solicitar scopes no necesarios. El flujo debe mantener el secreto OAuth en el Worker o servidor protegido; no incluirlo en el mod distribuible ni en Git. PKCE protege la autorización del cliente, pero no elimina la necesidad de custodiar el secreto de la aplicación en el componente que intercambia el código.

## 2. Kick: recompensas y canjes

La documentación oficial enumera:
- GET /public/v1/channels/rewards
- POST /public/v1/channels/rewards
- PATCH /public/v1/channels/rewards/{id}
- DELETE /public/v1/channels/rewards/{id}
- GET /public/v1/channels/rewards/redemptions
- POST /public/v1/channels/rewards/redemptions/accept
- POST /public/v1/channels/rewards/redemptions/reject

Esto confirma que la API contempla listar, crear, editar y eliminar recompensas, además de consultar/aceptar/rechazar canjes. El scope channel:rewards:write cubre leer, agregar, editar y eliminar recompensas; channel:rewards:read permite lectura. La implementación debe verificar el esquema OpenAPI actual, paginación, parámetros, límites, errores y restricciones de estado antes de codificar cada endpoint.

**Reembolso:** el flujo funcional acordado asume que el rechazo de un canje es la acción que hace que Kick devuelva puntos. No se debe llamar a un segundo mecanismo de reembolso sin evidencia oficial de que sea necesario.

## 3. Kick: eventos y webhook

Kick documenta eventos webhook, incluyendo:
- chat.message.sent
- channel.reward.redemption.updated
- livestream.status.updated
- livestream.metadata.updated

El evento de canje incluye ID del canje, texto de usuario, estado (pending, accepted, rejected), recompensa/ID, coste, usuario que canjeó e identidad del broadcaster. Los eventos de estado y metadatos permiten conocer si el canal está en vivo y si cambió la categoría.

Los webhooks requieren una URL accesible públicamente. La documentación recomienda herramientas de exposición como Cloudflare Tunnel para destinos locales. Los headers incluyen ID de mensaje ULID, timestamp, tipo, versión y firma. La firma se verifica con la clave pública obtenida dinámicamente desde GET /public/v1/public-key; no se debe hardcodear porque puede rotar. La firma cubre message_id.timestamp.raw_body. El receptor debe verificar firma, timestamp, duplicados y tipo/versión antes de aceptar el evento.

La API documenta también una consulta de redenciones pendientes. Debe evaluarse como mecanismo de reconciliación tras desconexiones, pero no asumir que ofrece un historial completo o replay de todos los eventos.

## 4. Kick: chat y respuestas

La API oficial incluye POST /public/v1/chat para enviar mensajes como usuario o bot. El historial de cambios de la documentación indica que se añadió la función de responder a mensajes de chat. La API de chat y su esquema OpenAPI deben consultarse para fijar el nombre exacto del campo de respuesta y sus condiciones.

El evento de chat contiene identidad del remitente y datos de mensaje. Para autorizar comandos !mc, validar el identificador/rol del usuario con los datos oficiales recibidos, no sólo el nombre visible. La lista de roles y campos exactos se comprobará en los payloads y esquema vigente.

## 5. Cloudflare: arquitectura recomendada a probar

La documentación de Kick exige webhook público. La opción que mejor encaja con la preferencia de no abrir puertos es:

1. Worker HTTPS en workers.dev como callback OAuth y endpoint webhook.
2. El Worker valida la firma Kick y deduplica por ID de evento.
3. Worker almacena eventos brevemente en Durable Object/SQLite o Queue.
4. El mod Minecraft inicia conexiones HTTPS salientes periódicas para reclamar eventos pendientes y confirmar su procesamiento.
5. La conexión saliente evita que el Worker necesite iniciar una conexión hacia el servidor de juego.

Cloudflare Queues ofrece entrega al menos una vez, no exactamente una vez. Por eso el consumidor debe ser idempotente y la clave externa del evento debe persistirse. Durable Objects proporcionan estado coordinado y SQLite integrado. No se debe asumir que Cloudflare Queues está disponible/justificado para este volumen: un Durable Object con almacenamiento SQLite puede ser suficiente; se hará una prueba de concepto comparativa.

El callback OAuth debe usar state de un solo uso, TTL corto y vinculación a una sesión de autorización iniciada desde /kick auth. El Worker no debe exponer tokens en URL, logs ni respuesta de navegador.

## 6. Hardcore Revive: Mimic Totems

La ficha pública consultada identifica una versión para Minecraft 1.21.1 y NeoForge, artefacto hardcorerevive-1.9.2.jar, con licencia MIT. La descripción pública documenta comandos OP:
- /revive player <name>
- /revive all
- /revive lives <name>
- /revive lives <name> add|remove <n>

La ficha indica explícitamente que el mod requiere instalación tanto en cliente como en servidor. Esto no impide que KrotoBridge sea server-side, pero sí significa que la dependencia añade su propio requisito para todos los clientes.

**Pendiente obligatorio:** inspeccionar el JAR/código fuente de la versión exacta para conocer el comando registrado, argumentos, resultado del dispatcher, persistencia y cómo confirmar que la vida fue otorgada. No se considera suficiente la descripción de CurseForge para garantizar el contrato de integración. Hasta esa inspección, la integración será mediante adaptador y comando configurable/validado, no acoplamiento directo a clases internas desconocidas.

## 7. NeoForge 1.21.1

La documentación versionada confirma el sistema de configuración TOML mediante ModConfigSpec, con tipos COMMON/CLIENT/SERVER y ubicación de configuración serverconfig para tipo SERVER. La documentación de networking utiliza RegisterPayloadHandlersEvent para registrar payloads.

Para KrotoBridge, al ser server-side, las interfaces administrativas deben construirse con mecanismos compatibles con el cliente vanilla (por ejemplo, contenedores vanilla y menús server-side), sin registrar clases de cliente ni exigir payloads de un mod cliente. Se debe validar el diseño concreto con un servidor dedicado y un cliente sin KrotoBridge.

## 8. Decisiones técnicas preliminares

1. Usar webhook Kick → Worker → cola persistente/almacenamiento → polling HTTPS saliente desde Minecraft, como primera topología a prototipar.
2. Usar OAuth Authorization Code + PKCE, con secreto de aplicación custodiado por Worker.
3. Suscribirse al evento de chat, canjes, estado de directo y metadatos de directo.
4. Usar ID de evento y redemption ID como claves de idempotencia.
5. Usar el endpoint de consulta de redenciones para reconciliación, sujeto a validar filtros/paginación/retención.
6. Mantener adaptador aislado para Hardcore Revive hasta inspeccionar el artefacto exacto.
7. No prometer procesamiento exactamente una vez: usar deduplicación, estados persistidos y NEEDS_REVIEW para resultados ambiguos.

## 9. Pendientes antes del scaffold funcional

- Obtener y revisar OpenAPI completo de Kick para chat, recompensas, canjes, suscripciones a eventos, canales y livestreams.
- Confirmar el campo exacto de reply-to y las propiedades de identidad/roles del chat.
- Confirmar los límites de tasa y la política de reintentos de Kick.
- Probar creación/edición de recompensa y aceptar/rechazar canje en un canal de prueba.
- Verificar si el evento de categoría incluye nombre, ID y broadcaster, y si hay que consultar canales/livestreams para completar el dato.
- Inspeccionar el JAR Hardcore Revive 1.9.2 y validar comando/resultado.
- Crear Worker mínimo con OAuth callback, verificación de firma y cola/polling autenticado.
- Definir cómo almacenar secretos en el hosting ServerArg y cómo actualizar tokens.
- Fijar versión de Java/Gradle/NeoForge MDK y ejecutar una build limpia en entorno dedicado.

## 10. Fuentes consultadas

- Kick OAuth 2.1: https://github.com/KickEngineering/KickDevDocs/blob/main/getting-started/generating-tokens-oauth2-flow.md
- Kick scopes: https://github.com/KickEngineering/KickDevDocs/blob/main/scopes/scopes.md
- Kick event introduction: https://github.com/KickEngineering/KickDevDocs/blob/main/events/introduction.md
- Kick event payloads: https://github.com/KickEngineering/KickDevDocs/blob/main/events/event-types.md
- Kick webhook security: https://github.com/KickEngineering/KickDevDocs/blob/main/events/webhook-security.md
- Kick channel rewards: https://github.com/KickEngineering/KickDevDocs/blob/main/apis/channel-rewards.md
- Kick chat: https://github.com/KickEngineering/KickDevDocs/blob/main/apis/chat.md
- Kick API Swagger: https://api.kick.com/swagger/index.html
- Hardcore Revive: https://www.curseforge.com/minecraft/mc-mods/hardcore-revive-mimic-totems
- Hardcore Revive 1.9.2: https://www.curseforge.com/minecraft/mc-mods/hardcore-revive-mimic-totems/files/9274066
- NeoForge 1.21.1 config: https://docs.neoforged.net/docs/1.21.1/misc/config/
- NeoForge 1.21.1 networking: https://docs.neoforged.net/docs/1.21.1/networking/
- Cloudflare Workers best practices: https://developers.cloudflare.com/workers/best-practices/
- Cloudflare Queues: https://developers.cloudflare.com/queues/reference/how-queues-works/
