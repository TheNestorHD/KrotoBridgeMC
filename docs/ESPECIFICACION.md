# KrotoBridge — Especificación funcional

**Versión del documento:** 1.0  
**Estado:** requisitos acordados; detalles técnicos sujetos a validación.

## 1. Plataforma y alcance

- Minecraft **1.21.1**.
- Loader **NeoForge**.
- Mod de lado servidor: los clientes no deberán instalar KrotoBridge.
- Canal de Kick fijo: canal de Eskro.
- Identidad de Kick: una única cuenta, la de Eskro. Todas las operaciones de Kick se ejecutarán como esa identidad, tanto si se utiliza la cuenta directamente como si Kick permite configurar un bot vinculado a ella.
- Dependencia funcional: **Hardcore Revive: Mimic Totems**.
- Uso inicial privado para el servidor de la comunidad.

La dependencia Hardcore Revive puede tener sus propios requisitos de instalación en cliente y servidor; “solo servidor” se refiere a KrotoBridge.

## 2. Autorización y conexión

- La autorización se inicia desde el servidor mediante `/kick auth`.
- El servidor genera un enlace de autorización que el operador abre en su navegador.
- El navegador debe utilizar la sesión de Kick de Eskro.
- Se reutilizará la cuenta de Cloudflare de Eskro para el componente público HTTPS, si las pruebas confirman que es necesario y viable.
- Los tokens y secretos se almacenan únicamente en el servidor y nunca se incluyen en Git.
- Debe existir una pantalla/diagnóstico que muestre el estado de autenticación sin revelar tokens.

## 3. Recompensas de Kick

Las recompensas se podrán crear, consultar, editar, activar/desactivar y eliminar desde la interfaz del mod, siempre que la API y los permisos de Kick lo permitan.

Cada recompensa se vinculará por su **ID único de Kick**, no solamente por el nombre.

Campos configurables previstos:

- ID de Kick (asignado al crear o seleccionado al vincular).
- Nombre y descripción.
- Coste en puntos.
- Estado habilitado.
- Si exige texto de entrada y si ese texto es obligatorio.
- Uno o varios comandos principales.
- Uno o varios comandos secundarios/de notificación.
- Condiciones de éxito.
- Mensajes configurables para Minecraft, Kick y Discord.
- Modo de procesamiento global o, si el diseño final lo permite, por recompensa.

El editor debe permitir recompensas con texto obligatorio y recompensas sin texto.

## 4. Modos de procesamiento

Sólo existen dos modos:

### 4.1 Automático

- El mod recibe y procesa el canje.
- Ejecuta las acciones configuradas.
- Si la condición de éxito se cumple, acepta/completa el canje.
- Si la ejecución falla o la condición no se cumple, rechaza el canje.
- **Kick devuelve automáticamente los puntos cuando el canje es rechazado**; el mod no debe intentar realizar una segunda devolución independiente.
- Se informa el resultado a los canales de notificación configurados.

### 4.2 Sin gestión automática de puntos (gestión manual desde Kick)

- El mod recibe y procesa el canje cuando el sistema está activo.
- Ejecuta las acciones configuradas.
- Nunca acepta, rechaza ni reembolsa el canje desde la API.
- Los moderadores gestionan el estado del canje manualmente desde Kick.
- Si las acciones se completan correctamente, el mod **debe anunciar el éxito** para que el streamer y los moderadores sepan que la recompensa se ejecutó.
- Si falla, debe anunciar el fallo y dejar el canje intacto en Kick.
- El mod no debe interpretar “manual” como “no ejecutar”: las acciones sí se ejecutan.

## 5. Estado del directo y pausa automática

El procesamiento se habilita únicamente cuando se cumplen ambas condiciones:

1. El canal está en vivo.
2. La categoría es exactamente una de las categorías permitidas: **Minecraft** o **Minecraft: Java Edition**.

Si una condición deja de cumplirse, KrotoBridge pausa automáticamente el procesamiento. Cuando ambas vuelven a cumplirse, lo reanuda automáticamente.

La pausa/reanudación automática se aplica **en ambos modos**. La diferencia es qué ocurre con el estado de los canjes en Kick:

- En modo automático, los canjes pendientes que el sistema decida cancelar por la pausa se rechazan; Kick devuelve sus puntos. Se registra y notifica la operación.
- En modo sin gestión automática, la pausa no debe aceptar, rechazar ni reembolsar canjes. Los canjes permanecen bajo control manual en Kick.
- Los eventos recibidos y persistidos durante una interrupción del servidor no se deben perder. Si el servidor se cae mientras el canal está en vivo y hay un canje válido ya recibido, se recuperará al reiniciar y se procesará; en modo automático se completará/cobrará si la ejecución tiene éxito. La recuperación no debe duplicar acciones.
- El sistema debe distinguir un evento válido recibido antes de la caída de un canje nuevo ocurrido mientras el procesamiento estaba pausado o el servidor estaba desconectado. La política exacta para eventos no observados durante la desconexión se validará contra la capacidad real de recuperación que ofrezca Kick.

## 6. Comandos de chat de Kick

Comandos iniciales propuestos:

- `!mc status`: estado de conexión y procesamiento.
- `!mc rewards`: recompensas disponibles.
- `!mc pause`: pausa administrativa.
- `!mc resume`: reanudación administrativa, sin saltarse las condiciones automáticas del directo.
- `!mc lives <jugador>`: consultar vidas.
- `!mc give <jugador> <cantidad>`: otorgar vidas.
- `!mc reload`: recargar configuración.

Se podrán crear, editar, habilitar y eliminar comandos desde Minecraft.

