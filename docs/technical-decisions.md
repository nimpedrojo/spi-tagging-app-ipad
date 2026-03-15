# Technical Decisions

## 1. SwiftUI + SwiftData

Se usa SwiftUI para una base nativa iPadOS simple y SwiftData como persistencia por defecto.

Motivo:

- cumple el requisito de persistencia local minima sin librerias externas
- reduce complejidad para el MVP
- encaja bien con estado observable y prototipado rapido

## 2. No se replica la web

La UI actual de referencia esta muy acoplada a DOM, `localStorage`, `fetch`, `Blob`, `alert` y layout web.

Por eso esta base solo reutiliza conceptos:

- acceso
- menu principal
- sesion local
- base para networking

## 3. Contratos backend limitados a lo documentado

Solo se modelan DTOs que quedaron documentados de forma verificable:

- `POST /api/login`
- `POST /api/register`

No se modelan aun:

- flujos completos de partido
- endpoints ambiguos o no necesarios para arrancar la app

## 4. `SessionStore` separado de la UI

La UI no toca SwiftData ni `URLSession` directamente.

Motivo:

- testabilidad
- evolucion mas limpia hacia flujos reales
- menor acoplamiento entre presentación e infraestructura

## 5. `APIClient` testeable

`APIClient` se apoya en un protocolo `HTTPClient`.

Motivo:

- permite tests con doubles
- evita acoplar el dominio a `URLSession`

## 6. Estado offline minimo preparado

Se crean modelos SwiftData para:

- `StoredSession`
- `StoredActiveMatch`
- `StoredPendingEvent`

No se implementa aun sincronizacion offline real porque la documentacion del backend actual no la demuestra.
