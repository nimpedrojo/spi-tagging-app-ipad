# Entorno de desarrollo iOS

SoccerTag usa el proyecto `SoccerTagiPad.xcodeproj`, el scheme compartido `SoccerTagiPad` con los targets XCTest `SoccerTagiPadTests` y `SoccerTagiPadUITests`. El deployment target es iOS/iPadOS 17.0. El producto está configurado para iPhone e iPad.

## Entorno comprobado en F1

| Componente | Versión o destino |
| --- | --- |
| macOS | 26.7.3 (25G342), Apple Silicon |
| Xcode | 27.2 (27B52), `/Applications/Xcode.app/Contents/Developer` |
| Swift | Apple Swift 6.4.2, proyecto en modo Swift 5 |
| SDK | iOS e iOS Simulator 27.2, macOS 27.2 |
| CoreSimulator | runtime iOS 27.2 (24B8117), arm64 |
| Destinos de F1 | iPhone 17 e iPad Air 11-inch (M4), en el mismo runtime |

F1 instaló un único runtime mediante `xcodebuild`. CoreSimulator creó sus dispositivos predeterminados y se reutilizaron los dos anteriores. No se necesitó abrir Xcode ni instalar otros runtimes. Si el directorio activo apunta a Command Line Tools, seleccionar el Xcode completo mediante `xcode-select`. La consulta de CoreSimulator y los plugins de macros de Swift pueden necesitar ejecución fuera de un sandbox de agente.

```sh
sw_vers
xcode-select -p
xcodebuild -version
xcrun swift --version
xcodebuild -showsdks
xcodebuild -checkFirstLaunchStatus
xcrun simctl list runtimes
xcrun simctl list devices available
xcodebuild -project SoccerTagiPad.xcodeproj -scheme SoccerTagiPad -showdestinations
df -h .
```

Si falta un runtime y se usa Xcode 27.2 en Apple Silicon, instalarlo con el comando oficial. Para otra versión de Xcode, usar el runtime disponible compatible con ella y verificar sus destinos con `-showdestinations`.

```sh
xcodebuild -downloadPlatform iOS -buildVersion 27.2 -architectureVariant arm64
```

## Compilar y ejecutar pruebas

Usar un directorio temporal nuevo para resultados. Los destinos se seleccionan por nombre y versión de runtime comprobados. Un build genérico comprueba compilación iOS sin firma. XCTest inicia únicamente simuladores con datos sintéticos y dobles de red. El recorrido UI de F2 selecciona un store temporal nuevo por ejecución en la configuración Debug del simulador y bloquea HTTP dentro de la app. El resto de pruebas valida lógica, almacenamiento y servicios legados con dobles.

```sh
soccertag_results=$(mktemp -d "${TMPDIR:-/tmp}/soccertag-test.XXXXXX")
xcodebuild -project SoccerTagiPad.xcodeproj -scheme SoccerTagiPad \
  -destination 'generic/platform=iOS' -derivedDataPath "$soccertag_results/ios" \
  CODE_SIGNING_ALLOWED=NO build
xcodebuild -project SoccerTagiPad.xcodeproj -scheme SoccerTagiPad \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' \
  -destination 'platform=iOS Simulator,name=iPad Air 11-inch (M4),OS=27.2' \
  -derivedDataPath "$soccertag_results/simulator" \
  -resultBundlePath "$soccertag_results/tests.xcresult" \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test
xcrun xcresulttool get test-results summary --path "$soccertag_results/tests.xcresult"
```

GitHub Actions conserva la configuración histórica que pide un iPad Air 11-inch (M3) con iOS 18.6 en `macos-latest`. La adaptación del destino de CI y la validación física pertenecen a F5. No tomar el resultado de un destino genérico como prueba ejecutada en simulador o en dispositivo.