- Los comandos sólo podrán ejecutarlos el streamer y moderadores autorizados del canal.
- Cada comando tendrá una respuesta en el chat de Kick.
- La respuesta debe ser una contestación al mensaje original del moderador si la API utilizada soporta respuesta por ID de mensaje.
- Los comandos personalizados usarán plantillas y variables documentadas.
- Los permisos se comprobarán con los datos de identidad/rol que proporcione Kick; no se confiará en el texto del nombre o en insignias no verificadas.

## 7. Comandos de recompensa

Se podrán asociar varios comandos a una recompensa. Plantillas previstas:

- `{player}`: jugador de Minecraft indicado en el texto del canje.
- `{username}`: usuario de Kick.
- `{displayname}`: nombre visible de Kick.
- `{reward}`: nombre de recompensa.
- `{amount}`: cantidad asociada, si aplica.

La lista final de variables se documentará junto al motor de plantillas.

Los comandos se ejecutarán con permisos controlados desde el servidor. La interfaz de administración estará restringida a operadores.

### Éxito

Una recompensa se considera exitosa cuando el comando principal se ejecuta correctamente y devuelve un resultado positivo, o cuando se cumple la condición personalizada definida para esa recompensa.

Se podrán configurar condiciones específicas o desactivar completamente la gestión automática de puntos (modo manual desde Kick).

Los comandos secundarios de anuncio y las notificaciones no deben invalidar una acción principal ya exitosa. Si Discord falla, por ejemplo, el canje no se revierte: la notificación se reintenta por separado.

## 8. Hardcore Revive

La primera recompensa prevista es “Dar una vida”, mediante el comando/API real que ofrezca la versión instalada de Hardcore Revive.

Antes de implementar se verificará:
- ID y versión exactos de la dependencia para NeoForge 1.21.1.
- Sintaxis real del comando.
- Permisos requeridos.
- Cómo detectar de forma fiable que se añadió la vida.
- Comportamiento para jugador inexistente, desconectado, muerto o en el máximo de vidas.

No se debe asumir que el comando tiene éxito sólo porque el dispatcher no lanzó una excepción. La comprobación debe basarse en el resultado real o en una condición adicional verificable.

## 9. Notificaciones

### Minecraft
- Anuncios configurables.
- Por defecto, anunciar recompensas exitosas solamente.
- Mensajes de error/pausa configurables.
- Mensajes enviados desde el servidor.

### Kick
- Mensajes configurables.
- Respuestas a comandos de moderador enlazadas al mensaje original cuando sea posible.
- Aviso del resultado del canje incluso en modo manual.

### Discord
- Webhook opcional y configurable.
- Se registran eventos y resultados con detalle.
- Fallos de Discord se reintentan de forma independiente y no cambian el resultado de la recompensa.

## 10. Registros

- Registros locales dentro de los archivos del juego: retención máxima prevista de **24 horas**.
- Discord: archivo histórico remoto permanente, mientras los mensajes/canal no sean eliminados.
- Datos previstos: fecha/hora, usuario e ID de Kick, jugador de Minecraft, ID/nombre de recompensa, ID del canje, coste, comandos ejecutados, resultado por comando, resultado final, motivo de fallo y estado de la operación en Kick.
- Nunca registrar tokens, códigos OAuth ni secretos.

## 11. Interfaz y permisos de Minecraft

- Comando de entrada: `/kick`.
- Sólo operadores (OP) pueden ejecutarlo.
- No debe aparecer en el autocompletado de usuarios normales.
- Toda acción y subcomando debe volver a validar permisos en el servidor.
- Interfaces construidas con componentes vanilla (menús/inventarios y pantallas compatibles con la arquitectura server-side).
- Los cambios se aplican inmediatamente cuando sea seguro y se guardan automáticamente.

Secciones previstas:
- Estado de Kick/directo.
- Autenticación.
- Recompensas.
- Comandos de chat.
- Notificaciones.
- Configuración general.
- Historial de actividad.
- Diagnóstico.

## 12. Persistencia y recuperación

- SQLite para cola de canjes, estados transaccionales e historial operativo.
- JSON para configuración editable y legible.
- Los IDs de eventos/canjes deben ser únicos.
- Los estados deben persistirse antes de ejecutar efectos externos.
- Se debe diseñar la recuperación para evitar duplicaciones. No se afirmará “exactamente una vez” si la API de Minecraft o Kick no ofrece idempotencia transaccional; las operaciones ambiguas deben detectarse y ponerse en estado de revisión, en lugar de repetirse a ciegas.

Estados internos iniciales propuestos: RECEIVED, VALIDATING, QUEUED, EXECUTING, EXECUTED, ACKNOWLEDGING, COMPLETED, REJECTED, PAUSED, RETRY_PENDING, FAILED y NEEDS_REVIEW.

## 13. Criterios de aceptación

- KrotoBridge carga en NeoForge 1.21.1 en entorno dedicado.
- Un cliente vanilla sin KrotoBridge puede conectarse.
- Usuario no OP no puede descubrir/ejecutar `/kick` ni abrir interfaces administrativas.
- Autorización OAuth se completa con la cuenta de Eskro sin copiar secretos al repositorio.
- La detección de directo/categoría activa y pausa el procesamiento correctamente.
- Un canje exitoso ejecuta la acción una sola vez y anuncia el éxito en ambos modos.
- En automático, el éxito acepta el canje y el fallo lo rechaza (Kick reembolsa).
- En modo manual, KrotoBridge no modifica el estado del canje.
- Las pausas automáticas operan en ambos modos sin alterar canjes en modo manual.
- Los comandos de moderador se restringen por rol y responden al mensaje original cuando sea compatible.
- Discord es opcional y sus fallos no cambian el resultado de un canje.
- La cola sobrevive a reinicios y no duplica efectos conocidos.
