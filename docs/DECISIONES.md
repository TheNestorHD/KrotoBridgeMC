# KrotoBridge — Registro de decisiones

Este documento conserva las decisiones funcionales acordadas con el usuario. Las decisiones nuevas deben añadirse al final con fecha y motivo; no borrar decisiones históricas, sino marcarlas como sustituidas.

## D-001 — Plataforma
**Decisión:** Minecraft 1.21.1 con NeoForge.  
**Motivo:** versión objetivo solicitada.

## D-002 — Mod server-side
**Decisión:** KrotoBridge no debe requerir instalación en los clientes.  
**Nota:** Hardcore Revive mantiene sus propios requisitos de instalación.

## D-003 — Canal fijo
**Decisión:** integrar un único canal de Kick, el de Eskro.

## D-004 — Identidad única de Kick
**Decisión:** utilizar la identidad/cuenta de Eskro para todas las operaciones. No diseñar una segunda autenticación obligatoria para una cuenta bot separada.  
**Aclaración:** si se crea un bot vinculado a la identidad de Eskro, no cambia el requisito de una única identidad OAuth.

## D-005 — OAuth iniciado desde Minecraft
**Decisión:** `/kick auth` genera un enlace que el operador abre en su navegador con la sesión de Eskro.  
**Motivo:** el propietario quiere realizar la vinculación desde el servidor y autorizarla en su propio navegador.

## D-006 — Cloudflare
**Decisión:** reutilizar la cuenta de Cloudflare de Eskro y preferir una URL HTTPS `workers.dev` antes que comprar dominio.  
**Estado:** arquitectura propuesta; transporte y callback deben probarse.

## D-007 — Recompensas administrables
**Decisión:** crear y gestionar recompensas desde KrotoBridge. Vincular por ID único de Kick.  
**Nota:** sujeto a endpoints/scopes que estén disponibles en la API vigente.

## D-008 — Entradas de canje
**Decisión:** las recompensas pueden requerir texto obligatorio o no requerir texto.

## D-009 — Comandos personalizables
**Decisión:** permitir uno o varios comandos por recompensa y plantillas con variables.  
**Criterio:** separar comandos principales de comandos secundarios/notificaciones.

## D-010 — Éxito de canje
**Decisión:** éxito requiere ejecución correcta y resultado positivo, con condiciones específicas configurables.  
**Nota:** no basta con que el comando sea sintácticamente aceptado.

## D-011 — Modos de procesamiento
**Decisión:** sólo dos modos:
1. Automático: KrotoBridge acepta un canje exitoso y rechaza uno fallido.
2. Sin gestión automática: KrotoBridge ejecuta acciones y notifica el resultado, pero no acepta, rechaza ni reembolsa; los moderadores gestionan el canje desde Kick.

**Aclaración:** se eliminó el modo intermedio “manual desde la interfaz del servidor”.

## D-012 — Rechazo y reembolso
**Decisión:** rechazar un canje en Kick devuelve automáticamente los puntos. KrotoBridge sólo debe rechazarlo en modo automático cuando corresponda; no implementar un reembolso duplicado.  
**Consecuencia:** notificar el rechazo y registrar la respuesta de Kick.

## D-013 — Directo y categoría
**Decisión:** el procesamiento requiere canal en vivo y categoría Minecraft o Minecraft: Java Edition.  
**Comportamiento:** pausa y reanudación automáticas en ambos modos.

## D-014 — Pausa en modo sin gestión automática
**Decisión:** la pausa automática no debe tocar el estado de los canjes en Kick cuando está activo el modo sin gestión automática. No aceptar, rechazar ni reembolsar.  
**Comportamiento:** detener/proteger el procesamiento local y notificar el estado; los moderadores gestionan el canje en Kick.

## D-015 — Resultado visible en modo manual
**Decisión:** incluso sin gestión automática de puntos, KrotoBridge debe avisar en Kick cuando una recompensa se ejecuta correctamente. También debe avisar cuando falla, para que los moderadores sepan qué ocurrió.  
**Motivo:** los moderadores necesitan conocer el resultado aunque el canje permanezca pendiente en Kick.

## D-016 — Recuperación tras caída
**Decisión:** un canje válido recibido y persistido antes de la caída del servidor se recupera al reiniciar y se procesa; no se descarta sólo por el reinicio. En automático se acepta/cobra si la ejecución tiene éxito.  
**Salvaguarda:** evitar duplicación; si el resultado de una acción es ambiguo, no repetirla a ciegas.

## D-017 — Comandos de chat iniciales
**Decisión:** incluir `!mc status`, `!mc rewards`, `!mc pause`, `!mc resume`, `!mc lives <jugador>`, `!mc give <jugador> <cantidad>` y `!mc reload`. Permitir administrar/agregar otros desde Minecraft.

## D-018 — Respuestas en Kick
**Decisión:** cada comando de moderador responde en el chat de Kick, idealmente como respuesta al mensaje original.

## D-019 — Permisos Minecraft
**Decisión:** `/kick` e interfaces de administración sólo para OP. El comando no debe aparecer en autocompletado para usuarios normales.  
**Salvaguarda:** validar permisos en el servidor para cada operación, independientemente de la visibilidad.

## D-020 — Permisos Kick
**Decisión:** sólo streamer y moderadores autorizados pueden ejecutar comandos administrativos de chat.

## D-021 — Notificaciones Minecraft
**Decisión:** mensajes personalizables. Por defecto, avisar únicamente recompensas exitosas.

## D-022 — Discord
**Decisión:** webhook opcional. Enviar un registro detallado de acontecimientos. La entrega a Discord es independiente del resultado del canje.

## D-023 — Retención
**Decisión:** logs locales de archivos del juego durante 24 horas. Discord actúa como archivo histórico de larga duración, sujeto a la permanencia del canal/mensajes.

## D-024 — Persistencia
**Decisión propuesta:** SQLite para cola/estados/deduplicación y JSON para configuración.  
**Estado:** propuesta técnica, pendiente de validación de empaquetado en NeoForge/hosting.

## D-025 — Dependencia Hardcore Revive
**Decisión:** KrotoBridge dependerá de Hardcore Revive: Mimic Totems para la primera recompensa de otorgar una vida.  
**Pendiente:** verificar versión exacta, comando y mecanismo fiable de resultado para NeoForge 1.21.1.

## D-026 — Seguridad
**Decisión:** secretos fuera de Git; comandos editables sólo por OP; validar permisos y entradas; no ejecutar texto arbitrario del chat como comando sin autorización.

## D-027 — Notificaciones secundarias
**Decisión:** fallos de Discord u otros anuncios secundarios no invalidan una acción principal ya exitosa. Reintentar notificaciones de forma independiente.

## D-028 — Sin dominio propio
**Decisión:** preferir Cloudflare HTTPS bajo `workers.dev`; no exigir compra de dominio.  
**Pendiente:** validar si el flujo de Kick y el hosting permiten la topología elegida.

## D-029 — Estado del repositorio
**Decisión:** mantener código, documentación y bitácora en `TheNestorHD/KrotoBridgeMC`. Cada hito relevante debe actualizar documentación y bitácora.
