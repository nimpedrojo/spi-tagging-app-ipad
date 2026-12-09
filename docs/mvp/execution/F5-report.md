# F5 · Validación integral y preparación de release

**Decisión: APTO PARA PILOTO CONTROLADO.** La compilación Release, los recorridos offline, la comparación de persistencia y el contrato respaldan un piloto con datos sintéticos. La salida a release requiere completar la matriz física, verificar iOS 17.0 en ejecución y resolver la validación de CI y distribución indicadas más abajo.

## Base y alcance

El árbol inicial estaba limpio en `feature/mvp-local-first`, en el cierre de F4 `daeec03f3b01248a344a8b9e57e433e896c395c6`. La referencia inicial de `main` era `b827c4a20348d6da61929d122c55b746e5644484`. Entorno local macOS 26.7.3, Xcode 27.2 (27B52), Swift 6.4.2 y simuladores iOS 27.2. Se conservó el alcance funcional. Las modificaciones de aplicación se limitaron a metadatos de lanzamiento y accesibilidad de controles de captura y alta.

## Resultados reproducibles

| Destino | Resultado observado | Evidencia |
| --- | --- | --- |
| Línea base F4, iOS genérico | Compilación superada | `baseline-ios.log` |
| Línea base F4, iPhone 17 e iPad Air 11 pulgadas (M4) | 52/52 en cada simulador, sin fallos ni omisiones. | `baseline.xcresult` |
| Release iOS genérico · `07635ae` | Compilación superada. El binario y el Info.plist indican mínimo 17.0, SDK 27.2, nombre SoccerTag, versión 1.0, build 1 e icono compilado. | `release-ios-final.log`, `vtool -show-build` y comprobación del paquete |
| iPhone 17 · iOS 27.2 · `788150c` | 55/55, cero fallos y cero omisiones. Recorrido de partido y guardado en Archivos superados. | `f5-iphone-final.xcresult`, `iphone-final-ui/` |
| iPad Air 11 pulgadas (M4) · iPadOS 27.2 · `cf71b80` | 55/55, cero fallos y cero omisiones. Recorrido de partido y guardado en Archivos superados. | `f5-ipad-candidate.xcresult`, `ipad-ui/` |
| Regresión de `84b8b1f`, ambos simuladores locales en 27.2 | 55/55 en cada destino, cero fallos y cero omisiones. | `f5-84b8b1f.xcresult` |
| iPad de 8.ª generación · iPadOS 26.5 · variante aislada 1.0 (105), `ea1b339` | 2/2 pruebas de motor, persistencia, exportación y cargas. El primer recorrido UI llegó a la preparación y falló al localizar el selector de lado en iPadOS 26.5. | `f5-ipad-physical.xcresult`, logs privados |
| Mismo iPad, `cf71b80` | El recorrido de captura, recuperación, cierre e Historial llegó a Archivos. XCTest falló al localizar el proveedor local en la barra lateral, por lo que guardar físicamente queda pendiente. | `f5-ipad-physical-ui.xcresult` |
| Mismo iPad, `fe97612` | La repetición con el selector de barra lateral perdió la conexión con la aplicación durante la configuración de plantilla. El iPad dejó de estar disponible para otra repetición. | `f5-ipad-physical-final.xcresult` |

La firma física se preparó bajo el identificador de pruebas `com.nimpedrojo.SoccerTagiPad.F5Validation`. El operador desbloqueó el iPad, activó Modo de desarrollador y confirmó modo avión por USB. El reinicio de preparación precedió a la instalación del candidato. El iPhone físico conserva sus resultados históricos de F3. F5 contó con autorización de instalación para el iPad. Las pruebas de fallo de disco y cambios UTC se hicieron mediante inyección y fixtures.

### Recorrido y coherencia de datos

El recorrido desde un almacén limpio configuró plantilla, creó como visitante, registró los 13 tipos, usó toque y celda, seleccionó el rival y comprobó el retorno al propio, asoció un penalti, identificó una roja, rectificó una zona, anuló una captura y reintrodujo un jugador. Después del cierre forzado recuperó el reloj, pasó a 2T con orientación invertida, cerró y volvió a abrir el partido desde Historial. En ambos simuladores se cotejó el marcador de UI 0–1 con el expediente cerrado en disco y con el JSON recuperado del proveedor local de Archivos. Coincidieron 14 eventos, revisión 27, identificadores, tiempos, equipos, plantilla, rectificación, anulación y vínculo.

