# F4 · Experiencia de usuario e interoperabilidad

**F4 verificada en simuladores.** Se completaron B08 y B09 para los destinos disponibles y se entregaron los dos ejemplos JSON y las veinte capturas. Las comprobaciones físicas pendientes se trasladan a la validación del MVP.

## Base y alcance

El árbol inicial estaba limpio en `feature/mvp-local-first`, en el cierre documental de F3 `71d4c12537e38c35e83e2cd166ce355f9539fcb4`. La base de `main` era `b827c4a20348d6da61929d122c55b746e5644484`. Entorno local macOS 26.7.3, Xcode 27.2 (27B52), Swift 6.4.2, runtime iOS 27.2. El usuario aprobó técnicamente F3 y trasladó sus casos físicos pendientes. El [informe de F3](F3-report.md) conserva el estado de cada prueba.

## Cambios y criterios

| Criterio | Cambios y comprobación |
| --- | --- |
| A01 · Rectificación | El editor ofrece una opción explícita para corregir tipo, equipo, punto obligatorio y participantes de sustitución. Se conservan UUID, secuencia, periodo e instante. El estado estructural reemplazado queda en `corrections`. Se revalida la secuencia completa y la escritura revierte si un cambio invalida una sustitución posterior o un vínculo. |
| A02 · Penaltis | Sugerencias entre acciones vigentes compatibles del mismo equipo y periodo desde cualquiera de los registros. La captura sigue confirmando inmediatamente en local. El operador selecciona el vínculo. El cómputo canónico cuenta una sola vez cuando ambos registros pertenecen al mismo vínculo. |
| A03 · Identidad propia | El perfil local conserva su UUID al renombrar o editar la plantilla. Cada partido usa un UUID distinto para la instantánea del equipo. `teams.home.profileId` y `teams.away.profileId` reflejan esa distinción. Las filas previas se leen con `null` si no existe referencia fiable. |
| A04 · Rendimiento | Se mantiene la reconstrucción en secuencia completa. Medir su coste en F5 con una carga representativa. |
| B08 · Historial y exportación | El historial abre el detalle durable. La exportación canónica usa la revisión confirmada, permite listas parciales y prepara el fichero atómicamente. Compartir y Archivos usan servicios del sistema. El adaptador legado emite el DTO verificado y advierte omisiones antes de preparar el fichero. |
| B09 · Captura adaptable | Cabecera persistente con reloj y marcador, equipo y botones de captura en el área de trabajo, recientes laterales con ancho suficiente y corrección directa del último evento en diseño estrecho. Selector de campo orientado con geometría fija y alternativa de celda. La sustitución conserva la selección en dos pasos. |

## Comandos y evidencias

Se usó `xcodebuild -project SoccerTagiPad.xcodeproj -scheme SoccerTagiPad` con `-destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build`. XCTest seleccionó iPhone 17 e iPad Air 11 pulgadas (M4) por ID, con `-parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test`, derived data temporal y `-resultBundlePath`. La [guía del entorno](../../development/environment.md) documenta la selección de destinos.

| Destino | Resultado de referencia | Evidencia |
| --- | --- | --- |
| iOS genérico | Compilación superada | `baseline-ios.log` |
| iPhone 17 e iPad Air 11 pulgadas (M4) simulados | 44/44 por destino, sin fallos ni omisiones | `baseline.xcresult` |

| Comprobación de F4 | Resultado observado | Evidencia |
| --- | --- | --- |
| Compilación genérica iOS | Superada, con orientaciones de iPhone e iPad verificadas en el Info.plist compilado | `f4-build-ios.log` |
| iPhone 17 · iOS 27.2 | 52/52, cero fallos y cero omisiones. Se comprobó la rotación con borrador, la rectificación del equipo del gol y la cancelación en Archivos. | `f4-release.xcresult` y `f4-release-sim.log` |
| iPad Air 11 pulgadas (M4) · iOS 27.2 | 52/52, cero fallos y cero omisiones. El recorrido en horizontal conservó campo, recientes, reloj y marcador. | `f4-release.xcresult` y `f4-release-sim.log` |

Las iteraciones de prueba conservaron los fallos de orientación del recorte de XCTest y de interacción con la fila de rectificación. La captura usa la pantalla completa del simulador y normaliza su orientación. La acción de rectificar ocupa la fila completa. Los recorridos finales verificaron la rectificación del equipo de un gol y la cancelación en Archivos.

