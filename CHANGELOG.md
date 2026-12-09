# Registro de cambios

## SoccerTag MVP 1.0 · build 1

### Operación local

- Inicio sin cuenta, plantilla propia con UUID y dorsales de texto, partidos como local o visitante, historial durable y recuperación tras relanzar.
- Reloj monotónico de dos periodos, pausa, confirmación de recuperación e inversión de la dirección en 2T.
- Trece tipos de captura, campo de doce zonas, marcador y alineación, sustituciones con reentrada, tarjetas, vínculo explícito de penalti y anulación por UUID.
- Rectificación atómica con trazabilidad de tipo, equipo, zona y participantes. Las correcciones preservan identidad, instante y secuencia.

### Interoperabilidad y validación

- JSON canónico v1, esquema formal, Archivos y Compartir. Proyección legada con avisos de pérdida para las equivalencias verificadas.
- Tablero adaptado a iPad e iPhone y celdas numeradas para una alternativa accesible al toque espacial.
- Pruebas de persistencia, recuperación, migración, guardado en Archivos y cargas de hasta 1.000 eventos. Caso de prueba de dos periodos de 30 minutos con el motor real y reloj inyectado.
- Nombre de instalación SoccerTag y pantalla de lanzamiento generada en el paquete. CI elige simuladores disponibles por familia en Xcode 27.

Consultar el [informe F5](docs/mvp/execution/F5-report.md) para el estado de piloto y las comprobaciones físicas pendientes.