El [esquema Draft 2020-12](../../contracts/soccertag-v1.schema.json) valida la forma canónica. El validador semántico comprueba las referencias, el reloj confirmado, los periodos, el orden, la geometría, los vínculos, las revisiones y el marcador. Se verificaron el ejemplo de auditoría, el de F4 y el [partido de 96 eventos](F5-fixtures/representative.soccertag-v1.json), generado con el repositorio y exportador reales más un reloj inyectado. Sus dos periodos duraron 1.800.000 ms cada uno, con orientaciones derecha e izquierda y marcador 1–2. Las comprobaciones negativas rechazaron una secuencia duplicada, una zona incoherente, un vínculo inexistente y un campo obligatorio ausente. La [proyección legada](F5-fixtures/representative.soccertag-legacy.json) conserva 45 filas representables, alineación inicial y marcador. Las [pérdidas observadas](F5-fixtures/legacy-losses.txt) incluyen tipos sin equivalencia, anulaciones, direcciones, coordenadas, identidades, revisiones y vínculos. La forma del DTO y la proyección se verificaron con datos sintéticos. La importación web queda pendiente de un consumidor de prueba autorizado.

### Rendimiento

Muestras de escritura por evento tomadas con `ContinuousClock` alrededor de borrador, captura, reconstrucción y commit. Percentiles por rango más cercano. La reapertura comprende abrir SwiftData y leer la cronología durable. La exportación incluye lectura de instantánea, serialización y escritura atómica en un directorio externo al store. El tamaño suma el archivo SQLite y los auxiliares disponibles, que varían con los checkpoints WAL. Los tamaños no representan una tasa lineal por evento.

| Destino | Eventos | p50 ms | p95 ms | Máx. ms | Reapertura ms | Export ms | Store bytes | JSON bytes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| iPhone 17 simulado | 250 | 6,74 | 15,33 | 22,03 | 24,21 | 15,61 | 2.676.928 | 162.827 |
| iPhone 17 simulado | 500 | 11,24 | 18,83 | 32,92 | 36,91 | 25,63 | 1.691.720 | 323.569 |
| iPhone 17 simulado | 1.000 | 17,13 | 27,05 | 41,93 | 39,40 | 42,64 | 512.296 | 645.472 |
| iPad Air simulado | 250 | 5,70 | 10,54 | 77,42 | 27,04 | 13,66 | 2.714.008 | 162.827 |
| iPad Air simulado | 500 | 9,75 | 18,31 | 45,88 | 41,58 | 33,11 | 1.559.880 | 323.569 |
| iPad Air simulado | 1.000 | 19,34 | 30,06 | 47,61 | 55,15 | 45,61 | 4.480.000 | 645.472 |
| iPad físico (8.ª gen.) | 250 | 9,28 | 15,79 | 27,35 | 33,73 | 30,86 | 2.660.448 | 162.827 |
| iPad físico (8.ª gen.) | 500 | 16,45 | 29,24 | 41,90 | 42,61 | 51,95 | 1.559.880 | 323.569 |
| iPad físico (8.ª gen.) | 1.000 | 30,85 | 56,36 | 76,11 | 75,83 | 91,91 | 4.500.600 | 645.472 |

El p95 físico creció de 15,79 a 56,36 ms al pasar de 250 a 1.000 eventos, coherente con la reconstrucción acumulada. A04 conserva el motor actual. Falta medir latencia táctil y rendimiento durante un partido prolongado real. La telemetría de inicio del recorrido UI físico registró 25 % de batería, carga por USB y temperatura nominal. No se obtuvo una lectura final del mismo recorrido para calcular descarga o evolución. Las cifras de XCTest corresponden a un almacén sintético y no miden usabilidad de banda.

## Compatibilidad y riesgos de distribución

