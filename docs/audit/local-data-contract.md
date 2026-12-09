# Contrato JSON local v1 · SoccerTag iOS

Contrato canónico implementado en F4 para MVP 1.0. Un fichero UTF-8 `application/json` por partido, `<match-id>.soccertag-v1.json`, escrito atómicamente. `schemaVersion` es el entero `1`, independiente de `catalogVersion`, `zoneLayout` y `configVersion` legado. Un lector v1 tolera claves adicionales y rechaza una versión de esquema desconocida. El export se obtiene de una sola revisión durable, incluye anulaciones y no incrementa la revisión.

## Ejemplo canónico de un partido cerrado

Datos sintéticos. Deportivo juega fuera. El gol de 1T se enriquece después del cierre. El dorsal `09` sale en 1T y reentra en 2T. La tarjeta queda anulada y la observación es general.

```json
{
  "schemaVersion": 1,
  "match": {
    "id": "fd7d787f-282f-41f6-a432-d33d23a37162",
    "status": "closed",
    "createdAt": "2026-12-09T15:00:00.000Z",
    "closedAt": "2026-12-09T15:32:20.000Z",
    "ownSide": "away",
    "initialOwnAttackDirection": "right",
    "score": { "home": 0, "away": 1 },
    "clock": { "elapsedMs": 1500000, "activePeriodId": null, "running": false, "lastStartedAt": null }
  },
  "teams": {
    "home": { "id": "8a2645ae-61fa-49e1-9c46-9eaf01c9c477", "name": "Atlético", "profileId": null, "players": [] },
    "away": {
      "id": "034c0799-d8c1-464f-a43f-7c35c1c017fa",
      "name": "Deportivo",
      "profileId": "b78add04-6161-447c-9df5-6d3aac487144",
      "players": [
        { "id": "979ea004-1765-45da-8a8a-7ea351b16f0a", "name": "Álex", "shirtNumber": "09", "initialRole": "starter" },
        { "id": "9daeb54c-5f8d-4c12-8d01-f7c4c0a23ab0", "name": "Inés", "shirtNumber": "14", "initialRole": "bench" }
      ]
    }
  },
  "periods": [
    {
      "id": "1T", "index": 1, "startedAt": "2026-12-09T15:02:20.000Z", "endedAt": "2026-12-09T15:17:20.000Z",
      "startMatchElapsedMs": 0, "endMatchElapsedMs": 900000, "ownAttackDirection": "right", "revision": 1, "updatedAt": null
    },
    {
      "id": "2T", "index": 2, "startedAt": "2026-12-09T15:22:20.000Z", "endedAt": "2026-12-09T15:32:20.000Z",
      "startMatchElapsedMs": 900000, "endMatchElapsedMs": 1500000, "ownAttackDirection": "left", "revision": 1, "updatedAt": null
    }
  ],
  "events": [
    {
      "id": "e287db49-ef3f-4f33-a355-b74776fa2e87", "sequence": 1, "typeCode": "GOAL",
      "teamId": "034c0799-d8c1-464f-a43f-7c35c1c017fa", "periodId": "1T",
      "matchElapsedMs": 123456, "periodElapsedMs": 123456, "capturedAt": "2026-12-09T15:04:23.456Z",
      "zone": { "code": "11", "x": 0.88, "y": 0.53, "coordinateSource": "touch" },
      "playerId": "979ea004-1765-45da-8a8a-7ea351b16f0a",
      "attributes": { "goalKind": "normal", "ownGoalAuthorPlayerId": null, "observedShirtNumber": null },
      "notes": "Remate tras un pase atrás", "revision": 2, "linkedPenaltyEventId": null,
      "voidedAt": null, "updatedAt": "2026-12-09T15:34:00.000Z", "corrections": []
    },
    {
      "id": "b7cb83cc-5460-41f1-8d21-e4cf2c56260b", "sequence": 2, "typeCode": "OBSERVATION",
      "teamId": null, "periodId": "1T", "matchElapsedMs": 180000, "periodElapsedMs": 180000,
      "capturedAt": "2026-12-09T15:05:20.000Z", "zone": null, "playerId": null,
      "attributes": { "text": "Lluvia fina", "observedShirtNumber": null },
      "notes": null, "revision": 1, "linkedPenaltyEventId": null, "voidedAt": null, "updatedAt": null, "corrections": []
    },
    {
      "id": "7d4be6c5-3159-42e5-bcd2-8abec5fe8b53", "sequence": 3, "typeCode": "SUBSTITUTION",
      "teamId": "034c0799-d8c1-464f-a43f-7c35c1c017fa", "periodId": "1T",
      "matchElapsedMs": 600000, "periodElapsedMs": 600000, "capturedAt": "2026-12-09T15:12:20.000Z",
      "zone": null, "playerId": null,
      "attributes": { "outPlayerId": "979ea004-1765-45da-8a8a-7ea351b16f0a", "inPlayerId": "9daeb54c-5f8d-4c12-8d01-f7c4c0a23ab0" },
      "notes": null, "revision": 1, "linkedPenaltyEventId": null, "voidedAt": null, "updatedAt": null, "corrections": []
    },
    {
      "id": "a6c13211-55a4-4f58-9fd1-1571ff0b024b", "sequence": 4, "typeCode": "SUBSTITUTION",
      "teamId": "034c0799-d8c1-464f-a43f-7c35c1c017fa", "periodId": "2T",
      "matchElapsedMs": 1020000, "periodElapsedMs": 120000, "capturedAt": "2026-12-09T15:24:20.000Z",
      "zone": null, "playerId": null,
      "attributes": { "outPlayerId": "9daeb54c-5f8d-4c12-8d01-f7c4c0a23ab0", "inPlayerId": "979ea004-1765-45da-8a8a-7ea351b16f0a" },
      "notes": null, "revision": 1, "linkedPenaltyEventId": null, "voidedAt": null, "updatedAt": null, "corrections": []
    },
    {
      "id": "b6f370c4-b156-456b-865c-d61e58054f18", "sequence": 5, "typeCode": "YELLOW_CARD",
      "teamId": "8a2645ae-61fa-49e1-9c46-9eaf01c9c477", "periodId": "2T",
      "matchElapsedMs": 1080000, "periodElapsedMs": 180000, "capturedAt": "2026-12-09T15:25:20.000Z",
      "zone": null, "playerId": null, "attributes": { "observedShirtNumber": "07" },
      "notes": null, "revision": 2, "linkedPenaltyEventId": null,
      "voidedAt": "2026-12-09T15:25:25.000Z", "updatedAt": null, "corrections": []
    }
  ],
  "metadata": {
    "exportedAt": "2026-12-09T15:35:00.000Z", "revision": 13, "isPartial": false,
    "catalogVersion": 1, "zoneLayout": "soccertag-12-v1", "source": "iosLocal", "remoteMatchId": null
  }
}
```

