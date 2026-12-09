# Entrega de eventos durante F1

F1 suspende el reenvío de la cola legada al abrir la app o volver a primer plano. Se conservan las filas y su estado original, incluidos `pending`, `syncing`, `synced` y `failed`.

- Una nueva confirmación de captura guarda el payload y reserva un único intento de envío en la misma escritura local, con estado `syncing`. `clientEventId` conserva el UUID local de la intención. El DTO legado sigue sin enviar esa clave al backend.
- Si falla el guardado local, el POST no se ejecuta. «Reintentar» conserva el UUID, la selección y el instante. Un UUID ya guardado no se vuelve a enviar.
- Si el servidor devuelve un acuse válido con `ok: true`, se guarda `synced`. Ante rechazo o respuesta ambigua se conserva el evento en `failed` si el estado se puede guardar. Si falla la escritura del estado de entrega, permanece `syncing` y la app distingue la captura guardada de ese fallo.
- La recuperación futura debe preservar y reconciliar la procedencia de la cola. Las funciones locales de F2 y F3 no dependen de la entrega legada.

Véanse [hallazgos de la base auditada](audit/findings.md) y [resultado de F1](mvp/execution/F1-report.md).
