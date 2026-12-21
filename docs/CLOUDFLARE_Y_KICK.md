# KrotoBridge — Guía de preparación de Cloudflare y Kick

**Estado:** preparación de cuentas y configuración. El Worker funcional todavía no está publicado ni implementado; no configures un webhook de producción apuntando a una ruta inexistente. Cuando se entregue el Worker final, se completarán los nombres definitivos de endpoints y variables.

## Qué vamos a montar

- **Kick:** la cuenta de Eskro autoriza la aplicación. No se crea una segunda cuenta de bot.
- **Cloudflare Worker:** recibe los webhooks firmados de Kick y sirve como callback HTTPS de OAuth.
- **Durable Object con SQLite:** conserva eventos temporalmente, deduplica y permite que el servidor los reclame.
- **Servidor Minecraft:** inicia conexiones HTTPS salientes periódicas a Cloudflare. No necesita abrir puertos entrantes.
- **Identidad de chat:** los mensajes que KrotoBridge publique saldrán con la identidad de Eskro, según los scopes aprobados.

No compartas contraseñas, Client Secret, tokens OAuth, códigos de autorización ni claves privadas por Discord, chat o commits. Los secretos se cargan en Cloudflare como secretos, nunca como variables públicas ni en Git.

## Parte A — Preparar Cloudflare

Necesitas acceso a la cuenta Cloudflare de Eskro.

