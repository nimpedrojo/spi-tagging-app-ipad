# Setup

## Requisitos

- macOS con Xcode completo instalado
- iPad simulator disponible en Xcode
- cuenta/equipo de firma en Xcode si se quiere ejecutar en un iPad físico
- acceso a un backend SoccerTag compatible con los endpoints documentados en [current-backend-contract.md](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/docs/current-backend-contract.md)

## Activar Xcode correctamente

La compilación con `xcodebuild` requiere que `xcode-select` apunte a Xcode, no a Command Line Tools:

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
xcodebuild -version
```

## Configurar la app

La `baseURL` vive en [AppConfiguration.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Domain/Config/AppConfiguration.swift). El valor por defecto actual apunta a producción: `https://soccertag.pedrolafuente.com`.

## Abrir y ejecutar

```bash
open SoccerTagiPad.xcodeproj
```

En Xcode:

1. Selecciona el scheme `SoccerTagiPad`.
2. Selecciona un simulador iPad o un iPad físico conectado.
3. Ejecuta `Run`.

## Compatibilidad de sistema

El proyecto tiene `IPHONEOS_DEPLOYMENT_TARGET = 17.0`, así que puede ejecutarse en dispositivos con `iOS/iPadOS 17.0` o superior, incluido un iPad de 8.ª generación con `iPadOS 18.3.1`.

Si falla la ejecución en dispositivo físico, el problema probable ya no es la versión del sistema sino la firma (`Signing & Capabilities`), la confianza del dispositivo o el provisioning profile.

## Ejecutar tests

Desde terminal:

```bash
xcodebuild test \
  -project SoccerTagiPad.xcodeproj \
  -scheme SoccerTagiPad \
  -destination 'platform=iOS Simulator,name=iPad Pro (11-inch) (4th generation)'
```

Si el simulador concreto no existe, cambia el destino por uno instalado en tu máquina.