- El SDK de Release y el deploy mínimo se comprobaron en los artefactos compilados. Apple anunció compatibilidad de Xcode 27.2 con simuladores iOS 17 o posterior, pero `xcodebuild -downloadPlatform iOS -buildVersion 17.0` devolvió no disponible para las variantes arm64 y universal. Queda pendiente ejecutar iOS 17.0. [Compatibilidad oficial de Xcode](https://developer.apple.com/xcode/system-requirements).
- La configuración Release no incluye la bandera del almacén sintético ni excepciones ATS. El arranque del MVP compone el repositorio local. Los servicios legados conservan su código de transición fuera de esa composición. Los recorridos usaron datos sintéticos, bloqueo HTTP y una copia de store aislada. El JSON se comparte por acción explícita del operador.
- El activo compilado referencia el icono existente de 1024 × 1024. El PNG fuente tiene canal alfa y 609.018 píxeles que no son totalmente opacos. Validar un icono de distribución antes de subir una build. La prueba local de compilación no valida App Store Connect. [Configuración de iconos](https://developer.apple.com/documentation/xcode/configuring-your-app-icon) · [Validación de alfa de Apple DTS](https://developer.apple.com/forums/thread/795411).

## Integración continua

El workflow usa la imagen alojada `xcode-27` y selecciona su Xcode 27.2, la misma versión verificada localmente. Consulta simuladores disponibles por familia y comprueba Release y el deployment mínimo. Los fallos de build, XCTest y esquema se propagan. La configuración de F5 comprueba además el JSON generado dentro de la ejecución. [Imagen oficial del runner](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md).

| Revisión y ejecución | Resultado observado |
| --- | --- |
| `c0690ee` · [48347409589](https://github.com/nimpedrojo/spi-tagging-app-ipad/actions/runs/48347409589) | Fallida. Release iPhone superada, dos fallos de XCTest de interfaz y job iPad cancelado. |
| `ea1b339` · [48351572127](https://github.com/nimpedrojo/spi-tagging-app-ipad/actions/runs/48351572127) | Fallida en ambos destinos. Release superada. XCTest falló en navegación nativa, cancelación de Archivos y una consulta ambigua del marcador. |
| `788150c` · [48353364927](https://github.com/nimpedrojo/spi-tagging-app-ipad/actions/runs/48353364927) | Fallida. |
| `fe97612` · [48354363482](https://github.com/nimpedrojo/spi-tagging-app-ipad/actions/runs/48354363482) | Fallida. Xcode alojado 27.1, iPhone Duo 27.1 e iPad (A16) 27.2. El botón nativo de retroceso aparecía en una barra distinta en iPhone. iPad devolvió a la vez el marcador del selector que se cerraba y el de captura. También se observó un fallo al terminar un proceso de la app en el runner iPad. |
| `84b8b1f` · [48405651127](https://github.com/nimpedrojo/spi-tagging-app-ipad/actions/runs/48405651127) | Fallida. Release superada en ambos jobs. En el iPhone Duo 27.1 la ventana conservó dimensiones verticales al solicitar rotación y otra consulta AX agotó su tiempo. El job iPad se canceló durante XCTest. |
| `07635ae` · [48412205127](https://github.com/nimpedrojo/spi-tagging-app-ipad/actions/runs/48412205127) | Lanzada con Xcode 27.2 explícito. Resultados por destino pendientes. |

La revisión `84b8b1f` localiza el botón nativo por identificador y espera el valor exacto del marcador en lugar de exigir una sola coincidencia durante la transición. Mantiene el guardado y la cancelación reales en la suite.

## Evidencias y protocolo

Los bundles, logs y datos sintéticos se conservan en `.verification-local/F5/`, excluidos de Git. Los archivos con `private` incluyen diagnóstico del destino local. Se conserva en Git el esquema, el partido representativo y el [protocolo físico](../pilot-checklist.md). La [matriz](../validation-matrix.md) relaciona criterios y estado comprobado.

- `capturas/README.md` y `soccertag-f5-capturas.zip` contienen el índice y 20 capturas sintéticas verificadas, diez de iPhone vertical y diez de iPad horizontal. Las capturas proceden de `InteroperabilityUITests` en los dos bundles de simulador de la tabla.
- `iphone-final-ui/` e `ipad-ui/` contienen cada JSON guardado externamente y una copia de su store sintético. Se verificaron con `validate-soccertag-export.py` y `compare-soccertag-store.py`.
- `benchmarks/` contiene los JSON de medición extraídos de XCTest para ambos simuladores y el iPad físico.
- Las comprobaciones que siguen pendientes incluyen VoiceOver físico, bloqueo del iPad durante el partido, reinicio con un partido abierto, cambio real de hora, dispositivo de laboratorio para disco lleno, alternancia de red y partido prolongado de 60 minutos con mediciones táctiles, térmicas y de batería. El protocolo recoge pasos reproducibles y condiciones de aceptación.

## Cambios publicados

Rama `feature/mvp-local-first`. `c0690ee` actualiza CI, `ea1b339` incorpora validación, esquema y fixtures generados, `cf71b80` corrige el selector de lado y verifica el reloj activo antes de la terminación, `788150c` recupera el fichero guardado por el simulador, `fe97612` identifica el proveedor local en la barra lateral de iPad, `84b8b1f` ajusta los selectores de accesibilidad de XCTest y `07635ae` selecciona Xcode 27.2 en el runner oficial. El informe y la matriz se publican en el commit documental de cierre.
