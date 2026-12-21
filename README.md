# KrotoBridgeMC

Mod exclusivamente de servidor para Minecraft **1.21.1 + NeoForge**, destinado a integrar un servidor Minecraft con el canal de Kick de Eskro.

> **Estado:** scaffold inicial de NeoForge creado; build e integración aún no validados. Los contratos exactos de Kick, el transporte Cloudflare y el adaptador Hardcore Revive requieren pruebas de integración.

## Objetivos

- Procesar canjes de recompensas de un canal fijo de Kick.
- Ejecutar comandos de Minecraft configurables mediante plantillas.
- Integrarse con **Hardcore Revive: Mimic Totems** para acciones como otorgar vidas.
- Leer comandos de moderadores en el chat de Kick y responder en el mismo hilo/mensaje cuando la API lo permita.
- Pausar y reanudar el procesamiento automáticamente según el estado y la categoría del directo.
- Notificar resultados en Minecraft, Kick y opcionalmente Discord.
- Administrar todo desde interfaces vanilla, accesibles únicamente a operadores.
- Recuperarse de reinicios y desconexiones sin ejecutar dos veces una recompensa.

## Compilar en Windows

Descarga el repositorio completo y ejecuta **Compilar-KrotoBridge.cmd**. El script comprueba Java 21, intenta instalar Eclipse Temurin JDK 21 mediante winget si falta, descarga Gradle 8.14.3 y ejecuta la compilación. El JAR instalable queda en la carpeta `dist`. También se puede ejecutar `Build-KrotoBridge.ps1` directamente desde PowerShell.

La compilación inicial de GitHub Actions completó correctamente. El script local aún debe probarse en un Windows limpio.

## Documentación

- [Especificación funcional](docs/ESPECIFICACION.md)
- [Arquitectura](docs/ARQUITECTURA.md)
- [Investigación técnica inicial](docs/INVESTIGACION_TECNICA.md)
- [Decisiones de diseño](docs/DECISIONES.md)
- [Bitácora de desarrollo](docs/BITACORA.md)
- [Preparación de Cloudflare y Kick](docs/CLOUDFLARE_Y_KICK.md)

## Requisitos previstos

- Minecraft 1.21.1.
- NeoForge para Minecraft 1.21.1.
- Hardcore Revive: Mimic Totems instalado donde corresponda según sus requisitos.
- Una cuenta de Kick autorizada: la identidad de Eskro. No se requiere una segunda identidad de bot.
- Cuenta de Cloudflare de Eskro para el intermediario HTTPS de OAuth/webhooks.

## Seguridad

No guardar tokens, secretos OAuth, claves de webhook ni credenciales en Git. Los secretos deberán permanecer en archivos locales del servidor o en bindings/secretos del Worker, excluidos del repositorio. Los comandos administrativos se validarán en el servidor; ocultarlos del autocompletado no sustituye la comprobación de permisos.

## Estado actual

Se consolidaron los requisitos, se realizó una primera investigación documental y se creó un scaffold Gradle/NeoForge 1.21.1 con Java 21, punto de entrada server-side y workflow de compilación. Aún falta ejecutar y validar la build, implementar comandos e integraciones, probar Kick/Cloudflare y revisar el artefacto de Hardcore Revive.
