# Setup

## Requisitos

- macOS con Xcode completo instalado
- iPad simulator disponible en Xcode
- acceso a un backend SoccerTag compatible con los endpoints documentados en [current-backend-contract.md](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/docs/current-backend-contract.md)

## Activar Xcode correctamente

La compilación con `xcodebuild` requiere que `xcode-select` apunte a Xcode, no a Command Line Tools:

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
xcodebuild -version
```

## Configurar la app

La `baseURL` vive en [AppConfiguration.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Domain/Config/AppConfiguration.swift). Antes de probar en local, ajusta ese valor al backend disponible.

## Abrir y ejecutar

```bash
open SoccerTagiPad.xcodeproj
```

En Xcode:

1. Selecciona el scheme `SoccerTagiPad`.
2. Selecciona un simulador iPad.
3. Ejecuta `Run`.

## Ejecutar tests

Desde terminal:

```bash
xcodebuild test \
  -project SoccerTagiPad.xcodeproj \
  -scheme SoccerTagiPad \
  -destination 'platform=iOS Simulator,name=iPad Pro (11-inch) (4th generation)'
```

Si el simulador concreto no existe, cambia el destino por uno instalado en tu máquina.
