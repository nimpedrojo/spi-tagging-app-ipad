# Matriz de validación · SoccerTag MVP 1.0

Usar esta matriz con el [informe F5](execution/F5-report.md) y el [protocolo de piloto](pilot-checklist.md). La prueba de dos periodos con reloj inyectado, un recorrido automatizado en dispositivo y un partido prolongado real son evidencias distintas. Los resultados históricos se conservan en [F3](execution/F3-report.md) y [F4](execution/F4-report.md).

## B10 y contrato

| Ref. | Criterio y resultado esperado | Resultado observado y estado | Evidencia verificable |
| --- | --- | --- | --- |
| B10.1 | Arranque aislado con bloqueo HTTP, configuración, alta visitante, reloj, 13 tipos, toque y celda, rival y vuelta a propio | **Superada.** El flujo de iPhone simulado confirmó las 13 clases y reentrada con 14 registros y marcador 0–1. | `MVPMatchUITests`, `AutonomousMatchUITests`, `LocalTaggingTests` |
| B10.2 | Sustitución y reentrada, expulsión, descanso, inversión, vinculación, rectificación y anulación coherentes | **Superada.** La roja excluyó al jugador, el penalti vinculado conservó un gol y el evento rectificado mantuvo su secuencia. | `MVPMatchUITests`, `MVPValidationTests`, `LocalInteroperabilityTests` |
| B10.3 | Cierre forzado y relanzamiento, historial y estado confirmado de reloj, marcador y registros | **Superada.** El relanzamiento solicitó recuperar el reloj y conservó el marcador en directo e Historial. | `MVPMatchUITests`, `AutonomousMatchUITests`, `LocalCoreTests` |
| B10.4 | Guardado local en Archivos, lectura externa y comparación con el store reabierto y marcador UI | **Superada en ambos simuladores.** Cada fichero coincidió con su store reabierto en 14 eventos, revisión 27 y marcador 0–1. Guardado en iPad físico pendiente. | `MVPMatchUITests`, `compare-soccertag-store.py`, directorio de evidencia del informe |
| B10.5 | Esquema estricto para campos v1, extensiones compatibles y comprobación semántica entre registros | **Superada.** Se validaron el ejemplo de auditoría, F4 y la exportación representativa de F5. | [Esquema](../contracts/soccertag-v1.schema.json), `validate-soccertag-export.py` |
| B10.6 | Partido sintético distribuido, 2 × 30 minutos y proyección verificable obtenidos con el motor real | **Superada.** 96 eventos, periodos exactos, orientación derecha e izquierda, marcador 1–2 y 45 filas en la proyección legada. | [Canónico](execution/F5-fixtures/representative.soccertag-v1.json), [legado](execution/F5-fixtures/representative.soccertag-legacy.json), [pérdidas](execution/F5-fixtures/legacy-losses.txt) |
| B10.7 | Errores de guardado y exportación con rollback, migración interrumpida, cambio UTC y preservación de disco | **Superada con fallos inyectados.** Se conservaron revisión y registros confirmados y se repitió la migración sin duplicados. | `PersistenceIntegrityTests`, `LegacyMigrationTests`, `LocalCoreTests`, `LocalTaggingTests`, `LocalInteroperabilityTests` |
| B10.8 | Cargas de 250, 500 y 1.000 con latencias, reapertura, exportación y tamaño del almacén | **Superada.** Las tres cargas produjeron archivos verificables en ambos simuladores y el iPad físico. A 1.000 eventos el p95 físico fue 56,36 ms. | `MVPValidationTests/testEventVolumeMeasurements`, tabla de mediciones del informe |
| B10.9 | Rotación, texto ampliado y áreas táctiles muestreadas, plantillas llena y vacía, nombres largos y selectores | **Superada en los recorridos simulados.** VoiceOver manual y accesibilidad física siguen pendientes. | `InteroperabilityUITests`, `AutonomousMatchUITests`, `MVPMatchUITests` |
| B10.10 | Release con deployment iOS 17.0, regresión por destino y GitHub Actions real | **Release superada en compilación.** Ejecución en el mínimo 17.0 bloqueada por falta de runtime. Los resultados desglosados de XCTest y Actions figuran en el informe. | [Resultados F5](execution/F5-report.md#resultados-reproducibles) |

## Casos físicos trasladados

| Ref. | Qué se verifica | Resultado observado y estado |
| --- | --- | --- |
| P01–P03 | Instalación aislada, avión real, alta visitante y periodos | **Superadas en iPad físico.** Variante de pruebas desde store sintético limpio, avión confirmado por el operador, cierre tras 2T e Historial con marcador 0–1. |
| P04–P05 | Catálogo, zona, atribución, anulación, rectificación y reentrada | **Superadas en iPad físico.** Recorrido de los 13 tipos y reentrada, más tres cargas sintéticas con máximo de 1.000 eventos. |
| P06 | Bloqueo y desbloqueo con reloj activo | **Superada en iPhone F3.** Caso iPad F5 no ejecutado. |
| P07–P08 | Segundo plano y terminación forzada | **Superadas en iPad físico.** Inicio y regreso, terminación y relanzamiento con confirmación de recuperación. |
| P09 | Reinicio con partido abierto | **No ejecutada.** El reinicio autorizado preparó el Modo de desarrollador antes del partido. |
| P10 | Cambio real de hora del sistema | **No ejecutada.** El cambio UTC inyectado sí superó el caso automatizado. |
| P11 | Interrupción del sistema con un borrador | **Superada en iPhone F3** con el Centro de control. Caso iPad F5 no ejecutado. |
| P12 | Reapertura, integridad referencial y marcador | **Superada en iPad físico.** Se reabrieron las cargas de hasta 1.000 registros y se verificó la exportación del partido sintético de 96. |
| P13 | Migración interrumpida de una copia legada | **Superada en simuladores** con fixtures sintéticas y preservación del store original. |
| P14 | Disco lleno | **Superada con fallo inyectado.** Condición real bloqueada por falta de un dispositivo de laboratorio autorizado para llenarlo. |
| P15 | Pérdida y retorno reales de conectividad durante captura | **No ejecutada.** El iPad permaneció en modo avión durante el recorrido. |
| P16 | Rendimiento y latencia táctil durante partido prolongado | **No ejecutada.** Se midieron latencias de repositorio con carga física y simulada. |
| P17 | Batería y temperatura durante un partido | **No ejecutada.** La telemetría breve con USB registra condiciones y carece de un intervalo de descarga. |
| P18 | VoiceOver y usabilidad táctil física | **No ejecutada.** Toque y celda comprobados en iPad físico, jerarquía accesible y texto ampliado en simulador. |
| P19 | Partido representativo con dos periodos completos en el iPad físico | **No ejecutada.** La secuencia de UI y el partido con reloj inyectado tienen evidencias separadas. Queda el recorrido del [protocolo de piloto](pilot-checklist.md). |
