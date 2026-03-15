# MVP Scope Implemented

## Implementado

- acceso con `POST /api/login`
- menu principal
- configuracion minima local de equipo y jugadores
- sincronizacion opcional de configuracion con `POST /api/user/team`
- crear partido con `POST /api/matches`
- persistencia local de partido activo
- pantalla de partido en vivo
- cronometro local simple
- carga real de tipos de evento con `GET /catalog/event-types`
- carga real de zonas con `GET /catalog/zones`
- registro de evento con `POST /api/events`
- undo ultimo evento con `DELETE /api/events/last?matchId=...`
- refresco de estado visible via `GET /api/matches/:id/export`
- listado real de partidos con `GET /api/matches`

## Decisiones de alcance

- la seleccion de jugador usa configuracion local del usuario porque no hay flujo backend documentado suficiente para obtener roster jugable sin `teamId`
- el marcador visible se refresca solo desde el export del backend
- finalizar partido significa cerrar el estado activo local; no existe cierre persistido documentado