La forma se valida con el [JSON Schema Draft 2020-12](../contracts/soccertag-v1.schema.json). El [validador](../../scripts/validate-soccertag-export.py) comprueba además referencias, secuencia, tiempos, geometría, alineación y marcador. El [partido de 96 eventos](../mvp/execution/F5-fixtures/representative.soccertag-v1.json) lo genera el motor real de captura en XCTest.

## Tipos e invariantes

| Campo | Regla v1 |
| --- | --- |
| Identidad | UUID en minúsculas para partido, equipo, jugador y evento. `matchId` es implícito en los eventos. Cada lado tiene un ID distinto y nombre no vacío. `ownSide` admite `home` y `away`. Dorsales como cadenas, únicos por plantilla congelada sin perder ceros iniciales. `initialRole` admite `starter` y `bench`. Rival puede carecer de plantilla. `teams.home.profileId` y `teams.away.profileId` son UUID anulables. El lado propio de los partidos creados desde F4 referencia el perfil local estable, independiente del UUID de snapshot y del nombre. El rival y los partidos anteriores sin vínculo verificable emiten `null`. |
| Estado y revisión | `match.status` admite `open` y `closed`. Solo el cerrado tiene `closedAt`. `metadata.isPartial` equivale a abierto. La revisión de partido aumenta con cada mutación durable que afecte a la instantánea. Evento y periodo nacen con revisión `1`. Aumentar la de evento al editarlo, enlazarlo o anularlo y la de periodo al corregir su orientación. `updatedAt` registra la última edición, mientras `voidedAt` registra la anulación. `exportedAt` puede variar entre exportaciones de la misma revisión. |
| Reloj | `clock.elapsedMs` es el total deportivo confirmado de esa revisión. `activePeriodId` es nulo en preparación, descanso y cierre. `running` indica un tramo en curso en el estado confirmado y `lastStartedAt` es su ancla UTC o nulo. Conservar en el store el punto de control durable para estimar la recuperación tras relanzar. Una exportación no avanza el reloj, tampoco durante la codificación. |
| Periodos | `periods` se ordena por índice. `1T` empieza en cero y `2T` empieza en el `endMatchElapsedMs` de 1T. `endedAt` y `endMatchElapsedMs` son nulos mientras el periodo siga iniciado. Eventos con `periodElapsedMs = matchElapsedMs - startMatchElapsedMs`, dentro de los límites del periodo y del reloj confirmado. Todos los tiempos deportivos usan ms enteros no negativos. `initialOwnAttackDirection` conserva la elección de preparación y cada `ownAttackDirection` representa la dirección efectiva `left` o `right`. La corrección de un periodo conserva zona, coordenadas e identidad de cada evento. |
| Orden e instantes | `sequence` es un entero positivo, único y creciente por partido, con huecos permitidos y sin reutilización. Exportar en orden de secuencia. `capturedAt` y los demás instantes usan RFC 3339 UTC con tres decimales. La hora de pared puede retroceder. La secuencia fija el orden canónico. Para captura nueva, `capturedAt` es obligatorio y se fija al tocar el tipo. |
| Tipo y equipo | `typeCode` procede del catálogo congelado. `teamId` es nulo solo para observación general. `playerId` referencia un jugador del equipo del evento o es nulo, según [catálogo](mvp-functional-spec.md#catálogo-local-v1). Rival sin plantilla usa `playerId: null` y puede registrar `attributes.observedShirtNumber` como cadena. Una observación general carece de ambos identificadores y dorsal. |
| Rectificaciones | `corrections` es una lista en orden de aplicación. Cada entrada contiene `replacedRevision`, `correctedAt` y `previous` con el tipo, equipo, zona y participantes reemplazados. `outPlayerId` e `inPlayerId` son anulables. El evento de nivel superior contiene el estado vigente. Una rectificación conserva UUID, secuencia, periodo y tiempos. Una edición de atributos opcionales actualiza revisión y fecha. |
| Zona y atributos | `zone` es nulo o un objeto `{code,x,y,coordinateSource}`. `attributes` es un objeto tipado por tipo. Las propiedades opcionales ausentes se emiten como `null` cuando aplican. Las propiedades de otros tipos se omiten. `notes` es texto o nulo. |
| Procedencia | `metadata.source` es `iosLocal` para captura nueva o `soccerTagLegacy` para legado convertido. `remoteMatchId` solo si está verificado. El legado revisado puede llevar `capturedAt: null` o coordenadas nulas cuando la fuente carezca de esos datos. Un `tWall` de recepción y un timestamp de encolado se conservan con su procedencia. Filas con equipo, tipo, periodo, zona obligatoria o identidades sin resolver quedan recuperables con sus bytes fuera del fichero canónico hasta resolverlas. |

### Atributos tipados

| Aplica a | Campos |
| --- | --- |
| Rival sin plantilla, salvo sustitución | `observedShirtNumber` cadena opcional. Para observación se exige asociación al rival. |
| `GOAL` | `goalKind` admite `normal`, `penalty`, `ownGoal` o nulo. Nulo tiene la contribución habitual de un gol sin afirmar su clase. `ownGoalAuthorPlayerId` es UUID opcional del equipo contrario y solo aplica a `ownGoal`. En propia puerta `playerId` queda nulo. |
| `SHOT_ON`, `RECOVERY`, `TURNOVER` | `shotResult`, `recoveryKind` o `turnoverReason` respectivamente, cadenas opcionales propias de cada tipo. Hasta acordar vocabularios cerrados se conserva el texto sin inferir resultados deportivos a partir de él. |
| `FOUL`, `PENALTY`, `RED_CARD` | `foulKind` admite `direct` / `indirect`. `penaltyOutcome` admite `scored` / `missed` / `saved`. `redCardKind` admite `direct` / `secondYellow`. Todos opcionales. |
| `SUBSTITUTION` | `outPlayerId` e `inPlayerId` obligatorios y distintos, ambos UUID propios de la instantánea. `playerId` y `zone` nulos. Validar estado de campo y banquillo en secuencia. |
| `OBSERVATION` | `text` obligatorio y con contenido tras recortar espacios. El atributo es independiente de `notes`. |

### Geometría de zonas

`soccertag-12-v1` usa cuatro columnas y tres filas, con origen visual arriba a la izquierda, X hacia la derecha e Y hacia abajo. Las filas son `1 4 7 10`, `2 5 8 11` y `3 6 9 12`. Calcular desde los límites del terreno real dibujado, tras descontar márgenes y espacios del ajuste de aspecto. Validar que X e Y son finitos y están en `[0,1]`. `col = min(3, floor(x * 4))`, `row = min(2, floor(y * 3))`, `zone = 1 + 3 * col + row`. `code` es la cadena decimal resultante. Validar coherencia en ambos sentidos al leer o escribir. Los valores exactos `x = 1` e `y = 1` pertenecen a la última columna y fila.

`coordinateSource: "touch"` indica un punto estimado a partir del toque. `"cellCenter"` indica el centro de una celda seleccionada por accesibilidad, con `(col + 0.5) / 4` y `(row + 0.5) / 3`. Una zona legada sin punto conserva el código, con `x`, `y` y `coordinateSource` nulos. El marco se mantiene al rotar el dispositivo, cambiar de equipo o corregir el sentido. El análisis externo puede rotar 180 grados aplicando `x′ = 1 − x`, `y′ = 1 − y` cuando el equipo del evento ataque a izquierda. En una observación general no se deduce el equipo ni se aplica esa transformación. [CSS del campo legado](https://github.com/nimpedrojo/spi-tagging-api/blob/1fd7c27469674125fbc6d06cf0d8b0dea171c4a0/public/styles.css#L501-L546).

### Penalti y vínculos de acción

`linkedPenaltyEventId` vive en un `GOAL`, `SHOT_ON` o `SHOT_OFF` y referencia un `PENALTY` del mismo partido, equipo y periodo. Un penalti tiene como máximo un acompañante vigente en MVP. Un gol en propia puerta es incompatible con el vínculo. El operador selecciona la relación explícitamente desde el detalle. Un posible doble cómputo entre un resultado de penalti y un gol o tiro compatible sugiere el vínculo en cualquier orden de registro. Registrar en una sola mutación el resultado y el vínculo si se guardan juntos. Cambiar un resultado o vínculo incompatible requiere resolverlo antes de guardar. Ninguna regla deduce el vínculo por dorsal, instante o secuencia.

| Resultado de `PENALTY` | Contribución por sí solo | Acompañantes compatibles |
| --- | --- | --- |
| `null` | 0 goles, 0 tiros a puerta | `GOAL`, `SHOT_ON` o `SHOT_OFF`. Si se vincula, el evento acompañante aporta su evidencia explícita. |
| `scored` | 1 gol, 1 tiro a puerta | `GOAL` o `SHOT_ON` |
| `saved` | 0 goles, 1 tiro a puerta | `SHOT_ON` |
| `missed` | 0 goles, 0 tiros a puerta sin inferir trayectoria | `SHOT_OFF` o `SHOT_ON` como observación explícita de trayectoria |

Para un vínculo con ambos eventos vigentes, tomar el máximo de cada aportación, no su suma. Si uno se anula, conservar la referencia para trazabilidad e interpretar solo la aportación del evento aún vigente. Sin vínculo cada evento representa una acción independiente. Propia puerta aporta un gol al beneficiario y cero tiros a puerta. Una parada por sí sola no aporta un tiro rival. El marcador exportado es la proyección canónica de eventos vigentes.

## Adaptador para el export de SoccerTag

La forma `{meta,lineup,events}` corresponde al fichero descargado por el cliente web. La ruta de alta usa otro cuerpo. Este adaptador es una proyección manual con pérdidas y con validación de forma mediante DTO y fixtures. La importación web queda sin verificar. No realiza escrituras ni consultas de red. [GET de SoccerTag](https://github.com/nimpedrojo/spi-tagging-api/blob/1fd7c27469674125fbc6d06cf0d8b0dea171c4a0/server/routes/app.ts#L570-L641), [descargador JSON web](https://github.com/nimpedrojo/spi-tagging-api/blob/1fd7c27469674125fbc6d06cf0d8b0dea171c4a0/public/app.js#L267-L281), [DTO iOS](../../Domain/API/MatchDTOs.swift#L40-L81).

| Destino legado | Proyección desde v1 |
| --- | --- |
| `meta` | `matchId` remoto verificado o UUID local como identidad del fichero, repetido en cada evento. Fechas, equipos `home`/`away`, `playsAs` y `score` de la instantánea. `configVersion: 1` reproduce la forma legada. El marcador canónico puede contener goles de penalti sin evento `Gol` representable en el listado legado. Advertir esa divergencia. |
| `lineup.ownTeam` | `starting` y `bench` de la alineación **inicial** propia, en dorsales de texto. Al recuperar legado, conservar conflictos si un dorsal aparece en ambos arrays. El código servidor convierte `null` en cero al detectar titulares y también toma `null` como suplente. |
| `events[]` | Eventos vigentes con mapeo verificable, en secuencia local. Emitir `period = periodId`, `tMatchMs = matchElapsedMs`, `tWall = capturedAt`, y `notes` si existe. Para un dato legado sin hora de captura, proyectar únicamente una hora de recepción de origen verificable si se conserva y advertir el significado. En otro caso, informarlo como evento sin proyección. |
| `selections.evento` | Siete etiquetas exactas verificadas contra el [seed de `1fd7c27`](https://github.com/nimpedrojo/spi-tagging-api/blob/1fd7c27469674125fbc6d06cf0d8b0dea171c4a0/server/db.ts#L285-L307). `GOAL → Gol`, `SHOT_ON → Tiro a puerta`, `SHOT_OFF → Tiro fuera`, `FOUL → Falta`, `YELLOW_CARD → Tarjeta amarilla`, `RED_CARD → Tarjeta roja`, `SUBSTITUTION → Cambio`. `RECOVERY`, `TURNOVER`, `SAVE`, `CORNER`, `PENALTY` y `OBSERVATION` no tienen equivalencia verificada en esa base. Omitirlos en la proyección con aviso y conservarlos íntegros en el canónico. |
| Otras claves de `selections` | `equipo` como `["Equipo propio"]` o `["Equipo rival"]`, `zona` con el código, `jugador` con dorsal de la instantánea o dorsal rival observado y `cambio_out`/`cambio_in` con los respectivos dorsales. Emitir `modificador` solo si se cuenta con un valor de origen legado verificado. Omitir las claves sin valor. |

Mostrar las pérdidas antes de compartir el legado, incluidas dirección por periodo, coordenadas y procedencia, UUID de eventos/jugadores, orden explícito, límites de periodos, estado, versión de geometría, revisiones, rectificaciones, anulaciones, referencia al perfil y vínculos de penalti. Los atributos sin equivalencia permanecen en el fichero canónico. Para el ejemplo, la proyección contiene el gol y ambos cambios. Omite la observación sin mapeo y la tarjeta anulada. Conserva el dorsal inicial `09` y la selección `zona: ["11"]` del gol.

Para recuperar legado, conservar documento original, `selections` completos, bytes opacos y procedencia. El export remoto carece de IDs de evento. Solo repetir la importación del mismo documento y posición puede reutilizar un UUID persistido de esa procedencia. Una versión diferente del documento requiere reconciliación explícita. No deduplicar por minuto, tipo o dorsal ni reenviar la cola.
