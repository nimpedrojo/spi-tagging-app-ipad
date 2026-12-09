# UX de SoccerTag iOS · MVP 1.0

Reloj, periodo, marcador, equipo del siguiente evento, tipos frecuentes, último evento confirmado y «Deshacer» permanecen a la vista en directo. Usar cifras tabulares para el reloj y texto junto a los indicadores. Configuración vive en Inicio. El tablero conserva el orden del catálogo de la [especificación](mvp-functional-spec.md#catálogo-local-v1). «Más eventos» da acceso a los restantes sin desplazar los botones frecuentes de su sitio. «Opciones del partido» aloja la corrección de orientación y el cierre anticipado. La acción de terminar periodo se mantiene junto a la pausa.

## Inicio, configuración y preparación

- Inicio presenta «Nuevo partido», «Reanudar» cuando hay uno abierto e «Historial». Si se intenta crear un segundo partido, ofrecer volver al abierto. Diferenciar lista vacía, fallo de carga y captura heredada recuperable.
- Configuración guarda nombre, plantilla opcional y selección de frecuentes, con validación junto a cada dorsal o fila incompleta. Nuevo partido muestra nombre propio, rival, lado local/visitante y un selector de flecha izquierda/derecha para la dirección inicial. Las funciones de equipo y sentido tienen rótulos propios. Tras guardar se abre directo con «Iniciar 1T» y el reloj a cero.

## iPad horizontal

Cabecera flexible con nombres largos y dos áreas debajo. La principal contiene selector de equipo, botones frecuentes y «Más eventos». La secundaria muestra recientes y la acción de undo con el evento nombrado. Los selectores de zona, sustitución y observación reutilizan la cabecera de reloj y marcador en una hoja contextual. Cambiar a la distribución estrecha si la ventana lo requiere.

```text
┌ Inicio       Deportivo · Atlético     14:25 · 1T     1–0 ┐
│ [Pausar] [Controles de partido]                           │
│ Equipo del evento [Propio] [Rival]   │ Últimos eventos   │
│ [Gol] [Tiro a puerta] [Tiro fuera]   │ 14:25 Gol · Propio│
│ [Amarilla] [Sustitución]             │ [Deshacer gol]    │
│ [Más eventos]                       │                   │
└──────────────────────────────────────────────────────────┘
```

## iPhone vertical y ventana estrecha

Cabecera apilada, con marcador y reloj en un área siempre visible. La rejilla usa hasta dos columnas, puede pasar a una con texto grande y permite scroll en el área de trabajo. El último evento y «Deshacer» se fijan debajo del área de trabajo, con acceso directo al editor. Usar un selector contextual integrado o una hoja con el marcador y el reloj visibles en su propia cabecera si cubre la pantalla. Con teclado o tamaños de accesibilidad, el contenido se desplaza para que texto, «Guardar» y «Cancelar» se alcancen. Al rotar, conservar partido, equipo, foco lógico y borrador sin escribir por la transición de presentación.

```text
┌ Inicio                       ┐
│ Deportivo · Atlético    1–0  │
│ 14:25 · 1T          [Pausar] │
│ Guardado · Gol, propio       │
│ [Deshacer gol]               │
│ [Propio]             [Rival] │
│ [Gol]        [Tiro a puerta] │
│ [Amarilla]     [Sustitución] │
│ [Más eventos]                │
│ [Controles de partido]       │
└──────────────────────────────┘
```

## Captura y pulsaciones

| Acción desde el tablero visible | iPad e iPhone |
| --- | --- |
| Tipo simple para el equipo seleccionado | 1, tipo |
| Gol, tiro, córner o falta para el equipo seleccionado | 2, tipo y punto del terreno. VoiceOver muestra las celdas directamente. El acceso manual a las celdas añade un toque. |
| Sustitución válida | 3, tipo, sale y entra |
| Tipo para el rival desde selección propia | +1, elegir rival antes del tipo |
| Observación | Tipo, texto y «Guardar». La opción «General» permite una observación sin equipo. |
| Deshacer | 1, botón con el último evento confirmado |

Los recuentos se refieren a los tipos ya visibles y a un selector con la opción visible. Acceder a un tipo poco frecuente, desplazarse o escribir puede requerir más acciones. Un tipo con campo obligatorio guarda al completar el último dato. Mostrar las dos listas de sustitución secuencialmente y «Sale 09 · Elige quién entra» tras la primera elección. La operación siempre es propia, aunque el selector indicara rival. Explicar por qué no hay sustitución cuando falte un par elegible.

- Campo fijo con porterías, áreas, línea y círculo centrales y una indicación etiquetada de ataque, utilizando el marco de [geometría v1](local-data-contract.md#geometría-de-zonas). El toque toma coordenadas en el terreno real. Para VoiceOver y control por botón, ofrecer las 12 celdas etiquetadas por número y usar su centro documentado. Ni la dirección ni el selector de equipo cambian la posición de las celdas.
- Bloquear duplicados de la misma intención mientras se guarda. Tras guardado durable, actualizar recientes, emitir confirmación visual/háptica discreta y devolver el selector a propio. En fallo mostrar «No se guardó», mantener equipo, borrador e instante y ofrecer «Reintentar» y «Cancelar». Cancelar conserva el equipo seleccionado. El selector anuncia su estado con texto y semántica accesible.
- Etiquetar «Iniciar 1T», «Pausar», «Reanudar», «Terminar 1T», «Iniciar 2T» y «Terminar 2T y cerrar» según estado. En descanso la captura queda desactivada. Antes de recuperar un reloj activo, mostrar acumulado confirmado, estimación si es fiable y las acciones para aplicar, descartar o corregir. «Corregir sentido de ataque» indica qué periodo completo cambiará y pide confirmación. «Finalizar partido» confirma el cierre anticipado. «Inicio» permite regresar dejando el partido abierto.

## Historial, detalle y fichero

- Mostrar cronología ordenada con equipo, tipo, periodo, tiempos, zona y detalles. Identificar anulaciones y ediciones. El editor permite enriquecer atributos o rectificar tipo, zona obligatoria, equipo y sustitución. Una rectificación pide confirmación y mantiene trazabilidad. Ambas acciones permanecen disponibles tras cerrar. Ante una proyección inválida, conservar el estado confirmado y explicar qué cambio no se puede guardar. Mostrar una sugerencia discreta para penaltis, goles y tiros compatibles que podrían contar dos veces. Vincular desde el editor por acción explícita.
- «Exportar partido» abre una instantánea durable y permite preparar el fichero canónico o la proyección legada. Avisar cuando sea parcial. Mostrar resultado de escritura y ofrecer Compartir/Archivos/AirDrop según disponibilidad. Cancelar permite volver a exportar. El adaptador legado se ofrece como opción explícita con advertencias de pérdida.

## Comprobaciones de aceptación

- Verificar áreas táctiles de al menos 44 × 44 pt, etiquetas, foco y orden de lectura, estado del selector, undo, contraste y feedback de error. Evitar anuncios del reloj cada segundo. Si el campo disponible es demasiado pequeño para zonas táctiles útiles, la selección de celda debe ofrecer controles completos con scroll alcanzable.
- Probar iPad de 11 pulgadas horizontal, ventana estrecha, iPhone pequeño vertical y rotación en pleno borrador. Repetir con el mayor tamaño de texto de accesibilidad, teclado, hoja, nombres largos, sin plantilla y con el tablero completo. El operador puede alcanzar controles sin recortes y comprobar al guardarlos que se grabó el evento esperado. Validar VoiceOver manualmente.
- Medir pulsaciones y tiempos de captura en dispositivo para los casos del tablero visible y para acceso a tipos adicionales. Guardar destino, versión y resultados reales. La comprobación de accesibilidad y rendimiento queda pendiente de F4/F5.
