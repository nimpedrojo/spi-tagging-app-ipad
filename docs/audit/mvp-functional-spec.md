# SoccerTag iOS · Especificación MVP 1.0

Un entrenador puede preparar, registrar, corregir, finalizar y exportar un partido en iPad o iPhone en modo avión desde la primera apertura. Se conservan SwiftUI, Observation y SwiftData y se reaprovechan las vistas y capas de la app. El MVP se limita al trabajo local y al intercambio manual de ficheros. Quedan fuera nuevas dependencias, backend, login obligatorio, sincronización automática, vídeo, analytics, reporting, Core API, Gesdep, gestión multiusuario y pagos.

## Pantallas y estados

| Pantalla | Comportamiento |
| --- | --- |
| Inicio | «Nuevo partido», «Reanudar» para el único abierto e historial local con equipos, fecha y estado. Distinguir vacío, fallo de lectura y recuperación pendiente. Volver de directo conserva el partido. |
| Configuración | Nombre de equipo, plantilla opcional y selección de tipos frecuentes. Validar filas incompletas y dorsales únicos tras recortar espacios, conservando ceros iniciales. Editar un jugador conserva su UUID. Los frecuentes mantienen el orden del catálogo y los 13 tipos siguen accesibles. Acceso fuera de directo. |
| Nuevo partido | Equipo propio, rival, lado `home`/`away` y ataque inicial `left`/`right`. Prellenar el nombre propio si existe. Guardar localmente en preparación, con reloj a cero y parado. Congelar nombres, alineación inicial, catálogo y geometría. Si ya hay otro abierto, ofrecer reanudarlo. La escritura serializada hace cumplir la restricción incluso con altas simultáneas. |
| Directo | Mostrar reloj, periodo, marcador, equipo del siguiente evento, tablero, último evento confirmado y «Deshacer». El partido sigue abierto en preparación, juego, pausa y descanso. En descanso se habilita el inicio explícito de 2T. |
| Detalle | Cronología local con eventos vigentes y anulados, tiempos, zona, jugador, atributos, notas y estado de edición. Enriquecer o rectificar eventos durante o después del partido y exportar incluso un abierto como instantánea parcial. Cerrar deja el reloj definitivo y deshabilita nuevas capturas y undo. |

## Catálogo local v1

