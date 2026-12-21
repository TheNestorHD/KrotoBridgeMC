# KrotoBridge — Arquitectura inicial

**Estado:** propuesta de arquitectura; no representa todavía una implementación verificada.

## 1. Principios

1. El hilo principal de Minecraft nunca realiza llamadas de red bloqueantes.
2. Los eventos externos se convierten en mensajes internos y se procesan de forma asíncrona.
3. Toda mutación del mundo/servidor se agenda de vuelta al hilo correcto de Minecraft.
4. Cada canje se persiste antes de ejecutar acciones.
5. La identidad de Kick es única: Eskro.
6. Los efectos del juego y las notificaciones son flujos separados.
7. Las credenciales nunca se guardan en Git ni se muestran en logs.
8. El estado automático del directo controla el procesamiento en ambos modos; el modo de puntos sólo determina si el mod cambia el estado del canje en Kick.

## 2. Componentes previstos

### Minecraft / NeoForge
- Registro del mod y lifecycle.
- Registro del comando `/kick` con permiso OP.
- Interfaces vanilla administrativas.
- Scheduler seguro para ejecutar comandos/acciones en el servidor.
- Adaptador de Hardcore Revive.
- Configuración JSON.
- Acceso SQLite y repositorio de operaciones.
- Diagnóstico y métricas básicas.

### Kick client
- OAuth y renovación de tokens.
- Cliente HTTP para endpoints oficiales.
- Suscripción/recepción de eventos según el mecanismo admitido por Kick.
- Lectura de mensajes de chat y roles.
- Gestión de recompensas.
- Envío de mensajes y respuestas.
- Aceptación/rechazo de canjes sólo en modo automático.

### Cloudflare bridge
La propuesta es usar un Worker HTTPS en la cuenta de Eskro para callbacks OAuth y, si se confirma que Kick requiere webhooks entrantes, recepción/verificación y entrega de eventos al servidor.

**No se asume que un Worker por sí solo resuelva el transporte Worker → servidor.** Antes de implementar se compararán:
- Worker + Durable Objects/KV/Queues y polling saliente desde Minecraft.
- Cloudflare Tunnel hacia un endpoint del servidor.
- Endpoint HTTPS público propio, si el hosting lo permite.

La opción final debe minimizar puertos entrantes y no exponer Minecraft RCON ni credenciales.

### Discord
- Webhook configurable.
- Cola independiente de entregas.
- Reintentos con backoff.
- Envío de registros estructurados.
- Retención remota gestionada por Discord, no por KrotoBridge.

## 3. Flujo de canje

1. Kick genera el evento de canje.
2. El adaptador lo recibe y normaliza.
3. Se valida canal, ID de recompensa y estado.
4. Se inserta/actualiza en SQLite usando el ID único del canje.
5. El monitor de directo determina si el evento puede procesarse ahora o debe quedar en cola.
6. Se evalúan entrada y plantillas.
7. Se ejecutan comandos principales en el hilo de Minecraft.
8. Se evalúa el resultado real y la condición configurada.
9. En modo automático:
   - éxito → aceptar/completar en Kick;
   - fallo → rechazar en Kick (Kick devuelve puntos).
10. En modo manual:
   - no se modifica el canje en Kick;
   - se anuncia el éxito o fallo.
11. Los anuncios secundarios y Discord se envían mediante colas separadas.
12. Se registra el estado final.

## 4. Pausa y reanudación

El monitor mantiene un estado compuesto:
- conexión/autenticación de Kick válida;
- canal en vivo;
- categoría permitida;
- pausa administrativa, si se configura.

La condición de elegibilidad automática requiere canal en vivo y categoría permitida. La pausa administrativa puede bloquear procesamiento adicional, pero no debe falsear el estado real del directo.

Al pasar a pausado:
- se detiene la admisión/ejecución de nuevos canjes;
- en automático, los canjes pendientes seleccionados para cancelación se rechazan y Kick reembolsa;
- en manual, no se modifica el estado de ningún canje;
- se preservan eventos ya recibidos para recuperación, de acuerdo con su marca temporal y estado.

