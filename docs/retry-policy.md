# Retry Policy

## Reintentos implementados

- manual desde la pantalla de partido con boton `Reintentar sync`
- automatico al abrir la pantalla de partido
- automatico al volver a foreground con partido activo

## Eventos reintentables

- `pending`
- `failed`

## Politica

- orden por `createdAt`
- reintento secuencial
- si un evento falla, queda en `failed`
- si un evento responde OK, pasa a `synced`

## Lo que no hace

- no aplica backoff complejo
- no hace reintentos en background
- no reordena eventos
