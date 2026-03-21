# Run Locally

## Requisitos

- Xcode 15 o superior con soporte SwiftData
- simulador de iPad disponible

## Abrir el proyecto

1. Abre [SoccerTagiPad.xcodeproj](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/SoccerTagiPad.xcodeproj)
2. Selecciona el scheme `SoccerTagiPad`
3. Elige un simulador iPad
4. Ejecuta `Run`

## Configuracion base

La `baseURL` inicial esta definida en [AppConfiguration.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Domain/Config/AppConfiguration.swift).

Por defecto apunta a:

```text
https://soccertag.pedrolafuente.com
```

Ajustala segun el backend real que quieras usar.

## Tests

1. Selecciona el scheme `SoccerTagiPad`
2. Ejecuta `Product > Test`

Tests incluidos:

- configuracion base
- persistencia de sesion
- decoding de DTO documentado

## Limite de verificacion en este entorno

En esta maquina no ha sido posible ejecutar `xcodebuild` porque no hay Xcode activo, solo Command Line Tools. El proyecto se deja preparado para abrirse y compilarse en Xcode.
