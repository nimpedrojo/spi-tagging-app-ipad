# Domain Rules Extracted

## Fuente

Reglas extraidas solo de codigo verificable en:

- [public/app.js](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js)
- [server/routes/app.ts](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts)
- [server/db.ts](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/db.ts)

## Creacion de partido

Reglas verificables:

- No se puede iniciar partido desde la web si no hay `teamConfig.teamName` y al menos un jugador en `teamConfig.players`.
  Evidencia: [public/app.js#L521](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L521)
- El frontend considera `home-team` como equipo propio y lo deja `readonly`; el rival se escribe en `away-team`.
  Evidencia: [public/index.html#L160](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L160)
- `playsAs` puede ser `home` o `away`; si no es exactamente `away`, backend lo normaliza a `home`.
  Evidencia: [server/routes/app.ts#L5](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L5)
- Al persistir el partido, backend reordena los nombres `home_team` y `away_team` segun `playsAs`.
  Evidencia: [server/routes/app.ts#L375](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L375)
- Se genera un `matchId` nuevo por partido.
  Evidencia: [server/routes/app.ts#L368](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L368), [tests/db.test.ts](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/tests/db.test.ts)
- Solo se crean filas en `match_lineups` si el request lleva `teamId` y `lineup`.
  Evidencia: [server/routes/app.ts#L424](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L424)

## Sesion de partido

Reglas verificables:

- El estado de sesion vive en frontend: `matchId`, `running`, `elapsed`, `lineupState`, `recentEvents`, `matchScore`.
  Evidencia: [public/app.js#L1](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L1)
- Al crear partido con exito:
  - se asigna `matchId`
  - se cambia la UI a modo en vivo
  - se inicia cronometro
  - se cargan eventos recientes y marcador desde export
  Evidencia: [public/app.js#L552](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L552)
- No existe endpoint de `start session`, `pause session` ni `finish session`. La sesion se administra en cliente.
  Evidencia: ausencia en [server/routes/app.ts](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts)

## Cronometro

Reglas verificables:

- Se basa en `Date.now`, `elapsed`, `startTime` y `setInterval`.
  Evidencia: [public/app.js#L330](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L330), [public/app.js#L477](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L477)
- El cronometro arranca automaticamente al iniciar partido.
  Evidencia: [public/app.js#L573](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L573)
- El boton `btn-period` crea el partido si todavia no existe; despues actua como pausar/reanudar.
  Evidencia: [public/app.js#L846](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L846)
- El selector de periodo solo ofrece `1T` y `2T`.
  Evidencia: [public/index.html#L168](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L168)
- `timer-reset` pone `elapsed = 0`; si el reloj sigue corriendo, rehace `startTime`.
  Evidencia: [public/app.js#L868](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L868)
- El tiempo enviado al backend es `elapsed + (running ? Date.now() - startTime : 0)`.
  Evidencia: [public/app.js#L611](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L611)

## Registro de evento

Reglas verificables:

- No se puede registrar evento si no existe `matchId`.
  Evidencia: [public/app.js#L606](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L606)
- El payload de evento incluye siempre `equipo` como `Equipo propio` o `Equipo rival`.
  Evidencia: [public/app.js#L623](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L623)
- `jugador` y `zona` solo se incluyen si el usuario los ha seleccionado/escrito.
  Evidencia: [public/app.js#L613](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L613)
- Los modificadores se acumulan en `selections.modificador` como `Set`.
  Evidencia: [public/app.js#L496](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L496)
- Para eventos normales, solo puede haber un `evento` activo a la vez.
  Evidencia: [public/app.js#L906](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L906), [public/app.js#L1025](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L1025)
- El backend solo exige `matchId`; no valida que `period`, `tMatchMs` o `selections.evento` existan.
  Evidencia: [server/routes/app.ts#L462](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L462)
- Si el evento es `Gol`, backend incrementa el marcador en `matches`.
  Evidencia: [server/routes/app.ts#L498](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L498)

## Undo ultimo evento

Reglas verificables:

- Opera por `matchId` y borra solo el ultimo evento por `created_at DESC`.
  Evidencia: [server/routes/app.ts#L527](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L527)
- Si no hay eventos, devuelve 404.
  Evidencia: [server/routes/app.ts#L531](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L531)
- Si el evento borrado era `Gol`, decrementa marcador correspondiente sin bajar de 0.
  Evidencia: [server/routes/app.ts#L552](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L552)

## Finalizacion de partido

Reglas verificables:

- `endMatch()` no persiste ningun cambio en backend.
  Evidencia: [public/app.js#L581](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L581)
- Finalizar partido en web significa:
  - `matchId = null`
  - reset de cronometro
  - limpiar eventos recientes
  - limpiar marcador en memoria
  - volver a estado visual de partido pendiente
  Evidencia: [public/app.js#L585](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L585)
- No existe `status`, `ended_at` ni campo equivalente en tabla `matches`.
  Evidencia: [server/db.ts#L131](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/db.ts#L131)

## Export

Reglas verificables:

- El bundle exportado por backend contiene `meta`, `lineup` y `events`.
  Evidencia: [server/routes/app.ts#L609](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L609)
- `meta.score` sale de `matches.home_goals` y `matches.away_goals`.
  Evidencia: [server/routes/app.ts#L614](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L614)
- `events[].selections` se reconstruye con `JSON.parse(events.selections)`.
  Evidencia: [server/routes/app.ts#L621](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L621)
- `lineup.ownTeam.starting` y `bench` salen de `match_lineups`, no del `team_config` del usuario.
  Evidencia: [server/routes/app.ts#L587](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L587)
- La web tambien permite una exportacion local a fichero `.json` usando `Blob`.
  Evidencia: [public/app.js#L267](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L267)
- Existe ademas `POST /export` para enviar `{ meta, events }` a Google Sheets.
  Evidencia: [server/routes/export.ts#L4](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/export.ts#L4)

## Marcador

Reglas verificables:

- El marcador persistido depende exclusivamente de eventos `Gol`.
  Evidencia: [server/routes/app.ts#L499](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L499)
- La asignacion del gol a `home_goals` o `away_goals` depende de `matches.plays_as` y etiqueta de equipo.
  Evidencia: [server/routes/app.ts#L9](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L9)
- El frontend refresca el marcador releyendo `/api/matches/:id/export`.
  Evidencia: [public/app.js#L372](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L372)

## Lineup

Reglas verificables:

- En frontend, `teamConfig.players` tiene `isStarter` y eso construye `lineupState.onField` y `lineupState.bench`.
  Evidencia: [public/app.js#L527](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L527)
- En backend, `match_lineups.minute_in = 0` significa titular; `minute_in = null` significa banquillo inicial.
  Evidencia: [server/routes/app.ts#L425](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L425)
- No hay evidencia de validacion del numero maximo de titulares, dorsales unicos o posiciones obligatorias.

## Sustituciones

Reglas verificables:

- La UI abre modal de sustitucion solo para evento `Cambio`.
  Evidencia: [public/app.js#L883](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L883)
- La UI solo permite sacar a alguien de `lineupState.onField` y meter a alguien de `lineupState.bench`.
  Evidencia: [public/app.js#L891](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L891), [public/app.js#L898](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L898)
- Si falta jugador de salida, de entrada o son iguales, la UI no hace nada.
  Evidencia: [public/app.js#L971](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L971)
- La UI muta la alineacion solo en memoria y registra un evento `Cambio` con `cambio_out` y `cambio_in`.
  Evidencia: [public/app.js#L983](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L983)
- La UI actual no llama al endpoint backend `/api/matches/:matchId/substitution`.
  Evidencia: ausencia en [public/app.js](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js)

## Catalogos

Reglas verificables:

- Seeds reales de `event_types` en migraciones: `Gol`, `Tiro fuera`, `Tiro a puerta`, `Falta`, `Tarjeta amarilla`, `Tarjeta roja`, `Cambio`.
  Evidencia: [server/db.ts#L289](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/db.ts#L289)
- Seeds reales de zonas: `1` a `12`.
  Evidencia: [server/db.ts#L306](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/db.ts#L306)
- No hay seeds verificables para equipos, temporadas o jugadores.

