# SoccerTag iPad

Cliente iPadOS en SwiftUI para registrar partidos sobre el backend existente de SoccerTag, usando solo contratos backend verificados en la documentación del propio repositorio.

## Estado actual

La app implementa una primera versión usable para:

- iniciar sesión con `POST /api/login`
- configurar datos mínimos locales del equipo
- crear un partido
- mantener un partido activo con cronómetro persistente
- registrar eventos simples
- deshacer el último evento
- listar partidos
- conservar eventos pendientes y reintentarlos si falla la red

No implementa funcionalidades no verificadas en el backend actual. Los huecos quedan documentados en `docs/`.

## Estructura

- `App/`: entry point y composición de dependencias
- `Application/`: stores de sesión, partido activo y cola offline
- `Domain/`: contratos, DTOs, modelos y servicios
- `Infrastructure/`: red, persistencia SwiftData y mapeos
- `Presentation/`: vistas SwiftUI y view models
- `Tests/`: pruebas unitarias y mocks
- `docs/`: documentación técnica y gaps verificados

## Documentación principal

- [setup.md](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/docs/setup.md)
- [architecture-overview.md](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/docs/architecture-overview.md)
- [test-plan.md](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/docs/test-plan.md)
- [known-limitations.md](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/docs/known-limitations.md)
- [next-steps.md](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/docs/next-steps.md)

## Verificación

En esta máquina no se ha podido ejecutar `xcodebuild` porque `xcode-select` sigue apuntando a `/Library/Developer/CommandLineTools` y no a una instalación completa de Xcode. Sí se ha validado que [project.pbxproj](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/SoccerTagiPad.xcodeproj/project.pbxproj) es sintácticamente correcto con `plutil -lint`.
