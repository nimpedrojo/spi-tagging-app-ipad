# Timer Design

## Principio

El cronometro no usa un `Timer` en memoria como fuente de verdad.

La verdad del tiempo vive en `StoredActiveMatch`:

- `matchId`
- `currentPeriod`
- `isRunning`
- `accumulatedElapsedMs`
- `lastStartedAt`
- `scoreHomeVisible`
- `scoreAwayVisible`

Modelo: [Models.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Infrastructure/Persistence/Models.swift)

## Calculo

Tiempo visible:

- si `isRunning == false`: `accumulatedElapsedMs`
- si `isRunning == true`: `accumulatedElapsedMs + (now - lastStartedAt)`

Codigo: [ActiveMatchStore.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Application/Match/ActiveMatchStore.swift)

## Operaciones

- `start`: marca `isRunning = true` y guarda `lastStartedAt`
- `pause`: consolida tiempo en `accumulatedElapsedMs` y limpia `lastStartedAt`
- `resume`: reusa la misma semantica que `start`
- `finish`: elimina `StoredActiveMatch`

## UI

La UI actualiza la visualizacion una vez por segundo, pero ese refresco no es la fuente de verdad.

La fuente de verdad sigue siendo el estado persistido en SwiftData.
