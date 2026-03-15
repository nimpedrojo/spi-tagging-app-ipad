# Architecture Overview

## Objetivo

La arquitectura está optimizada para un MVP usable y mantenible, no para maximizar abstracciones. Se separa la UI de red y persistencia, pero sin introducir capas adicionales que hoy no aportan valor.

## Capas

- `Presentation`
  - vistas SwiftUI y `LiveMatchViewModel`
  - consume stores y servicios ya compuestos en `AppDependencies`
- `Application`
  - estado duradero de sesión, partido activo y cola offline
  - coordina persistencia local y comportamiento de recuperación
- `Domain`
  - contratos de servicios, modelos de dominio y DTOs backend
  - no contiene dependencias de SwiftUI ni SwiftData
- `Infrastructure`
  - `LiveAPIClient`, `URLSessionHTTPClient`, servicios concretos y `PersistenceController`

## Componentes principales

- [AppDependencies.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/App/AppDependencies.swift)
  - único punto de composición
- [SessionStore.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Application/Session/SessionStore.swift)
  - persiste la sesión básica devuelta por login
- [ActiveMatchStore.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Application/Match/ActiveMatchStore.swift)
  - mantiene el partido activo y el cronómetro persistente basado en timestamps
- [PendingEventStore.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Application/Match/PendingEventStore.swift)
  - cola mínima offline para eventos
- [LiveAPIClient.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Infrastructure/Networking/LiveAPIClient.swift)
  - traduce DTOs a requests HTTP verificables
- [PersistenceController.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Infrastructure/Persistence/PersistenceController.swift)
  - encapsula SwiftData para sesión, partido activo y pendientes

## Decisiones de simplicidad

- Los DTOs viven en `Domain/API` porque hoy son parte estable del contrato que consume la app.
- El cronómetro no depende de un `Timer` como fuente de verdad; solo usa timestamps persistidos.
- La cola offline no intenta resolver conflictos ni deduplicación porque el backend actual no demuestra idempotencia móvil real.
- `LiveMatchViewModel` concentra la coordinación del flujo en vivo para evitar fragmentar prematuramente un caso de uso que sigue siendo pequeño.

## Deuda técnica conocida

- `LiveMatchViewModel` ya mezcla carga de catálogos, export, timer visual y sync offline; sigue siendo razonable para el tamaño actual, pero es el primer candidato a dividir si crece el flujo en vivo.
- La navegación sigue siendo simple y local a SwiftUI; todavía no existe un router formal porque no hace falta para el tamaño del proyecto.