1. Entra al [Dashboard de Cloudflare](https://dash.cloudflare.com/).
2. Abre **Workers & Pages**.
3. Comprueba si la cuenta ya tiene configurado un subdominio workers.dev. Si no, crea/elige uno desde la sección de Workers.
4. Reserva el nombre de Worker **krotobridge-bridge** (o uno similar disponible). La dirección final tendrá este formato: **https://krotobridge-bridge.<subdominio>.workers.dev**
5. No hace falta comprar un dominio ni abrir puertos del hosting de Minecraft.

### Instalar herramientas para desplegar el Worker

En un PC con Node.js LTS instalado:

~~~powershell
node --version
npm --version
npm create cloudflare@latest -- krotobridge-bridge
~~~

Cuando el asistente pregunte:
- Tipo de proyecto: Worker.
- Lenguaje: TypeScript.
- Git: sí.
- Deploy inmediato: no, hasta incorporar el código final de KrotoBridge.

Dentro del proyecto, Wrangler permite probar y desplegar:

~~~powershell
npx wrangler dev
npx wrangler login
~~~

No ejecutes **npx wrangler deploy** con el Worker de ejemplo. Primero debe incorporarse el código real de KrotoBridge.

## Parte B — Crear la aplicación en Kick

Esto requiere entrar con la cuenta de Eskro.

1. Abre Kick y entra a la configuración de la cuenta.
2. Busca la sección **Developer** / aplicaciones de desarrollador.
3. Crea una aplicación para KrotoBridge.
4. Cuando el Worker esté listo, registra como Redirect URL la dirección exacta que indiquemos. La ruta prevista es **https://krotobridge-bridge.<subdominio>.workers.dev/oauth/callback**, pero debe coincidir exactamente con la ruta configurada en el Worker final.
5. Guarda el Client ID y Client Secret en un gestor de contraseñas. No los publiques ni los envíes en texto plano.

### Scopes previstos

Solicitaremos sólo los permisos necesarios para las funciones habilitadas:

- **user:read** — identificar la cuenta autorizante.
- **channel:read** — consultar canal y categoría.
- **channel:rewards:read** — listar recompensas y canjes.
- **channel:rewards:write** — crear, editar y eliminar recompensas; aceptar/rechazar canjes.
- **chat:write** — publicar mensajes como Eskro.
- **events:subscribe** — suscribirse a eventos de chat, canjes y directo.

No concedas permisos de moderación, stream key ni otros scopes que KrotoBridge no necesite. La lista definitiva se contrastará con las funciones implementadas.

## Parte C — Guardar secretos en Cloudflare

Cuando el Worker final esté en la carpeta del proyecto y tengamos sus nombres de variables confirmados, entra en esa carpeta y ejecuta:

~~~powershell
npx wrangler secret put KICK_CLIENT_ID
npx wrangler secret put KICK_CLIENT_SECRET
~~~

Wrangler pedirá cada valor de forma interactiva. No pongas el secreto directamente en el comando, porque puede quedar en el historial de terminal.

También habrá un secreto aleatorio compartido entre Worker y servidor para autenticar el polling. El nombre definitivo se documentará junto al archivo de configuración del mod. Debe ser largo, aleatorio y distinto del Client Secret de Kick.

Alternativamente, desde Dashboard:
**Workers & Pages → krotobridge-bridge → Settings → Variables and Secrets → Add → Secret**.

Importante:
- Client Secret y tokens OAuth son secretos.
- Los secretos no deben estar en vars, wrangler.jsonc ni el repositorio.
- No pegues capturas donde se vean valores secretos.
- No uses Cloudflare Access delante del endpoint de webhook de Kick: Kick necesita poder enviarle solicitudes públicas. La autenticación y verificación se implementan dentro del Worker.

## Parte D — Webhook de Kick (cuando el Worker esté listo)

La URL webhook prevista será:

**https://krotobridge-bridge.<subdominio>.workers.dev/kick/webhook**

No la registres hasta que confirmemos que esa ruta está desplegada.

En el Developer Dashboard de Kick:
1. Edita la aplicación.
2. Activa **Enable Webhooks**.
3. Pega la URL exacta que entreguemos.
4. Guarda los cambios.

El Worker deberá verificar cada solicitud con:
- Kick-Event-Message-Id
- Kick-Event-Message-Timestamp
- Kick-Event-Signature
- Kick-Event-Type
- Kick-Event-Version

La firma se valida contra la clave pública dinámica de Kick y el cuerpo HTTP crudo. No se debe aceptar un evento sólo porque llegue a la URL. También se deduplica por ID de evento para evitar dobles ejecuciones.

Eventos que se prevé suscribir:
- chat.message.sent
- channel.reward.redemption.updated
- livestream.status.updated
- livestream.metadata.updated

## Parte E — Durable Object y almacenamiento

La primera implementación utilizará un Durable Object con almacenamiento SQLite para la bandeja de entrada de eventos. Cloudflare recomienda SQLite para nuevos Durable Objects. El Worker:
1. Verifica firma y antigüedad del webhook.
2. Rechaza duplicados por ID.
3. Persiste el evento.
4. Permite que el servidor Minecraft reclame eventos por HTTPS saliente.
5. Marca la entrega/confirmación para que no vuelva a despacharse como evento nuevo.

La entrega de colas distribuidas puede ser al menos una vez; la deduplicación también debe existir en KrotoBridge/SQLite. No se promete exactamente una ejecución ante cualquier caída: si el juego aplicó una acción y se cayó antes de confirmar, el mod debe evitar repetirla a ciegas.

## Parte F — Conectar el servidor Minecraft

Cuando exista el build que implemente el puente:

1. El administrador sube el JAR de KrotoBridge a mods del servidor NeoForge 1.21.1.
2. Instala también Hardcore Revive si la función de vidas lo requiere. La ficha de la versión investigada indica que Hardcore Revive requiere instalación en cliente y servidor.
3. Inicia el servidor y comprueba que KrotoBridge cargue sin errores.
4. Un OP ejecuta **/kick auth**.
5. El comando muestra un enlace de autorización de un solo uso.
6. Néstor abre ese enlace en el navegador donde está iniciada la sesión de Eskro y aprueba los scopes.
7. El Worker procesa el callback y entrega la confirmación al servidor por el canal seguro.
8. El administrador configura el canal y verifica el estado desde **/kick status**.

El enlace de autorización debe tener expiración corta y usarse una sola vez. Nunca debe incluir Client Secret ni tokens.

## Parte G — Prueba segura antes de producción

Antes de habilitar recompensas reales:

1. Probar el endpoint de salud del Worker.
2. Probar un webhook firmado de prueba y una firma inválida.
3. Comprobar que un evento repetido se deduplica.
4. Autorizar la cuenta de Eskro y comprobar identidad/canal.
5. Leer estado del directo y categoría.
6. Enviar un mensaje de prueba al chat.
7. Crear una recompensa de prueba y consultar su ID.
8. Probar un canje de bajo coste con gestión automática desactivada.
9. Verificar que un reinicio del servidor no duplique el efecto.
10. Activar modo automático sólo después de validar aceptar/rechazar y reembolso en un canje de prueba.

## Qué necesito del administrador de Cloudflare

Para dejar el puente listo, bastará con confirmar:
- Que la cuenta puede desplegar Workers.
- El subdominio workers.dev elegido.
- El nombre reservado para el Worker.
- Que la aplicación de Kick fue creada y que Client ID/Secret están guardados de forma segura.

**No me envíes el Client Secret ni tokens.** El Client ID tampoco hace falta publicarlo aquí; se configurará directamente en el Worker cuando entreguemos el código.

## Referencias oficiales

- [Crear y desplegar un Worker](https://developers.cloudflare.com/workers/get-started/guide/)
- [Subdominio workers.dev](https://developers.cloudflare.com/workers/configuration/routing/workers-dev/)
- [Secretos de Workers](https://developers.cloudflare.com/workers/configuration/secrets/)
- [Durable Objects con SQLite](https://developers.cloudflare.com/durable-objects/get-started/)
- [OAuth 2.1 de Kick](https://github.com/KickEngineering/KickDevDocs/blob/main/getting-started/generating-tokens-oauth2-flow.md)
- [Scopes de Kick](https://github.com/KickEngineering/KickDevDocs/blob/main/scopes/scopes.md)
- [Eventos de Kick](https://github.com/KickEngineering/KickDevDocs/blob/main/events/event-types.md)
- [Seguridad de webhooks de Kick](https://github.com/KickEngineering/KickDevDocs/blob/main/events/webhook-security.md)
