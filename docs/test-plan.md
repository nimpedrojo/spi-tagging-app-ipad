# Plan de pruebas iOS

Seguir la [guía del entorno](development/environment.md) para compilar sin firma y ejecutar `SoccerTagiPadTests` en iPhone e iPad simulados. Usar stores temporales y transporte simulado. Los criterios de fases posteriores están en el [backlog](audit/implementation-backlog.md).

| Cobertura | Suite |
| --- | --- |
| Apertura fallida, preservación de archivos y auxiliares, fallo de lectura, rollback de reloj y logout, dos partidos y cuatro estados tras reapertura | [PersistenceIntegrityTests](../Tests/PersistenceIntegrityTests.swift) |
| Captura sin confirmación remota, fallo de guardado y reintento con el mismo UUID, estado de envío fallido, intenciones independientes y vuelta a directo sin reenvío | [PendingEventStoreTests](../Tests/PendingEventStoreTests.swift) |
| Sesión, cierre y recuperación básica de reloj | [SessionStoreTests](../Tests/SessionStoreTests.swift), [ActiveMatchStoreTests](../Tests/ActiveMatchStoreTests.swift) |
| Rutas, métodos y DTO de servicios legados con dobles HTTP | [MatchServiceTests](../Tests/MatchServiceTests.swift), [AuthDTOTests](../Tests/AuthDTOTests.swift), [ConfigurationTests](../Tests/ConfigurationTests.swift) |

Registrar resultados por destino con `xcresulttool`. La suite integra SwiftData sobre disco y el coordinador de directo. Las pruebas de layout de SwiftUI, accesibilidad, dispositivo físico y recorrido completo se planifican en F4/F5. [Resultados de F1](mvp/execution/F1-report.md).
