# SoccerTag iOS

SoccerTag, de ProcessIQ, es una aplicación SwiftUI para preparar, capturar, corregir, cerrar y exportar partidos en iPad o iPhone en modo avión. Los partidos se guardan en SwiftData y el flujo local está disponible desde la primera apertura. El fichero canónico JSON v1 conserva la cronología y sus rectificaciones. La proyección legada identifica las pérdidas antes de exportar.

## Documentación del MVP 1.0

- [Especificación funcional y catálogo de 13 eventos](docs/audit/mvp-functional-spec.md)
- [UX de iPad, iPhone y accesibilidad](docs/audit/ux-proposal.md)
- [Contrato JSON v1, ejemplo y compatibilidad legada](docs/audit/local-data-contract.md)
- [Fases, fixtures y estado de resolución](docs/audit/implementation-backlog.md) y [resultado de F1](docs/mvp/execution/F1-report.md) y [resultado de F2](docs/mvp/execution/F2-report.md) y [validación de F3](docs/mvp/execution/F3-report.md)
- [Diagnóstico histórico de la base auditada](docs/audit/current-state.md) y [hallazgos priorizados](docs/audit/findings.md)
- [Validación de F4, ejemplos de exportación y evidencias visuales](docs/mvp/execution/F4-report.md)
- [Validación F5](docs/mvp/execution/F5-report.md), [matriz](docs/mvp/validation-matrix.md), [guía de instalación](docs/mvp/installation-guide.md) y [protocolo de piloto](docs/mvp/pilot-checklist.md)
- [JSON Schema canónico v1](docs/contracts/soccertag-v1.schema.json) y [registro de cambios](CHANGELOG.md)

## Proyecto actual

El esquema compartido es `SoccerTagiPad`, con el target XCTest `SoccerTagiPadTests`. El mínimo configurado es iOS/iPadOS 17.0. La [guía de entorno](docs/development/environment.md) documenta la instalación del runtime y los comandos de build y XCTest.

- `App/` y `Presentation/` albergan el arranque, las vistas SwiftUI y los view models.
- `Application/` contiene los stores de sesión, configuración, activo y cola legada.
- `Domain/` e `Infrastructure/` contienen los modelos, contratos, servicios HTTP y persistencia SwiftData.
- `Tests/` contiene pruebas unitarias y dobles de red.
- [Configuración del proyecto](docs/setup.md), [núcleo local y recuperación](docs/local-core.md) y [plan de pruebas](docs/test-plan.md).