Al reanudar:
- se reconcilian eventos persistidos;
- se procesan canjes válidos recibidos antes de la caída;
- se deduplican por ID;
- se evita repetir una acción ya confirmada.

La definición de “recibido durante la desconexión” depende de si Kick permite recuperar el evento por API o reentregar el webhook. Se validará experimentalmente.

## 5. Persistencia

### SQLite
Tablas iniciales propuestas:
- `redemptions`: ID Kick, ID recompensa, usuario, input, timestamps, estado, modo de procesamiento.
- `redemption_steps`: comandos y resultados individuales.
- `outbox`: notificaciones pendientes a Kick/Discord.
- `runtime_events`: eventos recientes para diagnóstico.

Índices únicos sobre IDs externos para deduplicación.

### JSON
- `config.json`: canal, intervalos, flags y preferencias.
- `rewards.json`: mapeo de recompensas y plantillas.
- `chat_commands.json`: comandos, permisos y respuestas.
- `messages.json`: textos de notificación.

Los archivos locales de logs se rotan y eliminan tras 24 horas. La base de datos conserva sólo los datos operativos que sean necesarios para deduplicación/recuperación; la política de retención de esos registros debe implementarse explícitamente y no confundirse con la retención de logs de texto.

## 6. Seguridad

- OAuth con flujo compatible con el registro de aplicación de Kick y callback HTTPS.
- Tokens almacenados fuera del repositorio, con permisos de archivo restrictivos.
- No imprimir access/refresh tokens ni códigos de autorización.
- Validar firmas de webhook si se utiliza ese mecanismo.
- Restringir `/kick` y todas las acciones a OP en servidor.
- Validar rol de streamer/moderador en cada comando de Kick.
- Plantillas con escape/validación; evitar sustituciones que permitan inyección de comandos.
- Lista de comandos sensibles y advertencias en el editor.
- Nunca ejecutar comandos proporcionados directamente por un usuario del chat sin validación y permisos.
- Timeouts, límites de frecuencia y backoff para APIs externas.

## 7. Riesgo de ejecución duplicada

No hay una transacción distribuida entre SQLite, el dispatcher de Minecraft y Kick. Si el proceso se cae después de aplicar una vida pero antes de persistir/confirmar el resultado, no es seguro repetir automáticamente el comando.

Por tanto:
- persistir transición a EXECUTING antes de ejecutar;
- guardar resultado inmediatamente;
- si se reinicia con un canje en EXECUTING, aplicar una comprobación específica de la acción cuando exista;
- si no puede determinarse si el efecto ocurrió, marcar NEEDS_REVIEW y no repetir a ciegas;
- implementar idempotencia por recompensa cuando sea posible.

## 8. Validaciones técnicas previas al código

- API vigente de Kick: OAuth, scopes, webhooks/event subscriptions, chat, reply-to-message, rewards, accept/reject y rate limits.
- Requisitos exactos de HTTPS/callback y compatibilidad de IP directa.
- Viabilidad de Cloudflare Worker + transporte saliente.
- NeoForge 1.21.1: comandos, permisos, networking/UI server-side, lifecycle.
- Hardcore Revive: versión, artefacto, comando real y forma de validar éxito.
- Compatibilidad y empaquetado de SQLite/JDBC en el entorno de hosting.
- Política de retención y reconciliación de canjes offline.

## 9. Estructura de paquetes propuesta

`com.thenestorhd.krotobridge`

- `KrotoBridgeMod`
- `command`
- `config`
- `ui`
- `kick.auth`
- `kick.api`
- `kick.events`
- `kick.chat`
- `kick.rewards`
- `redemption`
- `integration.hardcorerevive`
- `discord`
- `storage`
- `security`
- `diagnostics`

Los nombres definitivos se ajustarán a convenciones de NeoForge y al build system elegido.
