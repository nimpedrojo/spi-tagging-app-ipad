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

Registrar resultados por destino con `xcresulttool`. La suite integra SwiftData sobre disco, coordinadores, transporte de prueba y recorridos SwiftUI. La [matriz física de F3](mvp/execution/F3-physical-matrix.md) y el [backlog](audit/implementation-backlog.md) registran los casos trasladados a F4/F5. [Resultados F1](mvp/execution/F1-report.md) · [Resultados F2](mvp/execution/F2-report.md) · [Resultados F4](mvp/execution/F4-report.md).