Las evidencias voluminosas de F4 se conservan en `.verification-local/F4/`, fuera de Git. Los recorridos usaron datos sintéticos, almacenes aislados y bloqueo HTTP. Los JSON de ejemplo se escriben por el generador real y se adjuntan a XCTest. La proyección legada pierde tipos sin equivalencia, coordenadas y procedencia, dirección, UUID, revisiones y rectificaciones, anulaciones y vínculos. La forma se valida con `MatchExportResponseDTO`. La importación web sigue por verificar.

## Ejemplos JSON

- El fichero canónico contiene 14 eventos de los 13 tipos, con equipo propio visitante, perfil estable, los dos sentidos, coordenadas de toque y celda, reentrada, un gol vinculado a penalti, una rectificación y una anulación. [JSON canónico generado por XCTest](F4-fixtures/soccertag-v1-example.json).
- La proyección del mismo partido contiene siete filas activas representables. Conserva los dorsales `09` y `14` como texto y el marcador canónico. [JSON legado generado por XCTest](F4-fixtures/soccertag-legacy-example.json).

## Reproducir el índice visual

Ejecutar `InteroperabilityUITests/testAdaptiveMatchEvidenceAndCancelExport` en ambos simuladores con `-resultBundlePath`. El runner espera la orientación de la ventana y comprueba que SoccerTag es la app en primer plano antes de generar cada captura. Para iPad usa el framebuffer del simulador completo, con la orientación de la imagen aplicada al PNG, porque el recorte de `XCUIApplication.screenshot()` se hizo en el eje nativo en la primera ejecución. Las capturas se hacen antes de abrir cualquier hoja del sistema.

```bash
xcrun xcresulttool export attachments --path "$resultado_visual" \
  --test-id 'InteroperabilityUITests/testAdaptiveMatchEvidenceAndCancelExport()' \
  --output-path .verification-local/F4/visual-attachments
xcrun xcresulttool export attachments --path "$resultado_suite" \
  --test-id 'LocalInteroperabilityTests/testExportIncludesEveryTypeCorrectionAndLegacyLossesWithoutMutatingMatch()' \
  --output-path .verification-local/F4/json-attachments
python3 docs/mvp/execution/extract-f4-evidence.py \
  .verification-local/F4/visual-attachments .verification-local/F4/json-attachments \
  .verification-local/F4/visual
```

El extractor comprobó las diez pantallas por destino y la orientación de los píxeles en los attachments de `f4-release.xcresult`. El índice local `visual/README.md` relaciona inicio, configuración, nuevo partido, directo, campo, sustitución, cronología, editor, detalle y exportación. `soccertag-f4-capturas.zip` incluye el índice y los 20 PNG. Se revisó visualmente el directo completo en ambos tamaños y que el selector de campo del iPad muestre todo el terreno y la opción numérica.

## Revisiones y límites

- `e55de3b` incluye interfaz adaptativa, correcciones, identidad local y exportación. `5f62471` verifica la rotación por la geometría de ventana. `f66e72c` corrige el área táctil de rectificar y el recorte de las capturas. `eb21049` mejora el ajuste de campo y selector numérico en la hoja de captura.
- `eb21049` es la revisión de aplicación de la suite y las capturas finales. La implementación, el informe y los ejemplos se publican en `origin/feature/mvp-local-first`.
- Las comprobaciones de UI se ejecutaron en iOS 27.2. El objetivo mínimo de compilación es iOS 17. El muestreo táctil de XCTest cubrió el botón de gol y una celda por número. Falta validar físicamente VoiceOver, todas las áreas táctiles y la legibilidad al aire libre.
- Las rectificaciones se escriben en un envelope dentro de la columna existente de atributos. F4 reabre filas anteriores. Usar una build de F4 o posterior para interpretar rectificaciones en almacenes ya actualizados.

## Validación física y fase siguiente

El [backlog](../../audit/implementation-backlog.md) registra el traslado de pruebas físicas. La medición prolongada, batería y temperatura, reinicio, almacenamiento lleno, cambio real de hora, conectividad y partido completo en iPad corresponden a F5. La validación manual de VoiceOver y la usabilidad física siguen pendientes de acceso y autorización. La compilación, las regresiones de integridad y los recorridos de captura, rectificación y exportación permiten recomendar el inicio de F5 tras aprobación expresa.
