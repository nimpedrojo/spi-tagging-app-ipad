# Offline MVP Design

## Principio

Al registrar un evento:

1. se serializa el payload real del endpoint `POST /api/events`
2. se guarda primero en SwiftData como `StoredPendingEvent`
3. se intenta envio inmediato
4. si falla, queda pendiente para reintento

## Modelo local

`StoredPendingEvent` persiste:

- `localID`
- `matchId`
- `payloadJSON`
- `createdAt`
- `syncStatus`
- `remoteReference`
- `clientEventId`

Codigo: [Models.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Infrastructure/Persistence/Models.swift)

## Estados

- `pending`
- `syncing`
- `synced`
- `failed`

## Alcance

- no hay resolucion de conflictos
- no hay background tasks avanzadas
- no se borra automaticamente un evento local al quedar sincronizado; solo cambia de estado
