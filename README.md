# KrotoBridgeMC

Mod exclusivamente de servidor para Minecraft **1.21.1 + NeoForge**, destinado a integrar un servidor Minecraft con el canal de Kick de Eskro.

> **Estado:** definición funcional e investigación técnica inicial. Todavía no hay una build funcional ni integración implementada. Los contratos exactos de Kick, el transporte Cloudflare y el adaptador Hardcore Revive requieren pruebas de integración.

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
- [Investigación técnica inicial](docs/INVESTIGACION_TECNICA.md)
- [Decisiones de diseño](docs/DECISIONES.md)
- [Bitácora de desarrollo](docs/BITACORA.md)

## Requisitos previstos

- Minecraft 1.21.1.
- NeoForge para Minecraft 1.21.1.
- Hardcore Revive: Mimic Totems instalado donde corresponda según sus requisitos.
- Una cuenta de Kick autorizada: la identidad de Eskro. No se requiere una segunda identidad de bot.
- Cuenta de Cloudflare de Eskro para el intermediario HTTPS de OAuth/webhooks.

## Seguridad

No guardar tokens, secretos OAuth, claves de webhook ni credenciales en Git. Los secretos deberán permanecer en archivos locales del servidor o en bindings/secretos del Worker, excluidos del repositorio. Los comandos administrativos se validarán en el servidor; ocultarlos del autocompletado no sustituye la comprobación de permisos.

## Estado actual

Se consolidaron los requisitos y se realizó una primera investigación documental. Kick confirma endpoints de gestión de recompensas, canjes y webhooks firmados. La topología Worker + polling saliente desde Minecraft es la primera candidata para evitar puertos entrantes. Aún faltan pruebas de API, revisión del artefacto de Hardcore Revive y el scaffold Gradle.
