# Architecture Overview

## Objetivo

SwiftUI y Observation presentan el estado confirmado y delegan la persistencia a SwiftData. Las capas existentes separan UI, persistencia y red durante el paso al MVP local.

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

## Núcleo local de F2

El arranque compone `LocalMatchStore` y su repositorio SwiftData. La app conserva los servicios HTTP legados para regresión, fuera de la composición del flujo local. El [núcleo local](local-core.md) describe sus almacenes, migración y reloj.

## Componentes legados conservados y garantías compartidas

- [AppDependencies.swift](../App/AppDependencies.swift)
  - compone el arranque autónomo y la migración
- [SessionStore.swift](../Application/Session/SessionStore.swift)
  - persiste la sesión básica devuelta por login
- [ActiveMatchStore.swift](../Application/Match/ActiveMatchStore.swift)
  - mantiene el comportamiento del partido legado para regresión
- [PendingEventStore.swift](../Application/Match/PendingEventStore.swift)
  - captura durable y un único intento inicial de entrega al legado
- [LiveAPIClient.swift](../Infrastructure/Networking/LiveAPIClient.swift)
  - traduce DTOs a requests HTTP verificables
- [PersistenceController.swift](../Infrastructure/Persistence/PersistenceController.swift)
  - abre SwiftData sin reset y concentra las escrituras en un contexto serializado sin autosave

## Decisiones de simplicidad

- Los DTOs viven en `Domain/API` porque hoy son parte estable del contrato que consume la app.
- El cronómetro de F1 deriva de timestamps persistidos. El refresco visual no modifica el reloj.
- La escritura local precede a la confirmación y a cualquier envío. Ante un fallo, se revierte y se descarta el contexto de escritura. La sesión y el partido muestran instantáneas de la última escritura confirmada. La cola legada se conserva sin reenvío.
- `LiveMatchViewModel` concentra la coordinación del flujo en vivo para evitar fragmentar prematuramente un caso de uso que sigue siendo pequeño.

## Deuda técnica conocida

- `LiveMatchViewModel` ya mezcla carga de catálogos, export, timer visual y sync offline; sigue siendo razonable para el tamaño actual, pero es el primer candidato a dividir si crece el flujo en vivo.
- La navegación sigue siendo simple y local a SwiftUI; todavía no existe un router formal porque no hace falta para el tamaño del proyecto.
