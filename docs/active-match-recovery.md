# Active Match Recovery

## Que se persiste

El partido activo se guarda en SwiftData mediante `StoredActiveMatch`.

Incluye lo minimo para reconstruir la pantalla:

- identificador del partido
- equipos
- condicion local/visitante
- periodo actual
- estado corriendo/pausado
- tiempo acumulado
- timestamp del ultimo inicio
- marcador visible

## Cuando se restaura

- al abrir la app
- al volver a `scenePhase == .active`
- tras cierre accidental si existia `StoredActiveMatch`

Codigo: [SoccerTagiPadApp.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/App/SoccerTagiPadApp.swift), [ActiveMatchStore.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Application/Match/ActiveMatchStore.swift)

## Comportamiento

- si el partido estaba corriendo, el tiempo visible continua avanzando al reabrir
- si estaba pausado, el tiempo visible permanece congelado
- `finish` limpia `StoredActiveMatch` y los eventos pendientes locales

## Alcance

No se sincroniza tiempo con servidor y no se soporta multi-dispositivo.
