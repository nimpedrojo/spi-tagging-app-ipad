# F1 · Protección de datos en SoccerTag iOS

F1 completa B01 y B02 del [backlog](../../audit/implementation-backlog.md). Los tres P0 quedan cerrados para el alcance de transición. El siguiente paso depende de la aprobación expresa de F2.

## Repositorio y entorno

- Inicio en `mvp-1.0-f0-docs`, `HEAD` `b827c4a20348d6da61929d122c55b746e5644484`, un worktree y los siete Markdown de F0 pendientes. Se preservaron en `feature/mvp-local-first`. `0f1a496` registra F0 y `858d6da` incorpora las reglas de repositorio y la guía de entorno. `main` conserva la base auditada.
- macOS 26.7.3 (25G342) Apple Silicon, Xcode 27.2 (27B52) con el directorio activo de Xcode completo, Swift 6.4.2 y SDK iOS/iOS Simulator 27.2. El scheme compartido `SoccerTagiPad` incluye `SoccerTagiPadTests`. Había 579 GiB libres antes de instalar.
- CoreSimulator empezó sin runtimes. `xcodebuild -downloadPlatform iOS -buildVersion 27.2 -architectureVariant arm64` instaló iOS 27.2 (24B8117). Reutilizamos los iPhone 17 e iPad Air 11-inch (M4) que se crearon con el runtime. No fue necesaria interacción gráfica. La configuración de GitHub Actions conserva su destino histórico de iOS 18.6. Su adaptación corresponde a F5.
- `git ls-remote` por SSH recibió `Permission denied (publickey)`. La consulta por HTTPS confirmó el SHA de `main` y que no existía la rama remota. `git push --dry-run` por HTTPS falló porque no hay credenciales de escritura disponibles. La rama queda en el repositorio local.

## Cambios y aceptación

| Hallazgo o criterio | Resultado y cobertura |
| --- | --- |
| **F01 / B02. Salida, logout y eventos de otros partidos** | **Cumplido.** «Salir y conservar» detiene el refresco visual y vuelve al menú con partido y reloj guardados. Logout afecta solo a sesión. Un alta ya no limpia otras filas de partido. Las pruebas ejercitan volver a directo y reapertura de SwiftData en disco. En dos IDs se conservaron ocho filas, con UUID, estado, contenido, fecha y referencias. |
| **F02 / B01. Apertura no destructiva** | **Cumplido.** Fallar al abrir muestra una pantalla de recuperación con reintento. Un archivo de cabecera inválida o auxiliares huérfanos se detectan antes de abrir SwiftData. Antes de abrir un store SQLite existente se copia el store y sus auxiliares disponibles, sin escritores de la app. Si SwiftData falla y un archivo existente cambió, se repone atómicamente a partir de la copia. Si no puede restaurarse, se conserva la copia y se indica su carpeta. Las pruebas comparan archivos byte a byte, incluido un fallo real de `ModelContainer` que antes modificaba `-shm`. |
| **F03 / B01. Errores, rollback y confirmación durable** | **Cumplido.** Lecturas y escrituras lanzan errores. El contexto de escritura tiene autosave deshabilitado. Tras fallo revierte y se descarta para evitar modelos cacheados. UI usa instantáneas de partido y sesión. Las pruebas fuerzan fallos de lectura, alta de evento, estado de envío, reloj y logout. Comprueban el estado mostrado y los datos reabiertos. |
| **B02. Sin reenvío de la cola y reintento local sin duplicado** | **Cumplido.** La app no reenvía pendientes al arrancar, abrir directo o volver a primer plano. Una nueva confirmación conserva un intento inicial de entrega al legado, solo tras commit local. Un `ok: false` o timeout conserva el evento sin confirmación. Si falla el guardado local, el borrador conserva UUID, instante y payload y el reintento no duplica filas ni POST. Si el primer POST llega al servidor pero falta acuse o falla guardar su estado, el evento no se reenvía. Dos intenciones distintas pueden guardar el mismo payload. |
| **B01. Alta y recuperación de la sesión** | **Cumplido para F1.** Navegación tras guardar. Si el servidor creó el partido pero falla la escritura local, la vista permite reintentar el mismo ID remoto mientras el borrador se conserve. Los servicios HTTP existentes pasan su suite de regresión con dobles. |

## Comandos y resultados

Los comandos reproducibles, incluidos `xcodebuild -showdestinations`, `xcrun simctl list`, `xcodebuild build` y `xcodebuild test`, están en la [guía de entorno](../../development/environment.md). Se usó `CODE_SIGNING_ALLOWED=NO`, rutas temporales y selección explícita de los simuladores. Se verificaron los recuentos con `xcrun xcresulttool get test-results summary`.

| Destino | Línea base `b827c4a` | F1 final |
| --- | --- | --- |
| iOS genérico, Debug sin firma | Build superado | Build superado |
| iPhone 17, iOS 27.2 | 16/16, 0 fallos | 25/25, 0 fallos, 0 omitidas |
| iPad Air 11-inch (M4), iOS 27.2 | 16/16, 0 fallos | 25/25, 0 fallos, 0 omitidas |

La línea base no tuvo fallos de XCTest. El primer pase de F1 detectó que un archivo inexistente podía generar `NSCocoaErrorDomain Code=4`, impidiendo crear un store limpio. Las pruebas posteriores detectaron que un objeto SwiftData podía conservar cambios visibles después de rollback y que un fallo de apertura podía modificar SHM. Se corrigieron los tres comportamientos en código y se repitió la suite completa en ambos simuladores. El log de compilación conserva los avisos de headermaps del proyecto y de extracción de AppIntents. No se hicieron peticiones a producción ni se firmó o instaló nada en dispositivos físicos.

Evidencia local de esta sesión en `/private/tmp/soccertag-f1/` con `baseline-ios.log`, `baseline-sim.xcresult`, `f1-integrity-ios.log` y `f1-integrity.xcresult`. Los bundles y datos de prueba quedan fuera de Git.

## Límites y paso a F2

- Las pruebas validan SwiftData sobre almacenamiento temporal, coordinadores y transporte simulado. No hubo prueba GUI de navegación o VoiceOver ni ejecución en dispositivo físico. Quedan para F4/F5 y requieren autorización para hardware personal.
- La copia de protección de apertura requiere espacio para conservar una copia de store y auxiliares en el mismo volumen. La verificación usó stores sintéticos. La migración de stores legados y la recuperación tras corte durante una migración corresponden a F2.
- La aplicación de transición conserva login, alta, catálogos y lecturas remotas. Un acuse de servidor perdido sigue siendo ambiguo. El flujo no resuelve la reconciliación remota y solo ofrece el último activo en el menú. El cierre durable y el reloj monotónico están pendientes de F2. La captura y proyecciones canónicas quedan para F3.
- Con B01 y B02 comprobados y F01–F03 cerrados, F2 puede comenzar cuando se apruebe expresamente. La publicación de la rama requiere acceso de escritura a GitHub.
