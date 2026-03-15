# Known Limitations

## Backend

- No hay evidencia en el contrato actual de idempotencia real para eventos móviles.
- El cliente no recibe ni usa token de sesión; persiste solo los datos básicos devueltos por login.
- `Finalizar partido` limpia el estado local, pero el backend actual no demuestra un cierre formal de partido distinto del flujo de eventos/export.

## Offline

- Un reintento puede duplicar eventos si el servidor llegó a procesar el primer envío pero la respuesta no volvió al cliente.
- No existe reconciliación compleja entre eventos locales y export backend.
- No hay background tasks avanzadas; el reintento ocurre al abrir partido, al volver a foreground y de forma manual.

## UI y flujo

- La selección de jugador y zona depende de catálogos y de lo que el backend/export actual demuestra; no se han añadido reglas extra para validar combinaciones.
- El marcador visible proviene del export backend. El cliente no recalcula marcador por su cuenta.
- La pantalla en vivo concentra bastante coordinación en un único view model; sigue siendo aceptable para esta primera versión, pero es un punto de crecimiento conocido.

## Verificación pendiente

- En esta máquina no se ha podido verificar compilación ni ejecución de tests porque `xcodebuild` requiere una instalación completa de Xcode activa.
