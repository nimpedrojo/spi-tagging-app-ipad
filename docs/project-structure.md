# Project Structure

## Carpetas

- `App/`
  - entry point SwiftUI
  - composition root
  - navegacion principal
- `Presentation/`
  - vistas SwiftUI y view models ligeros
- `Application/`
  - stores y coordinacion de casos basicos de sesion
- `Domain/`
  - entidades simples, errores, contratos
- `Infrastructure/`
  - HTTP, SwiftData, configuracion y repositorios locales
- `Resources/`
  - assets
- `Tests/`
  - tests unitarios basicos
- `docs/`
  - decisiones y guias de arranque

## Targets

- `SoccerTagiPad`
  - app iPadOS SwiftUI
- `SoccerTagiPadTests`
  - tests unitarios

## Flujo base

1. `SoccerTagiPadApp` crea `AppDependencies`.
2. `RootView` decide entre acceso placeholder y menu placeholder segun `SessionStore`.
3. `SessionStore` persiste y recupera `StoredSession` desde SwiftData.
4. `APIClient` expone primitives HTTP simples y un metodo de login basado solo en el contrato documentado.
