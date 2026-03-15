# Test Plan

## Cobertura actual útil

Las pruebas existentes validan comportamiento concreto del MVP:

- sesión
  - persistencia y recarga
  - borrado de sesión
  - mapeo de `AuthSession` a persistencia local
- servicios de partido
  - creación de partido
  - registro de evento
  - undo último evento
  - export de partido
  - validación de endpoint, método HTTP y body donde aplica
- partido activo
  - restauración tras relanzar
  - acumulado de tiempo
  - restauración tras background
  - no reinicio accidental del tiempo al reanudar
- cola offline
  - evento queda pendiente si falla la red
  - reintento posterior exitoso
  - persistencia de pendientes tras recrear el store

## Tests actuales

- [SessionStoreTests.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Tests/SessionStoreTests.swift)
- [MatchServiceTests.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Tests/MatchServiceTests.swift)
- [ActiveMatchStoreTests.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Tests/ActiveMatchStoreTests.swift)
- [PendingEventStoreTests.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Tests/PendingEventStoreTests.swift)
- [ConfigurationTests.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Tests/ConfigurationTests.swift)
- [AuthDTOTests.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Tests/AuthDTOTests.swift)

## Qué no está cubierto todavía

- UI tests de navegación y formularios
- integración real contra un backend levantado en entorno controlado
- pruebas de rendimiento con secuencias largas de eventos
- validación con conectividad inestable real en dispositivo

## Prioridad de ejecución

1. Unit tests actuales en cada cambio de lógica.
2. Prueba manual del flujo completo en simulador iPad.
3. Prueba en dispositivo físico con red degradada antes de uso en campo.
