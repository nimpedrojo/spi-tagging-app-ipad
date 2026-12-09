# Riesgos de la transición offline

F1 conserva las capturas guardadas localmente y no reenvía pendientes. El backend legado carece de clave de idempotencia para `POST /api/events` y de referencia remota de evento. Tras pérdida del acuse la app puede conservar una fila en `failed` o `syncing` aunque el servidor haya aplicado la acción. El estado no demuestra ausencia del evento remoto. [Política de entrega](retry-policy.md).

La sesión inicial, los catálogos, el alta, el detalle y el historial todavía dependen de la integración legada. El menú reabre el último activo y el reloj utiliza el ancla de pared de la base. La migración, el núcleo sin red y el cierre duradero corresponden a F2. La proyección local y undo por UUID se validarán en F3. [Backlog](audit/implementation-backlog.md).
