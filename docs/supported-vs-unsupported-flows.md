# Supported Vs Unsupported Flows

## Soportado hoy en codigo iPad

- Login contra `POST /api/login`
- Registro de usuario a nivel de cliente HTTP y DTOs
- Configuracion local minima de equipo
- Sync de configuracion con `POST /api/user/team`
- Carga de tipos de evento via `GET /catalog/event-types`
- Carga de zonas via `GET /catalog/zones`
- Crear partido mediante servicio
- Registrar evento mediante servicio
- Deshacer ultimo evento mediante servicio
- Exportar partido mediante servicio
- Listar partidos mediante servicio
- Persistir sesion local con SwiftData
- Persistir partido activo localmente
- Reanudar partido activo desde menu

## Soportado hoy en UI

- acceso
- menu principal
- configuracion
- nuevo partido
- partido en vivo
- undo ultimo evento
- listado de partidos
- detalle basico de partido exportado

## No soportado por backend documentado para el MVP iPad

- Finalizacion persistida de partido
- Sincronizacion offline documentada
- Sesiones autenticadas con token o expiracion
- Sustituciones avanzadas como flujo integrado de MVP

## Observacion

Lo no documentado en backend sigue fuera del MVP aunque la app ya tenga pantallas funcionales para el flujo basico.
