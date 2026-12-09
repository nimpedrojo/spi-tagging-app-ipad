# Recuperación del partido activo

La aplicación presenta el partido abierto local en Inicio. En preparación, pausa y descanso conserva el estado exacto guardado. Un reloj que quedó en marcha al terminar el proceso se detiene para recuperación. El operador puede conservar el último acumulado confirmado o corregirlo hacia delante antes de reanudar. Las horas UTC se guardan como evidencia y el avance durante la ejecución usa `ContinuousClock`.

Un fallo de apertura conserva los archivos existentes y muestra una opción de reintento. Los datos legados recuperables aparecen en «Recuperación legada». Un partido cerrado sigue en «Partidos finalizados».

[Política de almacenes y checkpoints](local-core.md) · [Informe de protección de F1](mvp/execution/F1-report.md).
