# Backend Gaps For iPad

## Gaps documentados

- No hay endpoint documentado para finalizar partido de forma persistida.
- No hay endpoint documentado para cargar o rehidratar una sesion activa de partido distinta del export por `matchId`.
- El backend soporta `POST /api/matches/:matchId/substitution`, pero el flujo actual web no lo usa y la base iPad no lo integra aun.
- Existe `POST /api/user/team`, pero no se ha integrado en esta fase porque el objetivo pedido se centra en partido, eventos, export, listado y login.
- Existen endpoints de catalogos, plantillas y reporting, pero no se han integrado en esta fase para evitar adelantar flujos no implementados en la app iPad.
- `POST /export` existe, pero no se integra porque no es necesario para el MVP base y su utilidad operativa depende de infraestructura de Google Sheets no verificada desde esta app.

## Huecos funcionales que se dejan explicitos

- No se ha implementado UI de crear partido.
- No se ha implementado UI de registro de evento.
- No se ha implementado UI de undo.
- No se ha implementado UI de historico/export.

Los servicios existen, pero la presentacion sigue siendo placeholder salvo para login.

## Supuestos evitados

- No se inventa endpoint para cierre de partido.
- No se inventa endpoint para refrescar marcador en vivo.
- No se inventa endpoint de sesion o token.
- No se inventa contrato extra para persistencia offline.
