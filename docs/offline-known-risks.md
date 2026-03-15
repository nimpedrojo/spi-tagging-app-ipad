# Offline Known Risks

## Riesgo principal

El backend documentado no demuestra idempotencia real para `POST /api/events`.

Consecuencia:

- un reintento tras timeout o corte de red podria duplicar eventos si el servidor llego a persistir el primero pero la app no recibio confirmacion

## Estado actual del cliente

- `clientEventId` se prepara solo como campo local para evolucion futura
- no se envia hoy al backend porque ese contrato no esta documentado
- `remoteReference` existe solo como placeholder local; el backend actual no devuelve referencia remota de evento

## Riesgos aceptados en este MVP

- posible duplicidad en reintentos
- no hay deduplicacion server/client
- el estado `synced` confirma solo que la app recibio `200 { ok: true }`
