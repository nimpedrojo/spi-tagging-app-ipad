# F2 · Núcleo autónomo local

## Repositorio y entorno

- Inicio limpio en `feature/mvp-local-first` sobre `b5fa05d` con F0 y F1 incorporadas y un único worktree. `main` seguía en `b827c4a`.
- macOS 26.7.3, Xcode 27.2 (27B52), Swift 6.4.2 y SDK iOS/iOS Simulator 27.2. Se reutilizó el runtime iOS 27.2 (24B8117) y los destinos iPhone 17 e iPad Air 11-inch (M4) de F1. Los comandos están en la [guía del entorno](../../development/environment.md).
- El agente SSH no tenía identidades cargadas, la configuración SSH disponible no autenticaba en GitHub y `osxkeychain` no devolvía credenciales HTTPS. Con autorización, instalé GitHub CLI 2.106.1 y el usuario completó el inicio de sesión interactivo. `gh repo view` confirmó permisos de escritura y el ensayo de publicación por HTTPS confirmó el acceso. El helper de GitHub CLI se aplica solo al comando HTTPS de esta rama. La URL configurada de `origin` no se modificó.

## Cambios y aceptación

| Historia | Implementación | Evidencia |
| --- | --- | --- |
| B03 · Modelos y repositorio | Store SwiftData local separado, partidos y eventos con UUID, revisión y vínculo por UUID de partido. La configuración, el partido y los datos de recuperación se guardan por operaciones serializadas, con rollback y proyecciones de valor. | Reapertura en disco con el mismo UUID, plantilla congelada y relación entre partido y evento. Se fuerza un fallo al cerrar con un evento persistido y se comprueba estado, contenido y revisión confirmados. |
| B03 · Migración | Copia de trabajo de la base legada y sus auxiliares, verificada antes de abrir. Importación de plantilla válida con los UUID existentes. Incidencias para activos, eventos asociados, huérfanos, payloads inválidos y almacenes ilegibles. El marcador de migración se guarda con todas las incidencias. | Fixture de SwiftData con un WAL real, un partido visitante y cinco eventos que cubren los cuatro estados. Se simulan una copia interrumpida y un fallo durante el commit. Repetir y reabrir mantiene los mismos IDs, payloads y referencias. Se comparan los bytes originales. Un store y una plantilla ilegibles no impiden crear un nuevo partido. |
| B04 · Arranque y alta | Inicio sin login y sin clientes HTTP en la composición autónoma. Creación local o visitante, equipos y plantilla congelados, único abierto, menú de recuperación e historial local de cerrados. Catálogo v1 de trece tipos y geometría de doce zonas. | Recorrido de interfaz desde un store nuevo con HTTP bloqueado. Pruebas en disco con nombres que contienen ` vs `, dorsal `09`, edición con el mismo UUID, validación de dorsales y dos solicitudes concurrentes. |
| B05 · Reloj, periodos y orientación | Preparación, marcha, pausa, descanso y cierre. `ContinuousClock` durante la ejecución, checkpoint en transiciones y segundo plano, decisión explícita al relanzar y cierre atómico. La dirección del segundo periodo invierte la orientación efectiva del primero y admite corrección documentada. | Reloj inyectado con saltos UTC, pausa, suspensión simulada, relanzamiento, corrección manual, suelo de eventos confirmados, descanso y acumulado de 2T. El recorrido UI termina el proceso con el reloj iniciado, recupera el tiempo confirmado, termina 2T y comprueba el historial tras otro arranque. |

## Decisiones y límites

- Los `StoredActiveMatch` de la base carecen de orientación, alineación congelada y límites de periodos fiables. Las filas de evento de la cola carecen de parte de ese contexto. Los datos se conservan para inspección en «Recuperación legada» y en su almacén original. No se fabrican partidos canónicos ni se reconcilian confirmaciones remotas a partir de la cola.
- La migración usa una única copia de trabajo que descarta tras cada intento. Se reaprovecha la protección de apertura de F1 en el store local. La copia de protección sigue requiriendo espacio para el store y sus auxiliares. Las copias cuyo fallo de restauración exige soporte se conservan.
- Al relanzar con el reloj activo, la app presenta el valor confirmado. No calcula una estimación de continuidad con UTC. Durante el mismo proceso, los cambios de hora del sistema no alteran el reloj deportivo.
- El bloqueo HTTP del recorrido UI es del proceso de la app en Debug Simulator. Las pruebas no dependen de la interfaz del modo avión del sistema. Quedan fuera las pruebas físicas, la accesibilidad de la interfaz definitiva, la captura y corrección de eventos de F3 y la exportación de F4.

## Comandos y resultados

`xcodebuild -project SoccerTagiPad.xcodeproj -scheme SoccerTagiPad` se ejecutó con el destino `generic/platform=iOS` y `CODE_SIGNING_ALLOWED=NO build`. Para la suite se seleccionaron los dos simuladores por ID con `-parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test`, un `-derivedDataPath` temporal y `-resultBundlePath`. Los recuentos se verificaron con `xcrun xcresulttool get test-results summary`.

| Destino | Línea base `b5fa05d` | F2 final |
| --- | --- | --- |
| Build genérico iOS sin firma | Superado | Superado |
| iPhone 17, iOS 27.2 | 25/25 | 34/34, 0 fallos, 0 omitidas |
| iPad Air 11-inch (M4), iOS 27.2 | 25/25 | 34/34, 0 fallos, 0 omitidas |

Por destino, F2 ejecutó 25 pruebas de regresión de F1, ocho nuevas de lógica, reloj y persistencia y un recorrido SwiftUI. El primer fixture detectó que el cierre asíncrono de la conexión que había sembrado el almacén podía truncar su WAL antes de la comparación. La prueba final conserva esa conexión inactiva para comparar el original mientras se abre y migra la copia. Los primeros recorridos UI también detectaron que el esquema no definía `DEBUG` y no activaba el aislamiento del almacén de prueba. Se configuró la condición, se identificó el control de reanudación y se repitió la suite completa en ambos destinos. No se hicieron peticiones a producción ni se usaron dispositivos físicos.

Evidencia local en `/private/tmp/soccertag-f2/` con `baseline-ios.log`, `baseline.xcresult`, `f2-final-ios.log` y `f2-final.xcresult`. Los bundles y datos de prueba quedan fuera de Git.

## Hallazgos y publicación

B03, B04 y B05 cumplen sus criterios de F2. F01–F03 mantienen su estado de resueltos con la regresión intacta. F04, F05 y F16 quedan resueltos en el flujo local. F11 y F12 quedan resueltos para reloj, recuperación y alta, con la captura y la atribución de eventos pendientes de F3. F13 avanza con la lectura de cerrados y la recuperación legada. El export completo queda pendiente de F4. [Backlog actualizado](../../audit/implementation-backlog.md).

El commit de implementación y pruebas `fe7e5de` se publicó en `origin/feature/mvp-local-first`. El cierre documental se incorpora en la misma rama. `main` conserva la base auditada. F2 termina aquí y F3 requiere aprobación expresa.
