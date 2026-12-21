# KrotoBridge — Bitácora

La bitácora registra hitos, cambios de alcance, decisiones y validaciones. Añadir una entrada por cada sesión de trabajo significativa. No registrar credenciales ni datos sensibles.

## 2026-12-20 — Inicio de documentación del proyecto

### Contexto
Se abrió el repositorio `TheNestorHD/KrotoBridgeMC`, inicialmente vacío, para centralizar el código y la documentación de KrotoBridge.

### Requisitos consolidados
- Minecraft 1.21.1 + NeoForge.
- Mod exclusivamente de servidor.
- Integración con el canal fijo de Kick de Eskro.
- Una sola identidad OAuth: Eskro.
- Autorización iniciada mediante `/kick auth` y enlace abierto en navegador.
- Uso previsto de la cuenta Cloudflare de Eskro para el intermediario HTTPS.
- Gestión de recompensas desde el juego, vinculadas por ID de Kick.
- Entradas de texto opcionales u obligatorias.
- Comandos de recompensa múltiples y personalizables mediante plantillas.
- Dos modos: automático y sin gestión automática de puntos.
- En modo automático, éxito acepta y fallo rechaza; Kick devuelve automáticamente los puntos al rechazar.
- En modo sin gestión automática, el mod ejecuta y anuncia el resultado, pero no cambia el estado del canje.
- Pausa/reanudación automáticas según directo en vivo y categoría Minecraft / Minecraft: Java Edition, en ambos modos.
- Comandos de moderador configurables y respuestas en el chat de Kick.
- Interfaces vanilla y administración exclusiva para OP.
- Notificaciones configurables en Minecraft, Kick y Discord.
- Logs locales con retención de 24 horas; archivo histórico en Discord.
- SQLite propuesta para operaciones/cola y JSON para configuración.

### Aclaraciones críticas incorporadas
- “Manual” significa gestión manual del canje desde Kick, no desde la interfaz del servidor.
- En modo manual, la pausa no acepta, rechaza ni reembolsa canjes.
- Un canje válido persistido antes de una caída del servidor debe recuperarse al reiniciar; se evita repetir efectos confirmados y se revisan los estados ambiguos.
- Los fallos de Discord/notificaciones secundarias no deben convertir en fallido un canje cuya acción principal se completó.

### Estado técnico
- El repositorio estaba vacío (sin archivos ni historial de implementación).
- Todavía no se ha implementado código ni se ha generado una build.
- La arquitectura Cloudflare, OAuth, eventos de Kick, endpoints/scopes, reply-to-message y el comando real de Hardcore Revive quedan sujetos a verificación técnica antes de codificar.

### Próximos pasos
1. Verificar documentación oficial vigente de Kick y registrar endpoints, scopes, eventos, límites y restricciones.
2. Verificar NeoForge 1.21.1 y fijar Gradle/Java/toolchain.
3. Verificar artefacto/versión/comandos de Hardcore Revive.
4. Diseñar y probar el flujo OAuth/Cloudflare sin exponer secretos.
5. Definir esquema SQLite y estrategia de recuperación idempotente.
6. Crear scaffold Gradle y primera carga de mod en servidor dedicado.
