# Protocolo de piloto controlado · SoccerTag MVP 1.0

Usar un iPad físico como destino principal y un iPhone compatible para el recorrido corto. Registrar modelo, iOS, SHA, nombre y build firmados, conectividad, brillo, batería inicial y si el dispositivo está conectado por USB. Usar equipos, jugadores y dorsales sintéticos. Referenciar evidencia por caso en la [matriz](validation-matrix.md). Los casos P01–P19 proceden de la [matriz física de F3](execution/F3-physical-matrix.md).

## Arranque y recuperación

1. Instalar la variante aislada siguiendo la [guía](installation-guide.md). En el primer inicio comprobar que el historial de la variante está vacío y que el inicio ofrece crear partido. Activar modo avión, comprobar Wi‑Fi y Bluetooth y anotar el estado.
2. Configurar dos titulares y dos suplentes con dorsales `09`, `06`, `14` y `21`. Crear como visitante, atacar a derecha, iniciar 1T y comprobar reloj, marcador y selector. Capturar gol con punto, tiro con celda, acción rival y siguiente acción propia. Comprobar el restablecimiento tras confirmar.
3. Con el reloj en marcha, ir a Inicio de iPadOS y volver. Bloquear y desbloquear. Abrir Centro de control durante un borrador de zona, regresar, confirmar y contar un solo evento. Después terminar la app y relanzar. Confirmar que el reloj pide una recuperación explícita y conserva las últimas capturas confirmadas.
4. Reiniciar el dispositivo únicamente con autorización del operador. Reabrir y comprobar que la recuperación parte del último acumulado confirmado. Probar un cambio de hora del sistema en una ejecución independiente, con permiso y restaurando el valor original. Registrar por separado reinicio real y cambio UTC inyectado.

## Partido representativo real en iPad

1. Iniciar un partido nuevo y dejar avanzar el reloj durante **dos periodos reales de 30 minutos**. Incluir descanso y más de 90 acciones distribuidas. Variar ráfagas y minutos sin captura. Guardar evidencia de los 13 tipos, tiros en ambos lados del mapa, acciones propias y rivales, pausa, reentrada, roja identificada, penalti vinculado, rectificación, una anulación y cierre.
2. En 1T, introducir una sustitución con `09` saliente y `14` entrante. Expulsar al otro titular con su jugador asociado. En 2T, reintroducir `09` por `14`, comprobar la inversión automática y verificar que el jugador expulsado no aparece como elegible. Guardar un penalti y un gol de esa misma acción, asociarlos expresamente y comprobar que solo aportan un gol.
3. En una acción controlada, habilitar y deshabilitar conectividad con permiso del operador. Verificar que el borrador o la confirmación no se duplican. Restaurar los ajustes. Las pruebas reales de almacenamiento lleno se reservan para un dispositivo de laboratorio autorizado. Registrar aparte cualquier fallo inyectado.
4. Cerrar, volver a Historial, comprobar cronología, marcador y anulaciones, guardar JSON canónico en Archivos y verificarlo desde un consumidor local con el [esquema](../contracts/soccertag-v1.schema.json). Comprobar ID, secuencias, cambios de equipo, coordenadas y revisiones. Registrar juntos UI, fichero y recuperación del almacén de prueba.

## Usabilidad y mediciones

- Evaluar las rutas de 1 toque simple, 2 para zona directa, 3 para sustitución, +1 para rival y 1 para deshacer. Medir del contacto al indicador de commit usando evidencia temporal. Registrar número de muestras, p50, p95 y máximo. Las latencias del repositorio de XCTest se miden por separado.
- Registrar nivel de batería y temperatura inicial, al descanso y al cierre, con brillo y conectividad anotados. La prueba de descarga requiere un intervalo medido sin carga. Anotar artefactos de las mediciones y condiciones que las afectan.
- Probar vertical y horizontal, texto ampliado y VoiceOver. Verificar orden de foco y anuncio del equipo seleccionado, numeración de la celda, confirmación y recuperación de error. Comprobar nombres largos y plantilla vacía. Medir legibilidad en condiciones reales de banda.
- Registrar esperado, observado, evidencia y estado por caso. Si falta autorización, equipo, tiempo o evidencia suficiente, consignar el bloqueo. Mantener el partido real y una secuencia automatizada como resultados distintos.
