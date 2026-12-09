# Instalación y verificación de SoccerTag MVP 1.0

## Requisitos y versión

El producto es **SoccerTag 1.0 (build 1)**. El identificador de instalación sigue siendo `com.nimpedrojo.SoccerTagiPad`. El scheme compartido es `SoccerTagiPad`. El destino mínimo del paquete es iOS/iPadOS 17.0. Consultar el [informe de validación](execution/F5-report.md) para los sistemas realmente ejercitados. Los dispositivos no necesitan cuenta en SoccerTag ni conexión durante el registro de un partido.

## Simulador

Desde el checkout de la rama de desarrollo con el Xcode completo activo y un runtime de iOS instalado:

```bash
xcodebuild -version
xcrun simctl list runtimes
xcodebuild -project SoccerTagiPad.xcodeproj -scheme SoccerTagiPad \
  -configuration Release -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO build
soccertag_destination=$(python3 scripts/ios-simulator-destination.py iPad)
mkdir -p .verification-local/F5
xcodebuild -project SoccerTagiPad.xcodeproj -scheme SoccerTagiPad \
  -destination "$soccertag_destination" -parallel-testing-enabled NO \
  -resultBundlePath .verification-local/F5/local-test.xcresult CODE_SIGNING_ALLOWED=NO test
```

Para iPhone, usar `iPhone` en el selector. Usar un `resultBundlePath` nuevo en cada ejecución. El [plan de pruebas](../test-plan.md) identifica las suites y los almacenes sintéticos. Abrir la app instalada por XCTest desde el simulador para una exploración manual o usar el mismo scheme con Run. Los recorridos automatizados activan un almacén independiente y un bloqueo HTTP desde el runner Debug.

## Dispositivo de piloto autorizado

La variante Debug **SoccerTag F5 1.0 (105)** usa otro identificador y otro contenedor. La instalación habitual conserva sus partidos. Registrar el SHA de la revisión aprobada y el destino físico antes de instalar. El Mac debe disponer de un equipo de desarrollo con firma válida y el dispositivo debe estar emparejado, desbloqueado y con Modo de desarrollador activado. El operador autoriza los cambios de configuración en iPadOS.

```bash
soccertag_revision=$(git rev-parse --short HEAD)
soccertag_physical=".verification-local/F5/physical-$soccertag_revision"
python3 scripts/prepare-soccertag-physical-validation.py "$soccertag_revision" "$soccertag_physical"
soccertag_device='<UDID del dispositivo autorizado>'
xcodebuild -project "$soccertag_physical/SoccerTagiPad.xcodeproj" \
  -scheme SoccerTagiPad -configuration Debug -destination "platform=iOS,id=$soccertag_device" \
  -derivedDataPath .verification-local/F5/physical-build -allowProvisioningUpdates \
  -allowProvisioningDeviceRegistration build
xcrun devicectl device install app --device "$soccertag_device" \
  .verification-local/F5/physical-build/Build/Products/Debug-iphoneos/SoccerTagiPad.app
```

Para automatizar con el mismo identificador aislado, sustituir `build` por `test`, añadir `-parallel-testing-enabled NO -resultBundlePath <ruta-nueva>` y seleccionar `SoccerTagiPadTests/MVPValidationTests` y `SoccerTagiPadUITests/MVPMatchUITests`. Usar contenido sintético y dejar el paquete habitual en su sitio. El [protocolo de piloto](pilot-checklist.md) describe la prueba física en modo avión y el guardado en Archivos.

## Datos y exportación

Al ver un error de apertura, conservar el almacén, sus auxiliares y cualquier copia que indique la app. Para revisar resultados, guardar el JSON canónico en una carpeta local de Archivos y verificarlo con el [esquema v1](../contracts/soccertag-v1.schema.json) y `scripts/validate-soccertag-export.py`. La opción legada muestra las pérdidas antes de compartir. Conservar el JSON canónico como artefacto de interoperabilidad.
