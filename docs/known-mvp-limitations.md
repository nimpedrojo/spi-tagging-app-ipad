# Known MVP Limitations

## Limitaciones reales del backend o del contrato

- no existe endpoint documentado para finalizar partido de forma persistida
- no existe token o sesion autenticada documentada
- el roster jugable no tiene un flujo backend completo y verificable para iPad sin depender de `teamId`
- no se integran sustituciones avanzadas
- no se integran reporting ni analytics

## Limitaciones actuales de la app iPad

- el cronometro es local y no se rehidrata con precision tras cerrar la app
- los jugadores se gestionan localmente como configuracion minima
- la pantalla de partido usa export para refrescar lista reciente y marcador despues de registrar/undo
- no se implementa registro de usuario en UI aunque el endpoint exista
- no se implementa borrado de partidos

## Limitaciones deliberadas

- no se replica la UI web
- no se inventan reglas de alineacion, sustitucion o cierre no documentadas
