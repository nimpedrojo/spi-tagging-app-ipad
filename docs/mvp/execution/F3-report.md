# F3 · Captura local y validación física

**Estado de la fase: pendiente de validación física completa.** El usuario autorizó únicamente el iPhone. No había un iPad físico disponible para el partido representativo obligatorio. Este informe no cierra F3.

El núcleo se aprobó técnicamente para iniciar F4. Las pruebas físicas pendientes se trasladaron entre F4 y F5 según el [backlog](../../audit/implementation-backlog.md#estado-de-resolución). Los resultados de la ejecución de F3 se conservan a continuación.

## Base y alcance

El árbol inicial estaba limpio en `feature/mvp-local-first`, en el cierre documental de F2 `499dac91ffdd2e6828f62c8e3456f30e0be87b94`. `main` partía de `b827c4a20348d6da61929d122c55b746e5644484`. Entorno local macOS 26.7.3, Xcode 27.2 (27B52), Swift 6.4.2, runtime de simulador iOS 27.2 (24B8117). El iPhone 17 Pro físico ejecutaba iOS 27.2.1, estaba emparejado por USB y tenía Developer Mode habilitado. Se hizo una variante separada `SoccerTag F3`, versión 1.0, build 103, para preservar la instalación habitual. Al principio faltaba un perfil para ese identificador. El aprovisionamiento automático obtuvo un perfil de desarrollo válido.

| Criterio funcional | Implementación y evidencia | Suites |
| --- | --- | --- |
| B06 · Catálogo y borrador | Los 13 tipos se capturan localmente. UUID, equipo, periodo, UTC y tiempo deportivo se fijan en el borrador. El último dato requerido confirma. Cancelar descarta el borrador. Un fallo conserva la intención, y un reintento con el mismo UUID no consume otra secuencia. Evento y checkpoint se guardan juntos. | `LocalTaggingTests` prueba matriz de tipo y zona, reloj, equipo, fallo, reintento y cambio de periodo. `AutonomousMatchUITests` recorre cancelación/captura y recuperación. |
| B06 · Geometría y atribución | `soccertag-12-v1` normaliza contra el terreno real. La selección por celda guarda el centro y su procedencia. La selección de rival se restablece tras el guardado. Se valida equipo en la instantánea, dorsal observado y jugador. | Fixtures de extremos, centro, tipo sin zona, cambio de dirección, visitante/rival, observación general y gol en propia puerta. |
| B07 · Marcador, alineación y vínculos | Proyección de capturas vigentes por secuencia. Reentrada válida, roja identificada, acciones de penalti vinculadas explícitamente y contador sin duplicado. | Pruebas de reentrada, roja, propia puerta, resultado y vínculo de penalti, anulación y reapertura de 240 acciones. |
| B07 · Corrección y anulación | El último vigente se anula por UUID y conserva los datos originales. La edición incrementa revisión y valida toda acción posterior antes del commit. Se pueden enriquecer eventos de un partido cerrado. | Rollback con fallo inyectado de almacenamiento, edición posterior, conflicto de alineación, revisión y lectura posterior de la base. |

F3 no incluye fichero de exportación, sincronización ni finalización del diseño adaptativo de F4. Los cambios de modelo de evento son representaciones de lectura y validación. Las columnas SwiftData de la fase F2 se conservaron. La base legada original permanece separada.

## Procedimiento y evidencias

- La compilación base y la de F3 usan `xcodebuild -project SoccerTagiPad.xcodeproj -scheme SoccerTagiPad -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build`. Las suites de simulador usan ambos destinos explícitos, `-parallel-testing-enabled NO`, `CODE_SIGNING_ALLOWED=NO` y `-resultBundlePath`. La [guía del entorno](../../development/environment.md) documenta los destinos disponibles.
- Para la variante física se parte de `git archive <SHA>` y se modifica únicamente la copia de configuración de firma. La app y los runners tienen identificadores distintos de la instalación habitual. `xcodebuild test` selecciona el iPhone USB, `-allowProvisioningUpdates` y las suites físicas del [protocolo](F3-physical-matrix.md). El sistema HTTP está bloqueado dentro de la app durante el recorrido automatizado. La activación del modo avión fue confirmada por el operador.
- Directorio persistente de evidencias del workspace: `.verification-local/F3/`, excluido de Git. Incluye `baseline.xcresult`, logs de compilación genérica, bundles de simulador y dispositivo por SHA, y `prepare-physical.py` para reproducir la copia firmada. Los archivos marcados `private` incluyen diagnóstico local y se conservan allí. No se transfieren al repositorio.
- Primer pase `494047d`: el motor completo pasó las pruebas de carga, integridad, fallo inyectado y migración. Los recorridos UI revelaron que elegir zonas numeradas podía activar un toque en el propio campo y que la pausa quedaba fuera del primer viewport. El commit `65064a4` separó ambos selectores de zona, levantó los controles de reloj y estabilizó la selección de los controles en XCTest. Las ejecuciones por SHA se conservan para comparar el antes y el después.
- Los recorridos físicos siguientes descubrieron que la confirmación podía quedar fuera del área visible y que pulsar en el centro de una fila de la cronología no abría el editor. `cdfaab1` fijó la confirmación y el último evento en el directo. `2aa8850` convirtió la fila completa en un enlace de navegación al evento. Los fallos anteriores y sus jerarquías de accesibilidad siguen disponibles en el área de evidencias.

## Línea base y resultados de regresión

| Revisión y destino | Resultado observado | Evidencia |
| --- | --- | --- |
| `499dac9` · compilación genérica iOS | Superada | `baseline-ios.log` |
| `499dac9` · iPhone 17 e iPad Air 11 pulgadas (M4), simulados, iOS 27.2 | 34/34 en cada destino, cero fallos y cero omisiones | `baseline.xcresult` y `baseline-sim.log` |
| `2aa8850` · compilación genérica iOS | Superada | `f3-2aa8850-ios.log` |
| `2aa8850` · iPhone 17 e iPad Air 11 pulgadas (M4), simulados, iOS 27.2 | 44/44 en cada destino, cero fallos y cero omisiones | `f3-2aa8850.xcresult` y `f3-2aa8850-sim.log` |
| `2aa8850` · iPhone 17 Pro físico, pruebas de almacenamiento y dominio | 17/17, cero fallos y cero omisiones | `iphone-2aa8850.xcresult` y `iphone-2aa8850.log`. En el mismo intento, los dos recorridos UI registraron errores de lanzamiento o autorización de automatización de Xcode. |
| `2aa8850` · iPhone 17 Pro físico, reintento de interfaz sobre la misma build | 2/2, cero fallos y cero omisiones | `iphone-2aa8850-ui-retry.xcresult` y `iphone-2aa8850-ui-retry.log` |

## Trazabilidad de validación física

Resultados del iPhone 17 Pro, iOS 27.2.1, SoccerTag F3 1.0 (103), Debug por USB. Las pruebas de dominio y el ensayo breve de carga corresponden a `2aa8850`. Los recorridos UI previos se identifican por commit. Para todos los casos, el iPad físico estuvo **bloqueado** por indisponibilidad. El [protocolo físico](F3-physical-matrix.md) define los pasos y el resultado esperado de cada caso.

| ID | Resultado observado en el iPhone | Estado |
| --- | --- | --- |
| P01 | Instalación firmada de la variante autónoma. Los recorridos crearon un almacén sintético distinto por ejecución y arrancaron sin sesión. | Superada |
| P02 | El operador confirmó el modo avión. Se creó y reabrió el partido con el bloqueo HTTP habilitado. | Superada |
| P03 | `cdfaab1` cerró ambos periodos y recuperó el partido cerrado del historial en UI. `LocalCoreTests` comprobó el alta visitante, la pausa y la inversión de orientación en el iPhone. | Superada |
| P04 | El fixture de catálogo guardó los 13 tipos. El fixture de carga guardó 240 eventos en disco y comprobó los UUID y secuencias tras reabrir. | Superada |
| P05 | Atribución, reentrada, roja, edición posterior y anulación por UUID comprobadas por XCTest. El reintento XCUITest de `2aa8850` capturó un gol con zona, anuló otro evento y editó una nota desde la cronología tras cerrar y recuperar el partido. | Superada |
| P06 | El operador inició 1T en la variante aislada, bloqueó y desbloqueó el iPhone y confirmó que el partido seguía visible y el reloj avanzaba. | Superada |
| P07 | Paso a Inicio y vuelta con `press(.home)` y `activate()`. La UI siguió mostrando la anulación anterior en `cdfaab1`. | Superada |
| P08 | El recorrido `cdfaab1` terminó el proceso tras capturar y anular, solicitó recuperación al relanzar y conservó ambos registros. | Superada |
| P09 | El relanzamiento está cubierto por P08. El operador indicó que el iPhone no estaba disponible para reiniciarlo en esta sesión. | No ejecutada |
| P10 | El fixture físico de reloj pasó con salto UTC inyectado. No se modificó Ajustes del teléfono. | No ejecutada con cambio real |
| P11 | El operador abrió y cerró el Centro de control con el selector de zona de un gol abierto. Confirmó que el selector se conservó y pudo guardar un solo gol. | Superada |
| P12 | Comparación de las 240 capturas, proyecciones y registros por secuencia desde un nuevo contexto en disco. | Superada |
| P13 | Migración interrumpida y repetida mediante fixture legada en disco, comparación del original e incidencias tras reabrir. | Superada |
| P14 | `fileWriteOutOfSpace` inyectado en el iPhone comprobó error, atomicidad y reintento sin duplicado. La prueba con disco realmente lleno requiere un dispositivo de laboratorio. | Bloqueada para disco realmente lleno |
| P15 | Operación en modo avión durante el recorrido. Falta alternar la conectividad durante una captura en curso. | No ejecutada |
| P16 | 240 capturas en 0,848 s en total, p95 de escritura de 6,03 ms, sobre store sintético local. Falta una sesión prolongada y medición de latencia al tacto. | No ejecutada como partido prolongado |
| P17 | Batería del 95 % al inicio y al final, cargando por USB, con estado térmico nominal. Falta medir durante un partido y sin USB. | No ejecutada como medición de consumo |
| P18 | Pulsaciones y selección de celda numerada en el iPhone. Faltan VoiceOver y tamaño de texto ampliado en dispositivo. | No ejecutada completa |
| P19 | El partido representativo está previsto para iPad. Solo se dispuso del iPhone. | Bloqueada |

## Resolución y criterios de cierre

- B06 y B07 están implementadas. La compilación genérica y las regresiones de F1 y F2 se verificaron con la suite completa en ambos simuladores. Se superaron las pruebas automatizadas seleccionadas en iPhone físico. Los hallazgos de captura local F06, F07, F08, F09, F10, F15 y F18 reflejan este estado en el [backlog](../../audit/implementation-backlog.md). El reenvío del backend legado sigue suspendido.
- La interfaz de detalle expone los eventos vigentes para edición contextual y conserva las anulaciones en la cronología. El campo mantiene su marco al cambiar de sentido de ataque. La geometría está cubierta por pruebas de extremos y centros de celda. La rotación física, el texto ampliado y VoiceOver siguen por comprobar. El coste medido corresponde al guardado local, incluyendo la proyección, y a datos sintéticos. Falta medir la latencia táctil y el coste durante un partido en iPad.
- Los cambios de aplicación y pruebas se publicaron hasta `2aa8850` en `origin/feature/mvp-local-first`. La revisión de aplicación es la misma que pasó la compilación genérica, las suites de simulador y las comprobaciones físicas automatizadas. La documentación registra la ejecución en la misma rama.
- Quedan pendientes las pruebas de la matriz marcadas como bloqueadas o no ejecutadas, incluidas las comprobaciones manuales del iPhone y el partido completo de iPad físico. El resultado actual permite auditar la implementación. El cierre de F3 y el inicio de F4 siguen sujetos a completar el criterio físico y a la aprobación del usuario.
