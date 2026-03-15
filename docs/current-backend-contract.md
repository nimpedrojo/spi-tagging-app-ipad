# Current Backend Contract

## Alcance

Documento basado en endpoints realmente registrados en [server/routes/app.ts](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts), [server/routes/export.ts](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/export.ts) y tablas creadas en [server/db.ts](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/db.ts).

Cuando una validacion o error no aparece en codigo, aqui no se afirma.

## Endpoints usados directamente por la web actual

### `POST /api/register`

- Codigo: [server/routes/app.ts#L21](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L21)
- Body real:

```json
{
  "username": "string",
  "password": "string",
  "teamName": "string opcional"
}
```

- Validaciones reales:
  - `username` obligatorio.
  - `password` obligatorio.
  - username unico en tabla `users.username`.
- Response 200 real:

```json
{
  "userId": 1,
  "username": "string",
  "teamName": "string|null"
}
```

- Errores reales:
  - `400 { "error": "username and password are required" }`
  - `409 { "error": "username already exists" }`
- Dependencias de datos verificables:
  - tabla `users(id, username, password, team_name, team_config, created_at)` en [server/db.ts#L63](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/db.ts#L63)
- Utilidad para MVP iPad:
  - Alta de usuario si se conserva el modelo actual de autenticacion simple.

### `POST /api/login`

- Codigo: [server/routes/app.ts#L163](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L163)
- Body real:

```json
{
  "username": "string",
  "password": "string"
}
```

- Validaciones reales:
  - `username` obligatorio.
  - `password` obligatorio.
  - compara password en texto plano contra `users.password`.
- Response 200 real:

```json
{
  "userId": 1,
  "username": "string",
  "teamName": "string|null",
  "teamConfig": {
    "teamName": "string",
    "players": []
  }
}
```

- Errores reales:
  - `400 { "error": "username and password are required" }`
  - `401 { "error": "invalid credentials" }`
- Dependencias:
  - tabla `users`, columnas `id`, `password`, `team_name`, `team_config`
- Utilidad para MVP iPad:
  - Login si se mantiene backend actual.
  - Riesgo: autenticacion no demuestra hashing, tokens ni sesiones servidor.

### `POST /api/user/team`

- Codigo: [server/routes/app.ts#L188](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L188)
- Body real:

```json
{
  "userId": 1,
  "teamName": "string",
  "players": [
    {
      "name": "string",
      "number": "string",
      "position": "string opcional",
      "isStarter": true
    }
  ]
}
```

- Validaciones reales:
  - `userId` obligatorio.
  - `teamName` obligatorio.
  - `players` se persiste como array vacio si no viene o no es array.
- Response 200 real:

```json
{ "ok": true }
```

- Errores reales:
  - `400 { "error": "userId and teamName are required" }`
- Dependencias:
  - actualiza `users.team_name` y `users.team_config`
- Utilidad para MVP iPad:
  - Guardar configuracion de equipo propia mientras no exista modelo normalizado de roster por usuario.

### `POST /api/matches`

- Codigo: [server/routes/app.ts#L339](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L339)
- Body real aceptado:

```json
{
  "home": "string",
  "away": "string",
  "playsAs": "home|away opcional",
  "seasonId": 1,
  "date": "YYYY-MM-DD",
  "venue": "string",
  "round": "string",
  "teamId": 1,
  "opponentName": "string",
  "lineup": [
    { "playerId": 1, "isStarter": true }
  ]
}
```

- Validaciones reales:
  - `home` obligatorio.
  - `away` obligatorio.
  - `playsAs` se normaliza a `home` salvo que sea exactamente `away`.
  - `lineup` solo genera filas en `match_lineups` si `Array.isArray(lineup)` y `teamId` tiene valor truthy.
- Response 200 real:

```json
{ "matchId": "uuid" }
```

- Errores reales:
  - `400 { "error": "home and away are required" }`
  - errores SQL/constraint no estan manejados con respuesta custom.
- Dependencias:
  - inserta en `matches`
  - opcionalmente inserta en `match_lineups`
  - tablas/columnas en [server/db.ts#L131](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/db.ts#L131) y [server/db.ts#L241](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/db.ts#L241)
- Utilidad para MVP iPad:
  - Endpoint nuclear para crear sesion de partido.

### `POST /api/events`

- Codigo: [server/routes/app.ts#L453](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L453)
- Body real:

```json
{
  "matchId": "uuid",
  "period": "1T|2T",
  "tMatchMs": 123456,
  "selections": {
    "evento": ["Gol"],
    "equipo": ["Equipo propio"],
    "jugador": ["9"],
    "zona": ["5"],
    "modificador": ["Pie derecho"],
    "cambio_out": ["8"],
    "cambio_in": ["14"]
  },
  "notes": "string opcional"
}
```

- Validaciones reales:
  - solo `matchId` es obligatorio.
  - `period`, `tMatchMs` y `selections` no tienen validacion explicita.
  - si `selections.evento[0] === "Gol"` actualiza el marcador en `matches`.
  - el campo de marcador a incrementar depende de `matches.plays_as` y de `selections.equipo[0]` cuando vale `propio`, `Equipo propio`, `rival` o `Equipo rival`.
- Response 200 real:

```json
{ "ok": true }
```

- Errores reales:
  - `400 { "error": "matchId is required" }`
- Dependencias:
  - `events(match_id, period, t_match_ms, t_wall, selections, notes, created_at)`
  - `matches.plays_as`, `matches.home_goals`, `matches.away_goals`
- Utilidad para MVP iPad:
  - Registro de evento y mantenimiento de marcador.

### `DELETE /api/events/last?matchId=...`

- Codigo: [server/routes/app.ts#L516](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L516)
- Query real:
  - `matchId` obligatorio
- Validaciones reales:
  - `matchId` obligatorio.
  - si no hay eventos para ese partido, devuelve 404.
  - si el ultimo evento eliminado era `Gol`, decrementa el marcador correspondiente sin bajar de 0.
- Response 200 real:

```json
{ "ok": true }
```

- Errores reales:
  - `400 { "error": "matchId is required" }`
  - `404 { "error": "No events to undo" }`
- Dependencias:
  - `events.id`, `events.selections`
  - `matches.plays_as`, `matches.home_goals`, `matches.away_goals`
- Utilidad para MVP iPad:
  - Undo del ultimo evento persistido.

### `GET /api/matches/:id/export`

- Codigo: [server/routes/app.ts#L570](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L570)
- Params:
  - `id = matchId`
- Response 200 real:

```json
{
  "meta": {
    "matchId": "uuid",
    "createdAt": "datetime",
    "teams": { "home": "string", "away": "string" },
    "playsAs": "home|away",
    "score": { "home": 0, "away": 0 },
    "configVersion": 1
  },
  "lineup": {
    "ownTeam": {
      "starting": ["1", "9"],
      "bench": ["14", "18"]
    }
  },
  "events": [
    {
      "matchId": "uuid",
      "period": "1T",
      "tMatchMs": 123456,
      "tWall": "datetime",
      "selections": {},
      "notes": "string opcional"
    }
  ]
}
```

- Validaciones reales:
  - devuelve 404 si no encuentra el partido.
  - `lineup` sale de `match_lineups` filtrado por el equipo propio segun `plays_as` y `home_team_id/away_team_id`.
- Errores reales:
  - `404 { "error": "Match not found" }`
- Dependencias:
  - `matches(match_id, created_at, home_team, away_team, home_goals, away_goals, plays_as, home_team_id, away_team_id)`
  - `events(match_id, period, t_match_ms, t_wall, selections, notes)`
  - `match_lineups(match_id, team_id, player_id, minute_in)`
  - `players(id, number)`
- Utilidad para MVP iPad:
  - lectura consolidada de partido para historico, export y rehidratacion parcial.

### `GET /api/matches`

- Codigo: [server/routes/app.ts#L645](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L645)
- Body: ninguno
- Response 200 real:

```json
[
  {
    "matchId": "uuid",
    "createdAt": "datetime",
    "homeTeam": "string",
    "awayTeam": "string"
  }
]
```

- Validaciones reales:
  - ninguna visible
- Dependencias:
  - tabla `matches`
- Utilidad para MVP iPad:
  - listado de partidos grabados.

### `DELETE /api/matches/:id`

- Codigo: [server/routes/app.ts#L726](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L726)
- Params:
  - `id = matchId`
- Response 200 real:

```json
{ "ok": true }
```

- Errores reales:
  - `404 { "error": "Match not found" }`
- Validaciones reales:
  - ninguna previa; borra primero `events` y luego `matches`.
- Dependencias:
  - `events.match_id`
  - `matches.match_id`
- Utilidad para MVP iPad:
  - limpieza de historico, no imprescindible para primer flujo de captura.

## Endpoints reales existentes pero no usados por la web actual inspeccionada

### Catalogos

Codigo: [server/routes/app.ts#L47](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L47)

- `GET /catalog/event-types`
  - response: `[{ id, code, name }]`
  - tabla: `event_types`
- `GET /catalog/zones`
  - response: `[{ id, code, name }]`
  - tabla: `zones`
- `GET /catalog/teams`
  - response: `[{ id, code, name }]`
  - tabla: `teams`
- `GET /catalog/seasons`
  - response: `[{ id, code, name, startDate, endDate }]`
  - tabla: `seasons`
- `GET /catalog/players?teamId=...`
  - valida `teamId`
  - error real: `400 { "error": "teamId is required" }`
  - response: `[{ id, teamId, number, name }]`
  - tabla: `players`

Utilidad para MVP iPad:

- Potencialmente utiles si el iPad usa catalogos normalizados.
- No hay evidencia de que hoy esten conectados al frontend actual.

### Plantillas de alineacion

Codigo: [server/routes/app.ts#L215](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L215)

- `GET /api/lineup-templates?teamId=...`
  - error real: `400 { "error": "teamId is required" }`
  - response: `[{ id, teamId, name, isDefault }]`
- `GET /api/lineup-templates/:id`
  - 404 real: `{ "error": "Template not found" }`
  - response: `{ id, teamId, name, isDefault, players[] }`
- `POST /api/lineup-templates`
  - valida `teamId`, `name`, `players`
  - 400 real: `{ "error": "teamId, name and players are required" }`
  - response: `{ "id": 123 }`
- `POST /api/lineup-templates/:id/set-default`
  - valida `teamId`
  - 400 real: `{ "error": "teamId is required" }`
  - response: `{ "ok": true }`

Dependencias:

- `lineup_templates`
- `lineup_template_players`
- `players`

Utilidad para MVP iPad:

- Capacidad potencialmente valiosa, pero el frontend actual inspeccionado no la usa.

### Sustituciones sobre `match_lineups`

- `POST /api/matches/:matchId/substitution`
- Codigo: [server/routes/app.ts#L89](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L89)
- Body real:

```json
{
  "teamId": 1,
  "outPlayerId": 4,
  "inPlayerId": 15,
  "tMatchMs": 3600000,
  "period": "2T"
}
```

- Validaciones reales:
  - `teamId`, `outPlayerId`, `inPlayerId` obligatorios
  - `outPlayer` debe estar actualmente en campo (`minute_in IS NOT NULL AND minute_out IS NULL`)
  - `inPlayer` debe estar disponible en banquillo (`minute_in IS NULL`)
- Responses reales:
  - `200 { "ok": true }`
  - `400 { "error": "teamId, outPlayerId and inPlayerId are required" }`
  - `400 { "error": "outPlayer is not currently on the field" }`
  - `400 { "error": "inPlayer is not available on the bench" }`
- Utilidad para MVP iPad:
  - muy util si el nuevo cliente quiere una alineacion persistida y no solo un evento `Cambio`.
- Observacion:
  - la web actual no lo invoca.

### Reporting

Codigo: [server/routes/app.ts#L652](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L652)

- `GET /reports/match/:matchId/summary`
- `GET /reports/match/:matchId/timeline`
- `GET /reports/match/:matchId/zones`

Dependencias:

- `fact_events`
- `event_types`
- `teams`
- `players`
- `zones`

Utilidad para MVP iPad:

- No imprescindibles para captura MVP.
- Solo son utiles si el ETL a `fact_events` funciona y se ejecuta.

## Endpoint de export externo

### `POST /export`

- Codigo: [server/routes/export.ts#L4](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/export.ts#L4)
- Body real:

```json
{
  "meta": {},
  "events": []
}
```

- Response 200 real:

```json
{ "ok": true }
```

- Validaciones reales:
  - no hay validacion visible en la ruta.
- Dependencias:
  - `server/sheets/client.ts`
- Utilidad para MVP iPad:
  - no necesaria para captura basica.
  - requiere revisar credenciales y contrato real del cliente de Google Sheets si se quisiera usar.

## Cobertura de tests sobre rutas

- Existe un test que comprueba que varias rutas quedan registradas, pero no valida payloads ni respuestas funcionales.
  Evidencia: [tests/routes.test.ts](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/tests/routes.test.ts)
- La suite no pudo ejecutarse en esta inspeccion porque faltan dependencias instaladas (`vitest: command not found`).