Los códigos son estables e independientes de las etiquetas. Las equivalencias del [seed legado y sus límites](local-data-contract.md#adaptador-para-el-export-de-soccertag) afectan al adaptador, nunca a la captura local.

| Código | Etiqueta | Zona | Jugador | Atributos específicos |
| --- | --- | --- | --- | --- |
| `GOAL` | Gol | Obligatoria | Opcional | Tipo normal, penalti o propia puerta |
| `SHOT_ON` | Tiro a puerta | Obligatoria | Opcional | Resultado opcional |
| `SHOT_OFF` | Tiro fuera | Obligatoria | Opcional | — |
| `RECOVERY` | Recuperación | Opcional | Opcional | Tipo opcional |
| `TURNOVER` | Pérdida | Opcional | Opcional | Motivo opcional |
| `SAVE` | Parada | Opcional | Opcional | — |
| `CORNER` | Córner | Obligatoria | Opcional | — |
| `FOUL` | Falta | Obligatoria | Opcional | Directa o indirecta |
| `PENALTY` | Penalti | Sin zona | Opcional | Marcado, fallado o parado |
| `YELLOW_CARD` | Tarjeta amarilla | Sin zona | Opcional | — |
| `RED_CARD` | Tarjeta roja | Sin zona | Opcional | Directa o doble amarilla |
| `SUBSTITUTION` | Sustitución | Sin zona | Sale y entra obligatorios | Dos UUID distintos del equipo propio |
| `OBSERVATION` | Observación | Opcional | Opcional si tiene equipo | Texto obligatorio con contenido después de recortar espacios |

Equipo obligatorio salvo observación general, que también carece de jugador. `playerId` referencia la instantánea del equipo del evento. Para rival sin plantilla, dejarlo nulo y permitir un dorsal observado opcional como cadena. Todos los tipos admiten notas opcionales. Los atributos adicionales son tipados y se editan en detalle. Se usa un selector de valores si es sencillo y la taxonomía está definida.

## Captura y corrección

1. El tablero empieza en equipo propio. Seleccionar rival añade un toque y se aplica al siguiente evento confirmado. Al tocar el tipo se fija el UUID del borrador, partido, equipo, periodo, tiempos y UTC. Sustitución fuerza equipo propio y observación puede cambiar a General. Al confirmar, comprobar que el partido sigue abierto y el mismo periodo sigue iniciado, incluso si está pausado. En preparación, descanso y cierre no se registran eventos del catálogo. La observación comparte esa regla para mantener `periodId` obligatorio.
2. Tipo simple guarda con un toque. Tipo con zona obligatoria guarda al tocar el punto. Sustitución guarda al elegir sale y entra en ese orden. Observación exige texto y «Guardar». Cancelar descarta el borrador sin escribir ni restablecer el selector. Si falla el guardado, mostrar el error y conservar borrador, selector e instante. El reintento conserva el UUID. El selector vuelve a propio tras cualquier captura confirmada, incluida sustitución u observación general. El rápido registra los datos requeridos y deja los opcionales para detalle.
3. Durante la misma intención, bloquear pulsaciones duplicadas y asociar la operación a su UUID. Una repetición del mismo UUID devuelve la captura ya guardada si corresponde a la misma intención. Dos intenciones confirmadas consecutivas reciben UUID y secuencia distintos aunque coincidan todos los datos deportivos. Confirmación visual y háptica discreta solo tras el guardado local. Recientes, marcador y alineación reflejan el estado confirmado sin esperar red.
4. «Deshacer» toma el UUID del último evento vigente por secuencia y lo anula en una transacción serializada. Una segunda petición con ese mismo objetivo no anula el anterior. Conservar su contenido y `voidedAt`. Reproyectar y publicar después de guardar. Deshabilitar si no hay evento vigente.
5. Enriquecer en detalle con notas, jugador o dorsal observado, zona opcional y atributos aplicables. «Rectificar datos de captura» permite cambiar tipo, equipo, punto obligatorio y participantes de sustitución. Confirmar la rectificación y conservar UUID, secuencia, periodo, UTC y tiempos deportivos. Guardar los valores estructurales reemplazados y la revisión anterior. Recalcular desde el inicio y rechazar la transacción completa si la rectificación invalida el historial posterior, incluidas sustituciones o vínculos de penalti. Un partido cerrado admite correcciones sin reabrir el reloj.

## Alineación, marcador y penalti

- Cada partido congela la plantilla propia con UUID y rol titular o banquillo. La referencia `profileId` identifica el perfil propio de esta instalación para nuevas instantáneas y se conserva al editar el nombre o la plantilla. Cada instantánea de equipo sigue teniendo su propio UUID. Sale un jugador en campo y entra otro elegible fuera. El saliente vuelve al banquillo y puede reentrar. Deshabilitar sustitución si no hay un par elegible y explicar el motivo. Una roja propia con jugador identificado lo excluye de campo o banquillo. Una roja sin identificar se registra sin cambiar la alineación. Cada sustitución conserva sus participantes originales en la revisión registrada si el operador los rectifica después. Asociar después una roja a un jugador requiere reproducir en orden también las sustituciones posteriores y rechazar la edición si alguna deja de ser válida.
- `GOAL.teamId` identifica al beneficiario, también en propia puerta. Para un gol normal, un `playerId` apunta al beneficiario. Para propia puerta, `playerId` queda nulo y el autor opcional usa `ownGoalAuthorPlayerId`, con UUID de una plantilla del equipo contrario. Si falta esa identidad, el autor queda nulo. Un gol normal o de penalti suma un gol y un tiro a puerta en explotación. Propia puerta suma un gol y cero tiros a puerta para el beneficiario. `SAVE` describe la parada propia o rival sin generar un tiro para el otro equipo. Un poste por sí solo no clasifica un tiro como a puerta.
- La vía rápida de un penalti ejecutado es un evento `PENALTY`. Añadir resultado en detalle. Marcado suma un gol y un tiro a puerta. Parado suma un tiro a puerta. Fallado y sin resultado no infieren trayectoria ni suman marcador por sí mismos. No se sintetizan eventos. Si ya se capturó un `GOAL`, `SHOT_ON` o `SHOT_OFF` para esa acción, usar una asociación explícita en detalle. Si el resultado de un penalti y un gol o un tiro aportarían dos veces al marcador o a tiros a puerta, sugerir asociación entre candidatos vigentes del mismo equipo y periodo, en cualquier orden de registro. El tablero conserva el guardado inmediato. La vinculación y la confirmación de acciones distintas se resuelven desde el editor. Un vínculo confirmado agrupa la contribución de la acción una sola vez. Las coincidencias de tiempo o dorsal nunca crean vínculos. Validar pertenencia, cardinalidad, compatibilidad del resultado y comportamiento al anular o editar según el [contrato](local-data-contract.md#penalti-y-vínculos-de-acción).

## Reloj, periodos y orientación

1. Dos periodos de duración libre. Inicio, pausa, reanudación y fin son acciones explícitas. El descanso no suma tiempo. Terminar 1T no inicia 2T. En 2T el tiempo total conserva el fin de 1T y el parcial empieza en cero. «Terminar 2T» cierra el periodo y el partido en la misma operación. Confirmar el cierre anticipado e incluir solo los periodos ya iniciados.
2. Dentro del proceso, usar una fuente monotónica que incluya suspensiones. Persistir acumulados, ancla UTC y último avance confirmado en inicio, pausa, cambio de periodo, cierre, guardado de evento y paso a segundo plano si el sistema da tiempo. La vista puede actualizar el reloj entre escrituras. Un cambio de hora de pared durante el proceso no altera el tiempo deportivo.
3. Tras relanzar con el reloj activo, mostrar acumulado confirmado y estimación solo si hay evidencia suficiente de continuidad. Un delta UTC positivo por sí solo no demuestra que la estimación sea fiable. Mostrar la decisión de aplicar, descartar o corregir antes de reanudar. Validar que el tiempo confirmado no retroceda por debajo del último acumulado durable ni del tiempo deportivo de los eventos confirmados. Guardar la decisión antes de reanudar. Un salto de hora o reinicio sin continuidad verificable deja la estimación indisponible.
4. Guardar dirección propia por periodo y deducir que el rival ataca al contrario. 1T empieza con la dirección elegida al preparar. 2T invierte la dirección efectiva de 1T. Durante captura, corregir con confirmación toda la orientación del periodo actual, incrementar su revisión y la del partido y conservar las coordenadas de todos sus eventos. El MVP no registra cambios de dirección a mitad de periodo. Lado `home`/`away` y dirección son propiedades independientes. El campo mantiene el mismo marco al cambiar de equipo o rotar el dispositivo.
5. `soccertag-12-v1` toma la zona y coordenadas del terreno dibujado. Gol/tiro usan el punto de remate, recuperación/pérdida el cambio de posesión, parada la intervención, córner la esquina de ejecución, falta la infracción y observación el lugar asociado. Penalti carece de punto en MVP. Una posición que llegara a inferirse sería derivada, sin atribuirla a un toque. La [geometría](local-data-contract.md#geometría-de-zonas) define límites, normalización, procedencia de celda y orientación externa.

## Persistencia y recuperación

- Mantener la inyección en `AppDependencies` y reutilizar `PersistenceController` como punto de apertura y `LocalMatchStore` como fachada de reloj, captura y exportación. Se proponen `LocalMatch` y `LocalEvent` como modelos mínimos. Los resultados para UI y export se presentan como valores.
- Un repositorio serializado concentra las mutaciones. Su contexto de escritura tiene autosave deshabilitado. Cada operación valida, calcula secuencia/revisión y proyecciones y guarda sin `await` intermedio. Un fallo revierte la operación y deja disponible la última proyección confirmada. Una lectura fallida muestra error. Reutilizar la versión persistida si una operación idempotente ya se aplicó.
- Cerrar guarda reloj final, periodo, fecha y estado juntos y conserva los eventos. Repetir el mismo cierre conserva el resultado. Salir a Inicio o cerrar la sesión heredada conserva partidos y cola. F1 ofrece «Salir y conservar» hasta que el cierre durable exista en F2.
- Ante fallo de apertura, conservar store y auxiliares y ofrecer reintento/recuperación. Antes de migrar, crear una copia coherente con el store sin escritores y considerar WAL y archivos auxiliares. Trabajar sobre una copia verificable y conservar el original y la procedencia. Reabrir y comprobar recuentos, IDs y contenido antes de activar la migración.
- Leer activos y toda la cola anterior, incluidos `pending`, `syncing`, `synced`, `failed`, huérfanos e ilegibles. Conservar bytes y clave de procedencia estable con resultado de migración por fila. Promover solo datos con invariantes verificables, sin suplir equipos, identidades, fechas ni zonas. Mantener el resto recuperable como evidencia. Desactivar reenvíos legados automáticos y conservar los DTO y contratos legados necesarios para la migración y el adaptador. Simplificar únicamente si se demuestra ausencia de datos legados en el alcance pertinente.

## Exportación manual

Leer una instantánea confirmada y validada, escribir atómicamente `<match-id>.soccertag-v1.json` y abrir Compartir para Archivos o AirDrop cuando esté disponible. La generación y el guardado local del fichero funcionan en modo avión. AirDrop depende de la disponibilidad del sistema y su conectividad entre dispositivos. Fallar, cancelar o repetir conserva datos y revisión. El [contrato canónico y adaptador legado](local-data-contract.md) fija forma, compatibilidad y pérdidas. El legado se ofrece como proyección explícita sin escrituras de red y queda fuera del camino crítico de captura.
