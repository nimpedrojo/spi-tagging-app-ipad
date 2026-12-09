# SoccerTag iOS

SoccerTag, de ProcessIQ, es una aplicación SwiftUI para registrar partidos. El objetivo del MVP 1.0 es preparar, capturar, corregir, cerrar y exportar un partido en iPad o iPhone en modo avión. F0 documenta ese objetivo. La aplicación de la base auditada todavía usa el backend existente y su cola legada.

## Documentación del MVP 1.0

- [Especificación funcional y catálogo de 13 eventos](docs/audit/mvp-functional-spec.md)
- [UX de iPad, iPhone y accesibilidad](docs/audit/ux-proposal.md)
- [Contrato JSON v1, ejemplo y compatibilidad legada](docs/audit/local-data-contract.md)
- [Fases, fixtures y estado de resolución](docs/audit/implementation-backlog.md)
- [Diagnóstico histórico de la base auditada](docs/audit/current-state.md) y [hallazgos priorizados](docs/audit/findings.md)

## Proyecto actual

El esquema compartido es `SoccerTagiPad`, con el target XCTest `SoccerTagiPadTests`. El mínimo configurado es iOS/iPadOS 17.0. Consulte el diagnóstico para resultados históricos por destino y el backlog para la evidencia de las fases posteriores.

- `App/` y `Presentation/` albergan el arranque, las vistas SwiftUI y los view models.
- `Application/` contiene los stores de sesión, configuración, activo y cola legada.
- `Domain/` e `Infrastructure/` contienen los modelos, contratos, servicios HTTP y persistencia SwiftData.
- `Tests/` contiene pruebas unitarias y dobles de red.
- [Configuración del proyecto](docs/setup.md), [arquitectura de la base](docs/architecture-overview.md) y [plan de pruebas de la base](docs/test-plan.md).
