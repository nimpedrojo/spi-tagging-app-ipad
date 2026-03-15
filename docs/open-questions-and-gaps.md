# Open Questions And Gaps

## Capacidades que el plan iPad necesita y que el repositorio actual no demuestra con claridad

- Cierre de partido persistido.
  - La UI tiene `Finalizar partido`, pero no hay endpoint ni columna tipo `status`, `ended_at` o equivalente.
  - Evidencia: [public/app.js#L581](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L581), [server/db.ts#L131](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/db.ts#L131)
- Rehidratacion completa de alineacion por partido.
  - El export solo rellena `lineup` si existen filas en `match_lineups`.
  - La web actual no envia `teamId`, por lo que normalmente no las crea.
  - Evidencia: [public/app.js#L552](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L552), [server/routes/app.ts#L424](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L424), [server/routes/app.ts#L630](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L630)
- Persistencia real de sustituciones como cambio de lineup.
  - Hay endpoint backend para ello, pero la UI no lo usa.
  - Evidencia: [server/routes/app.ts#L98](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L98), [public/app.js#L971](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L971)
- Seguridad/autenticacion usable en produccion.
  - El codigo solo demuestra password en texto plano y almacenamiento de usuario en `localStorage`.
  - Evidencia: [server/routes/app.ts#L171](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L171), [public/app.js#L38](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L38)
- Soporte offline para captura.
  - Solo aparece como proximo paso documental, no implementado en codigo.
  - Evidencia: [docs/next-steps.md](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/docs/next-steps.md)
- Uso real de catalogos, plantillas y reporting.
  - Existen endpoints, pero no hay evidencia de integracion en la web actual.
  - Evidencia: [server/routes/app.ts#L47](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L47), [server/routes/app.ts#L215](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L215), [server/routes/app.ts#L652](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L652)

## Diferencias entre README y codigo

### Diferencia 1: alcance funcional

- El README describe un MVP muy simple de crear partido, registrar eventos, undo y export.
- El codigo actual tiene ademas autenticacion, configuracion de equipo, listado/borrado de partidos, catalogos, plantillas, sustituciones y reporting.
- Evidencia: [README.md](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/README.md), [server/routes/app.ts](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts)

### Diferencia 2: tipos de evento

- README enumera 7 tipos: `Gol`, `Tiro fuera`, `Tiro a puerta`, `Falta`, `Tarjeta amarilla`, `Tarjeta roja`, `Cambio`.
- La UI expone 12 botones, incluyendo `Centro`, `Intercepción`, `Despeje`, `Corner`, `Falta lateral`.
- Las seeds backend de `event_types` siguen siendo solo 7.
- Evidencia: [README.md#L52](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/README.md#L52), [public/index.html#L260](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L260), [server/db.ts#L289](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/db.ts#L289)

### Diferencia 3: export de lineup

- README presenta `lineup` en el export como si fuera una capacidad operativa.
- El codigo solo puede poblarlo si `match_lineups` existe para ese partido.
- La web actual no demuestra el envio de `teamId`, asi que ese `lineup` no queda garantizado.
- Evidencia: [README.md#L84](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/README.md#L84), [public/app.js#L552](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L552), [server/routes/app.ts#L424](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L424)

### Diferencia 4: alineacion persistida vs alineacion local

- README sugiere persistencia de partido/eventos en MySQL.
- El codigo de frontend mantiene alineacion de titulares y banquillo principalmente en memoria y `localStorage`.
- Evidencia: [README.md#L7](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/README.md#L7), [public/app.js#L56](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L56), [public/app.js#L527](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L527)

## Ambiguedades detectadas

- Etiqueta real de `selections.equipo`.
  - El frontend envia `Equipo propio` / `Equipo rival`.
  - El ETL documenta y espera `propio` / `rival`.
  - Evidencia: [public/app.js#L625](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L625), [server/etl-events.ts#L18](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/etl-events.ts#L18)
- Uso real de `opponentName`.
  - En backend se guarda dentro de `matches.notes`.
  - El nombre sugiere otra semantica distinta de `notes`.
  - Evidencia: [server/routes/app.ts#L349](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L349), [server/routes/app.ts#L420](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L420)
- Semantica del boton `btn-period`.
  - El label dice `Iniciar periodo`, pero primero crea partido; despues funciona como pausa/reanudacion del reloj.
  - Evidencia: [public/index.html#L174](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L174), [public/app.js#L846](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L846)
- Cobertura funcional de reporting.
  - Los endpoints existen, pero dependen de `fact_events`.
  - El ETL contiene una construccion SQL que queda ambigua o defectuosa cuando no hay filtros, porque concatena `${whereSql}` seguido de `AND f.id IS NULL`.
  - Evidencia: [server/etl-events.ts#L115](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/etl-events.ts#L115)

## Riesgos tecnicos verificables

- `build:server` arranca tambien el servidor en vez de solo compilar.
  - Evidencia: [package.json](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/package.json)
- La suite de tests no pudo ejecutarse en esta inspeccion por falta de dependencias instaladas.
  - Evidencia observada al ejecutar `npm test -- --runInBand`: `sh: vitest: command not found`
- Los tests existentes son minimos.
  - `tests/routes.test.ts` solo verifica strings del router.
  - `tests/db.test.ts` solo verifica unicidad de `newMatchId`.
  - Evidencia: [tests/routes.test.ts](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/tests/routes.test.ts), [tests/db.test.ts](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/tests/db.test.ts)

## Supuestos no permitidos

No debe asumirse, porque este repositorio no lo demuestra con claridad:

- Que exista un estado persistido de partido finalizado.
- Que el export siempre incluya alineacion real del equipo propio.
- Que las sustituciones de la web actual actualicen `match_lineups`.
- Que todos los botones de evento de la UI tengan soporte consistente en analytics/reporting.
- Que el backend use autenticacion segura.
- Que existan seeds o CRUD de jugadores/equipos/temporadas suficientes para un flujo productivo.
- Que el ETL a `fact_events` este operativo sin revisar/corregir su consulta SQL.
- Que la app soporte offline hoy.
- Que la documentacion `README.md` refleje exactamente el estado actual del codigo.
