# Manual Test Checklist

## Acceso

- abrir la app
- iniciar sesion con un usuario real existente
- verificar que se entra al menu principal

## Configuracion

- entrar en configuracion
- guardar nombre del equipo
- añadir al menos 2 jugadores con dorsal
- marcar alguno como titular
- verificar que la configuracion persiste al volver al menu

## Nuevo partido

- entrar en `Nuevo partido`
- comprobar que el nombre del equipo se rellena desde configuracion local
- introducir rival
- crear partido
- verificar navegacion a partido en vivo

## Partido en vivo

- comprobar que aparece cronometro
- comprobar que se cargan tipos de evento
- comprobar que se cargan zonas
- seleccionar tipo, equipo, jugador y zona
- registrar evento
- verificar que aparece en recientes
- verificar que el marcador visible se refresca si el backend lo actualiza

## Undo

- pulsar `Undo ultimo evento`
- verificar que desaparece el ultimo evento visible tras refresco

## Persistencia local

- con partido activo, cerrar y reabrir la app
- comprobar que el menu muestra `Partido activo`
- reanudar el partido desde menu

## Listado

- abrir `Partidos`
- verificar que el backend devuelve partidos reales
- abrir detalle de uno de ellos
