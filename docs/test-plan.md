# Plan de pruebas iOS

Seguir la [guía del entorno](development/environment.md) para compilar sin firma y ejecutar `SoccerTagiPadTests` y `SoccerTagiPadUITests` en iPhone e iPad simulados. Usar stores temporales y transporte simulado. Los criterios de fases posteriores están en el [backlog](audit/implementation-backlog.md).

| Cobertura | Suite |
| --- | --- |
| Apertura fallida, preservación de archivos y auxiliares, fallo de lectura, rollback de reloj y logout, dos partidos y cuatro estados tras reapertura | [PersistenceIntegrityTests](../Tests/PersistenceIntegrityTests.swift) |
| Captura sin confirmación remota, fallo de guardado y reintento con el mismo UUID, estado de envío fallido, intenciones independientes y vuelta a directo sin reenvío | [PendingEventStoreTests](../Tests/PendingEventStoreTests.swift) |
| Sesión, cierre y recuperación básica de reloj | [SessionStoreTests](../Tests/SessionStoreTests.swift), [ActiveMatchStoreTests](../Tests/ActiveMatchStoreTests.swift) |
| Rutas, métodos y DTO de servicios legados con dobles HTTP | [MatchServiceTests](../Tests/MatchServiceTests.swift), [AuthDTOTests](../Tests/AuthDTOTests.swift), [ConfigurationTests](../Tests/ConfigurationTests.swift) |
| Alta autónoma y concurrente, identidad de jugadores, reloj por periodo, recuperación y cierre atómico en disco | [LocalCoreTests](../Tests/LocalCoreTests.swift) |
| Migración repetida e interrumpida, huérfanos, datos inválidos y preservación de archivos originales | [LegacyMigrationTests](../Tests/LegacyMigrationTests.swift) |
| Matriz de captura de 13 eventos, intención, rollback, reloj, proyección, vínculos de penalti, corrección y carga de 240 eventos | [LocalTaggingTests](../Tests/LocalTaggingTests.swift) |
| Inicio limpio sin login, captura, anulación, segundo plano, terminación de proceso, recuperación y corrección tras el cierre con HTTP interceptado | [AutonomousMatchUITests](../UITests/AutonomousMatchUITests.swift) |
| Rectificaciones anteriores, enlaces en ambos órdenes, identidad persistente de equipo, contrato canónico y legado, escritura fallida y reapertura | [LocalInteroperabilityTests](../Tests/LocalInteroperabilityTests.swift) |
| Captura adaptable, rotación con borrador, tamaño de texto de accesibilidad, objetivos táctiles muestreados, capturas y cancelación de Archivos | [InteroperabilityUITests](../UITests/InteroperabilityUITests.swift) |
| Partido visitante completo, 13 tipos, recuperación de proceso y guardado fuera de la app | [MVPMatchUITests](../UITests/MVPMatchUITests.swift) |
| Partido sintético distribuido, cierre durable, proyección y cargas de 250, 500 y 1.000 | [MVPValidationTests](../Tests/MVPValidationTests.swift) |

Registrar resultados por destino con `xcresulttool`. La suite integra SwiftData sobre disco, coordinadores, transporte de prueba y recorridos SwiftUI. La [matriz física de F3](mvp/execution/F3-physical-matrix.md) y el [backlog](audit/implementation-backlog.md) registran los casos trasladados a F4/F5. [Resultados F1](mvp/execution/F1-report.md) · [Resultados F2](mvp/execution/F2-report.md) · [Resultados F4](mvp/execution/F4-report.md).

## Contrato y evidencias de F5

Validar el contrato y el partido sintético con Python en un entorno separado. El validador comprueba tanto JSON Schema como las invariantes entre registros.

```bash
python3 -m venv .verification-local/schema
.verification-local/schema/bin/python -m pip install 'jsonschema==4.23.0'
.verification-local/schema/bin/python scripts/validate-soccertag-export.py \
  docs/audit/local-data-contract.md \
  docs/mvp/execution/F4-fixtures/soccertag-v1-example.json
.verification-local/schema/bin/python scripts/validate-soccertag-export.py \
  docs/mvp/execution/F5-fixtures/representative.soccertag-v1.json \
  --legacy docs/mvp/execution/F5-fixtures/representative.soccertag-legacy.json
```

`MVPValidationTests` produce el partido representativo y las métricas de almacenamiento como attachments de XCTest. Extraerlos con `xcrun xcresulttool export attachments` y `scripts/collect-soccertag-xctest.py`. El recorrido de Archivos puede cotejarse con `scripts/collect-soccertag-simulator-export.py` y `scripts/compare-soccertag-store.py`. Los resultados por dispositivo y la ubicación de las capturas se detallan en el [informe F5](mvp/execution/F5-report.md).
