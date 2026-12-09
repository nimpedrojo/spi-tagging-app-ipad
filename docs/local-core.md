# Núcleo local de SoccerTag

La aplicación arranca en el menú local. `AppDependencies` compone SwiftData, migración y `LocalMatchStore`, sin crear clientes HTTP. Conserva los servicios legados en el proyecto para verificar sus contratos y la regresión de F1. Puede abrirse, preparar un partido, reanudarlo y cerrarlo con red no disponible.

## Almacenes y recuperación

- `Application Support/SoccerTagiPad/SoccerTagLocal.store` contiene los partidos, la configuración, las filas de evento y las incidencias de recuperación. El repositorio serializa las mutaciones en el actor principal. Reutiliza el contexto SwiftData sin autosave, el rollback de F1 y las instantáneas de valor para presentar solo escrituras confirmadas.
- `LocalMatch` mantiene el UUID, un índice de cierre y una instantánea con versión de catálogo y geometría, equipos, plantilla, revisión, periodo y reloj. `LocalEvent` conserva su propio UUID y el UUID del partido, secuencia, revisión, datos de captura y campos canónicos. El tablero de F3 crea un borrador con UUID y tiempos fijos por intención. La confirmación guarda el evento, el checkpoint y la revisión en una sola transacción.
- Antes de leer `SoccerTag.store` se hace una copia aislada de la base y los auxiliares disponibles, se comparan los bytes y se abre solo la copia. El store original nunca se abre con SwiftData durante la migración. La copia de trabajo vive en un único directorio y se elimina al terminar o se descarta al volver a intentar si quedó tras una interrupción. Se omite la copia de apertura de F1 para esta copia de trabajo. Al abrir el store activo se mantiene la protección de F1 y se conservan las copias cuya restauración requiere soporte.
- La migración importa la plantilla válida de F1 con los mismos UUID. Guarda el marcador de migración y las incidencias en el mismo commit. Los registros legados se conservan con identificador de procedencia, payload original, estado y referencias, incluidos asociados, huérfanos e inválidos. En el esquema legado los partidos no tienen orientación, alineación congelada ni límites de periodo suficientes. Sus eventos carecen de parte de ese contexto y un estado `synced` no demuestra el historial del servidor. Por ello la vista «Recuperación legada» muestra los datos disponibles sin convertirlos en partidos canónicos. Si el almacén es ilegible, la incidencia señala los archivos originales conservados.

## Partidos y reloj

- La configuración local conserva los UUID de jugador y valida nombres y dorsales únicos sin perder ceros iniciales. El alta congela ambos equipos, sus UUID, lado propio, plantilla inicial, reglas de catálogo y geometría. Solo se puede crear otro partido si ya no hay uno abierto. El partido finalizado sigue consultable desde el menú.
- El tiempo transcurrido usa `ContinuousClock` dentro del proceso. UTC identifica las anclas y checkpoints, pero no aporta tiempo deportivo. Se guarda checkpoint al iniciar, reanudar, pausar, terminar un periodo, cerrar o pasar a segundo plano si el sistema permite ejecutar el guardado.
- Tras terminar el proceso se muestra el último tiempo confirmado. F2 no dispone de una señal verificable de continuidad monotónica entre procesos, por lo que nunca proyecta un estimado a partir de UTC. El operador conserva el tiempo confirmado o introduce una corrección que no reduce el acumulado ni deja eventos confirmados fuera del reloj. La decisión deja el partido en pausa hasta que se reanude explícitamente.
- 1T y 2T tienen duración libre. El descanso no acumula tiempo. Al empezar 2T se invierte el sentido efectivo de 1T. La corrección afecta a todo el periodo actual y registra revisión y fecha. Cerrar desde cualquier estado disponible conserva solo los periodos iniciados y guarda fin, tiempo y estado en una transacción. Un segundo cierre devuelve la versión ya confirmada.

[Especificación vinculante](audit/mvp-functional-spec.md) · [Contrato v1](audit/local-data-contract.md) · [Backlog](audit/implementation-backlog.md).

## Captura, anulación y corrección

- El equipo propio es la selección inicial. Confirmar una escritura restablece esa selección. Cancelar o fallar no la cambia. El mismo UUID ya confirmado no consume otra secuencia. El repositorio comprueba que el periodo sigue disponible antes de una escritura nueva.
- Las coordenadas se normalizan dentro del rectángulo dibujado. La alternativa accesible guarda el centro de la celda con procedencia distinta de un toque. La orientación del periodo no altera la posición de las zonas.
- Marcador, tiros a puerta y alineación se reconstruyen en orden de secuencia desde capturas vigentes. Una sustitución comprueba campo y banquillo. Vincular un penalti cuenta la acción una sola vez. Las anulaciones conservan historial. Las correcciones que rompen una sustitución posterior o la integridad del vínculo se rechazan atómicamente.
- El detalle permite enriquecer la captura sin alterar equipo original, instante, secuencia ni tipo. El reloj no vuelve a abrirse después del cierre.
