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
- Registro del comando /kick con permiso OP.
- Interfaces vanilla administrativas.
- Scheduler seguro para ejecutar comandos/acciones en el servidor.
- Adaptador de Hardcore Revive.
- Configuración JSON.
- Acceso SQLite y repositorio de operaciones.
- Diagnóstico y métricas básicas.
- Cliente HTTPS saliente para recibir lotes de eventos y confirmar su procesamiento.

### Kick client
- OAuth y renovación de tokens.
- Cliente HTTP para endpoints oficiales.
- Suscripción/recepción de eventos según el mecanismo admitido por Kick.
- Lectura de mensajes de chat y roles.
- Gestión de recompensas.
- Envío de mensajes y respuestas.
- Aceptación/rechazo de canjes sólo en modo automático.

### Cloudflare bridge
La primera topología a prototipar será:

1. Worker HTTPS en workers.dev como callback OAuth y endpoint webhook.
2. El Worker verifica la firma del webhook usando la clave pública dinámica de Kick.
3. Deduplica eventos por el ID de mensaje de Kick.
4. Persiste eventos en Durable Object con SQLite o en Queue, tras comparar complejidad/coste.
5. Minecraft realiza polling HTTPS saliente autenticado, reclama eventos y confirma su procesamiento.
6. El Worker nunca necesita iniciar una conexión entrante al servidor de juego.

Kick exige una URL webhook públicamente accesible. Los headers de webhook incluyen ID ULID, timestamp, tipo, versión y firma. La firma se calcula sobre ID + timestamp + cuerpo HTTP crudo; la clave pública debe recuperarse dinámicamente porque puede rotar.

Cloudflare Queues ofrece entrega al menos una vez, no exactamente una vez. Por eso el consumidor debe ser idempotente y persistir la clave externa del evento. Durable Objects proporcionan estado coordinado y SQLite integrado. No se presupone todavía cuál de los dos servicios será necesario.

El callback OAuth usa state de un solo uso, TTL corto y vinculación a una sesión de autorización iniciada desde /kick auth. El secreto de cliente OAuth queda en el Worker, no en el mod ni en Git.

### Alternativas de transporte
- Worker + Durable Objects/Queues y polling saliente desde Minecraft: candidata preferida.
- Cloudflare Tunnel hacia endpoint del servidor: alternativa a probar.
- Endpoint HTTPS público propio: sólo si el hosting lo permite y resulta más simple.

No exponer Minecraft RCON ni credenciales.

### Discord
- Webhook configurable.
- Cola independiente de entregas.
- Reintentos con backoff.
- Envío de registros estructurados.
- Retención remota gestionada por Discord, no por KrotoBridge.

## 3. Flujo de canje

1. Kick genera el evento de canje.
2. Worker verifica firma, timestamp, versión y deduplicación.
3. Worker almacena el evento.
4. Minecraft lo reclama por polling HTTPS saliente.
5. El adaptador lo normaliza y valida canal, ID de recompensa y estado.
6. Se inserta/actualiza en SQLite usando el ID único del canje.
7. El monitor de directo determina si el evento puede procesarse ahora o debe quedar en cola.
8. Se evalúan entrada y plantillas.
9. Se ejecutan comandos principales en el hilo de Minecraft.
10. Se evalúa el resultado real y la condición configurada.
11. En modo automático: éxito → aceptar/completar en Kick; fallo → rechazar en Kick (Kick devuelve puntos).
12. En modo manual: no se modifica el canje en Kick; se anuncia el éxito o fallo.
13. Los anuncios secundarios y Discord se envían mediante colas separadas.
14. Se confirma al Worker que el evento fue persistido/procesado de acuerdo con el protocolo acordado.
15. Se registra el estado final.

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

La consulta oficial de redenciones pendientes se evaluará para reconciliación. No se asume que permita recuperar todos los eventos ocurridos mientras el servidor estuvo desconectado.

## 5. Persistencia

### SQLite
Tablas iniciales propuestas:
- redemptions: ID Kick, ID recompensa, usuario, input, timestamps, estado, modo de procesamiento.
- redemption_steps: comandos y resultados individuales.
- outbox: notificaciones pendientes a Kick/Discord.
- runtime_events: eventos recientes para diagnóstico.
- bridge_inbox: IDs de eventos recibidos desde Worker y confirmaciones.

Índices únicos sobre IDs externos para deduplicación.

### JSON
- config.json: canal, intervalos, flags y preferencias.
- rewards.json: mapeo de recompensas y plantillas.
- chat_commands.json: comandos, permisos y respuestas.
- messages.json: textos de notificación.

Los archivos locales de logs se rotan y eliminan tras 24 horas. La base de datos conserva sólo los datos operativos que sean necesarios para deduplicación/recuperación; la política de retención de esos registros debe implementarse explícitamente y no confundirse con la retención de logs de texto.

## 6. Seguridad

- OAuth Authorization Code + PKCE y callback HTTPS.
- Tokens y secreto de cliente almacenados fuera del repositorio, con permisos restrictivos.
- No imprimir access/refresh tokens ni códigos de autorización.
- Validar firma de webhook con clave pública dinámica de Kick.
- Validar timestamp, tipo, versión, ID único y tamaño del cuerpo.
- Restringir /kick y todas las acciones a OP en servidor.
- Validar rol de streamer/moderador en cada comando de Kick.
- Plantillas con escape/validación; evitar sustituciones que permitan inyección de comandos.
- Lista de comandos sensibles y advertencias en el editor.
- Nunca ejecutar comandos proporcionados directamente por un usuario del chat sin validación y permisos.
- Timeouts, límites de frecuencia y backoff para APIs externas.
- Autenticación fuerte del polling Minecraft ↔ Worker; no confiar sólo en un identificador de servidor.

## 7. Riesgo de ejecución duplicada

No hay una transacción distribuida entre SQLite, el dispatcher de Minecraft y Kick. Si el proceso se cae después de aplicar una vida pero antes de persistir/confirmar el resultado, no es seguro repetir automáticamente el comando.

Por tanto:
- persistir transición a EXECUTING antes de ejecutar;
- guardar resultado inmediatamente;
- si se reinicia con un canje en EXECUTING, aplicar una comprobación específica de la acción cuando exista;
- si no puede determinarse si el efecto ocurrió, marcar NEEDS_REVIEW y no repetir a ciegas;
- implementar idempotencia por recompensa cuando sea posible.

## 8. Validaciones técnicas pendientes

- Obtener y revisar OpenAPI completo de Kick para parámetros, esquemas, límites, errores y paginación.
- Confirmar campo exacto de reply-to y propiedades de identidad/roles.
- Probar creación/edición de recompensa y aceptar/rechazar canje.
- Validar reconciliación de redenciones tras desconexión.
- Verificar artefacto y comando de Hardcore Revive.
- Probar Worker, firma, OAuth, polling y confirmaciones.
- Validar SQLite/JDBC y el empaquetado en hosting.
- Fijar Java/Gradle/NeoForge MDK y ejecutar una build limpia.

## 9. Estructura de paquetes propuesta

com.thenestorhd.krotobridge

- KrotoBridgeMod
- command
- config
- ui
- kick.auth
- kick.api
- kick.events
- kick.chat
- kick.rewards
- bridge
- redemption
- integration.hardcorerevive
- discord
- storage
- security
- diagnostics

Los nombres definitivos se ajustarán a convenciones de NeoForge y al build system elegido.
