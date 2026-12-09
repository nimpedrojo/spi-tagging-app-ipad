# F3 · Protocolo de validación física

Usar un iPad físico y un iPhone físico compatible. Registrar modelo, iOS, versión/build, SHA, estado de batería, conectividad y si se ejecuta por USB o sin cable. Usar una app de prueba con identificador independiente y equipos y dorsales sintéticos. Mantener el store real y la app habitual del usuario intactos. Registrar cada observación con hora y pasos ejecutados. El [informe de F3](F3-report.md) mantiene el estado por dispositivo. Los artefactos voluminosos viven fuera de Git.

## Preparación reproducible

1. Crear una copia de fuentes con `git archive <SHA>` en el área de evidencias. Configurar únicamente en esa copia el identificador de pruebas `com.nimpedrojo.SoccerTagiPad.F3Validation`, sufijos distintos para XCTest y XCUITest, equipo de desarrollo autorizado, display name `SoccerTag F3` y número de build `103`. Confirmar el identificador de la app firmada antes de instalar. No usar `uninstall`, `erase` ni el contenedor habitual.
2. Verificar Developer Mode, perfil de desarrollo, destino exacto y desbloqueo antes de instalar. En el teléfono de pruebas activar modo avión y comprobar Wi‑Fi y Bluetooth desactivados. Conservar USB para automatización cuando proceda.
3. Ejecutar el scheme `SoccerTagiPad` en destino físico por ID con `xcodebuild test -allowProvisioningUpdates -parallel-testing-enabled NO -resultBundlePath <ruta>`. Seleccionar `SoccerTagiPadTests/LocalTaggingTests`, `SoccerTagiPadTests/LegacyMigrationTests`, `SoccerTagiPadTests/LocalCoreTests` y `SoccerTagiPadUITests/AutonomousMatchUITests`. El recorrido XCUITest usa un store sintético por prueba y considera un intento HTTP un fallo. El circuito manual debe usar el contenedor aislado de la app de pruebas. Para repetirlo limpio, usar un identificador de validación distinto o un dispositivo de laboratorio. Mantener la app habitual.
4. Extraer `xcrun xcresulttool get test-results summary --path <ruta>` y los attachments del recorrido. Para el ensayo eléctrico, usar un equipo de laboratorio sin USB si se puede completar la medición sin alterar el teléfono personal. Registrar nivel de batería y estado térmico al inicio, en descanso y al final, con brillo y conectividad anotados. El bloque automatizado de 240 capturas informa tiempo total, p95 por captura y, en iPhone/iPad real, batería y estado térmico al inicio y al final. No usar una lectura cargando por cable como medida de descarga.

## Pasos y resultado esperado

| ID | Prueba física | Resultado esperado |
| --- | --- | --- |
| P01 | Instalar la variante de pruebas y abrir desde un almacén limpio. | Inicio sin sesión y sin registros sintéticos previos, app habitual intacta. |
| P02 | Activar modo avión, apagar Wi‑Fi y Bluetooth y arrancar/crear. | Operación local completa sin espera de red. Anotar confirmación del operador y si se usó bloqueo HTTP. |
| P03 | Crear como visitante. Iniciar 1T, pausar, terminar el periodo, iniciar 2T y cerrar. | Lados correctos, descanso sin captura, acumulado estable en pausa, inversión de orientación en 2T y cerrado en historial. |
| P04 | Capturar de forma sostenida los 13 tipos, con una secuencia rápida y 240 escrituras sintéticas. | Un UUID por intención, secuencias crecientes y recuento final conservado. |
| P05 | Capturar para rival y volver a propio. Guardar gol con zona, anular el último, editar autor/nota y registrar dos sustituciones con reentrada. | Atribución correcta, anulación lógica rastreable, edición del mismo ID, marcador y campo/banquillo coherentes. |
| P06 | Bloquear la pantalla durante el reloj en marcha, desbloquear y abrir directo. | Partido, eventos y tiempo monotónico conservados durante el mismo proceso. Si hubo relanzamiento, se solicita recuperación del tiempo confirmado. |
| P07 | Ir a Inicio en iOS y volver a la app antes de finalizar. | Se conserva el checkpoint y el partido. El estado del reloj es explícito. |
| P08 | Terminar la app por fuerza tras una captura y relanzar. | Recuperación explícita de reloj y conservación de último evento confirmado y anulación. |
| P09 | Reiniciar el dispositivo y abrir el partido guardado. | Se conservan revisión y eventos. El reloj no supone tiempo a partir de la hora UTC. |
| P10 | Probar el reloj con un cambio UTC. El cambio real de Ajustes requiere autorización del operador y posterior restauración. | No hay salto del tiempo deportivo en proceso. Tras reinicio se muestra el valor confirmado. |
| P11 | Interrumpir con Centro de control o una alerta de prueba del sistema y volver. | El borrador pendiente se conserva mientras viva el proceso. Las confirmaciones siguen guardadas. No se repiten eventos. |
| P12 | Reabrir tras 240 eventos. Comparar IDs, secuencias, jugador/equipo, marcadores y revisiones. | Integridad referencial y contenido idéntico tras reabrir. |
| P13 | Sembrar fixture legada en un entorno aislado y migrar dos veces, incluida una interrupción. | Se preserva el original. Incidencias y referencias se conservan sin duplicados. |
| P14 | Inyectar error de disco lleno durante commit. Probar disco físicamente lleno solo en dispositivo de laboratorio autorizado. | Falla explícitamente, la revisión no cambia y el reintento conserva el UUID. El teléfono personal no se llena artificialmente. |
| P15 | Alternar conectividad en captura, sin abrir aplicaciones de producción. | El flujo local sigue operativo sin duplicación ni cambios de historial. |
| P16 | Simular partido de dos periodos y repetir capturas durante una sesión representativa. Registrar p95, latencia percibida y crecimiento del almacén. | Respuesta y recuentos trazables de principio a fin. Una prueba rápida de carga no acredita por sí sola el partido real prolongado. |
| P17 | Registrar batería y estado térmico durante el partido representativo. | Diferencia de batería por intervalo con condiciones conocidas y evolución térmica. |
| P18 | Probar toque rápido, centro accesible de una zona, VoiceOver y texto ampliado. | Captura verificable, botones y términos accesibles, estado conocido y posibilidad de corregir. |
| P19 | Completar una simulación íntegra en el iPad físico con al menos 90 acciones representativas, los 13 tipos y dos periodos. Incluir pausa, reentrada, recuperación tras cierre forzado, anulación, corrección y cierre. | Se completa el partido sin defectos críticos o altos. Comparar cronología, datos durables y marcador y guardar las mediciones de P16–P18. |
