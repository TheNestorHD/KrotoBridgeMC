# KrotoBridgeMC

Mod exclusivamente de servidor para Minecraft **1.21.1 + NeoForge**, destinado a integrar un servidor Minecraft con el canal de Kick de Eskro.

> **Estado:** definición funcional y arquitectura inicial. Todavía no hay una build funcional ni integración implementada. Las capacidades concretas de Kick y el despliegue del intermediario Cloudflare deben verificarse antes de implementarlos.

## Objetivos

- Procesar canjes de recompensas de un canal fijo de Kick.
- Ejecutar comandos de Minecraft configurables mediante plantillas.
- Integrarse con **Hardcore Revive: Mimic Totems** para acciones como otorgar vidas.
- Leer comandos de moderadores en el chat de Kick y responder en el mismo hilo/mensaje cuando la API lo permita.
- Pausar y reanudar el procesamiento automáticamente según el estado y la categoría del directo.
- Notificar resultados en Minecraft, Kick y opcionalmente Discord.
- Administrar todo desde interfaces vanilla, accesibles únicamente a operadores.
- Recuperarse de reinicios y desconexiones sin ejecutar dos veces una recompensa.

## Documentación

- [Especificación funcional](docs/ESPECIFICACION.md)
- [Arquitectura](docs/ARQUITECTURA.md)
- [Decisiones de diseño](docs/DECISIONES.md)
- [Bitácora de desarrollo](docs/BITACORA.md)

## Requisitos previstos

- Minecraft 1.21.1.
- NeoForge para Minecraft 1.21.1.
- Hardcore Revive: Mimic Totems instalado donde corresponda según sus requisitos.
- Una cuenta de Kick autorizada: la identidad de Eskro. No se requiere una segunda identidad de bot.
- Cuenta de Cloudflare de Eskro para el intermediario HTTPS de OAuth/webhooks, sujeto a validación técnica.

## Seguridad

No guardar tokens, secretos OAuth, claves de webhook ni credenciales en Git. Los secretos deberán permanecer en archivos locales del servidor, excluidos del repositorio. Los comandos administrativos se validarán en el servidor; ocultarlos del autocompletado no sustituye la comprobación de permisos.

## Estado actual

Este primer hito documenta los requisitos y las decisiones tomadas en la conversación. La implementación comenzará después de verificar las APIs y cerrar el diseño técnico de los puntos que aún dependen de pruebas.
