# Current Web App Analysis

## Alcance de esta inspeccion

Base inspeccionada:

- Repositorio clonado de referencia: [README.md](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/README.md)
- UI principal: [public/index.html](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html)
- Logica cliente: [public/app.js](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js)
- Estilos: [public/styles.css](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/styles.css)
- Servidor que sirve estaticos: [server/index.ts](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/index.ts)

No se ha inferido nada que no aparezca en esos archivos o en tests/docs auxiliares.

## Pantallas o paneles que existen hoy

La SPA actual es una sola pagina HTML con secciones ocultables por clase `hidden`:

1. Acceso / menu principal en `#user-screen`.
   Evidencia: [public/index.html#L36](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L36), [public/app.js#L84](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L84)
2. Configuracion de equipo en `#team-screen`.
   Evidencia: [public/index.html#L94](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L94), [public/app.js#L128](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L128)
3. Pantalla de partido / tagging en `#match-screen`.
   Evidencia: [public/index.html#L132](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L132), [public/app.js#L114](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L114)
4. Listado de partidos guardados en `#matches-screen`.
   Evidencia: [public/index.html#L295](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L295), [public/app.js#L155](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L155)
5. Modal de sustitucion `#event-modal`.
   Evidencia: [public/index.html#L342](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L342), [public/app.js#L949](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L949)

## Flujo de uso real soportado por la web

Flujo verificable hoy:

1. Usuario puede registrarse o iniciar sesion.
   Evidencia: [public/app.js#L650](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L650), [public/app.js#L680](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L680)
2. Usuario autenticado ve menu con tres opciones: empezar partido, configurar equipo, ver partidos guardados.
   Evidencia: [public/index.html#L56](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L56)
3. En configuracion de equipo puede guardar nombre del equipo y una lista de jugadores con dorsal, posicion y flag de titular.
   Evidencia: [public/index.html#L94](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L94), [public/app.js#L764](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L764)
4. Para iniciar partido, la web exige que exista `teamConfig.teamName` y al menos un jugador en memoria/localStorage.
   Evidencia: [public/app.js#L521](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L521)
5. Al iniciar partido, la web crea el partido con `home`, `away`, `playsAs` y una `lineup` derivada del equipo local en memoria. El cronometro arranca automaticamente.
   Evidencia: [public/app.js#L513](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L513)
6. Durante el partido, el usuario puede:
   - Cambiar entre equipo propio y rival.
   - Elegir zona del campo.
   - Elegir dorsal del equipo propio.
   - Activar modificadores.
   - Elegir un tipo de evento.
   - Confirmar el evento o, en varios casos, dispararlo al cerrar el modal.
   Evidencia: [public/index.html#L218](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L218), [public/index.html#L251](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L251), [public/app.js#L918](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L918), [public/app.js#L933](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L933), [public/app.js#L939](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L939), [public/app.js#L1066](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L1066)
7. Puede pausar/reanudar el cronometro, resetearlo y deshacer el ultimo evento persistido.
   Evidencia: [public/app.js#L846](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L846), [public/app.js#L868](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L868), [public/app.js#L876](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L876)
8. Puede finalizar partido, pero esa accion solo resetea estado de frontend; no existe llamada backend de cierre.
   Evidencia: [public/app.js#L581](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L581)
9. Desde partidos guardados puede listar, ver eventos, exportar JSON y borrar partidos.
   Evidencia: [public/app.js#L170](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L170), [public/app.js#L219](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L219), [public/app.js#L267](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L267), [public/app.js#L256](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L256)

## Tipos de eventos realmente expuestos en la UI

Los botones visibles hoy en la UI son estos:

- `Gol`
- `Tiro a puerta`
- `Tiro fuera`
- `Centro`
- `Falta`
- `Intercepción` con texto visible `Intercepcion`
- `Despeje`
- `Corner`
- `Falta lateral`
- `Cambio`
- `Tarjeta amarilla` con texto visible `Amarilla`
- `Tarjeta roja` con texto visible `Roja`

Evidencia: [public/index.html#L260](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L260)

Importante: esto no coincide con el README ni con las seeds de `event_types`, que solo incluyen 7 tipos. Ver gaps en [open-questions-and-gaps.md](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/docs/open-questions-and-gaps.md).

## Dependencias concretas del navegador

Dependencias directas observables:

- DOM imperativo con `document.getElementById`, `querySelectorAll`, `classList`, `innerHTML`, `appendChild`, `createElement`.
  Evidencia: [public/app.js#L32](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L32) en adelante
- `window.addEventListener("DOMContentLoaded", ...)`.
  Evidencia: [public/app.js#L645](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L645)
- `localStorage` para sesion y configuracion de equipo.
  Evidencia: [public/app.js#L38](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L38), [public/app.js#L56](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L56)
- `fetch` para todo el backend.
  Evidencia: [public/app.js#L183](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L183), [public/app.js#L552](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L552), [public/app.js#L628](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L628)
- `Blob`, `URL.createObjectURL`, enlace `<a>` dinamico y descarga.
  Evidencia: [public/app.js#L267](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L267)
- `alert`.
  Evidencia: [public/app.js#L523](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L523), [public/app.js#L608](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L608)
- `confirm`.
  Evidencia: [public/app.js#L257](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L257)
- `setInterval`, `clearInterval`, `Date.now`.
  Evidencia: [public/app.js#L477](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L477), [public/app.js#L485](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L485)
- `Date` y `toLocaleString` para formatear lista de partidos.
  Evidencia: [public/app.js#L187](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L187)
- Dependencia de Bootstrap via CDN y CSS custom.
  Evidencia: [public/index.html#L7](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L7), [public/index.html#L13](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html#L13)

## Logica acoplada a APIs del navegador

### DOM

La mayor parte de la app esta fuertemente acoplada al DOM. La navegacion entre pantallas se hace ocultando/mostrando secciones concretas. La composicion de jugadores, partidos y eventos usa `innerHTML` y nodos dinamicos.

Evidencia: [public/app.js#L114](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L114), [public/app.js#L170](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L170), [public/app.js#L283](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L283), [public/app.js#L441](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L441)

### `localStorage`

La sesion no usa cookies ni token. Se persiste el objeto de usuario completo en `soccertag_user` y la configuracion de equipo en `soccertag_team_<username>`.

Evidencia: [public/app.js#L38](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L38), [public/app.js#L56](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L56)

### `fetch`

El frontend asume rutas relativas y respuestas JSON sin capa de abstraccion. Tampoco hay tratamiento sistematico de errores HTTP.

Evidencia: [public/app.js#L183](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L183), [public/app.js#L552](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L552), [public/app.js#L628](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L628)

### `window`

El bootstrap de toda la app depende de `DOMContentLoaded`.

Evidencia: [public/app.js#L645](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L645)

### `Blob` / descarga local

La exportacion JSON del listado de partidos se resuelve enteramente en cliente con `Blob` y `URL.createObjectURL`.

Evidencia: [public/app.js#L267](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L267)

### `alert` / `confirm`

Hay UX bloqueante del navegador para errores y confirmacion de borrado.

Evidencia: [public/app.js#L257](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L257), [public/app.js#L523](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L523), [public/app.js#L608](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L608)

## Que puede reutilizarse solo conceptualmente

Estas partes son trasladables como concepto, no como codigo literal para iPad:

- Modelo mental de flujo: acceso -> configurar equipo -> iniciar partido -> etiquetar -> ver/exportar historico.
- Composer de evento basado en: equipo, tipo, dorsal, zona, modificadores.
- Scoreboard derivado de eventos persistidos.
- Distincion entre titulares y banquillo.
- Lista de eventos recientes y accion de undo.
- Export bundle `{ meta, lineup, events }`.

No es reutilizable tal cual:

- Todo [public/app.js](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js), por su acoplamiento a DOM/browser.
- Todo [public/index.html](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/index.html), por estructura HTML y clases de Bootstrap.
- Gran parte de [public/styles.css](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/styles.css), por responder a layout fijo web y selectores HTML concretos.

## Observaciones relevantes para iPad

- La finalizacion de partido no persiste estado de cerrado.
- La sustitucion en frontend solo registra un evento `Cambio` y muta el estado local; no llama al endpoint backend especifico de sustitucion.
  Evidencia: [public/app.js#L971](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L971), [server/routes/app.ts#L98](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L98)
- La web construye `lineup` con `playerId = index + 1`, pero no envia `teamId`; por tanto el backend no inserta `match_lineups`.
  Evidencia: [public/app.js#L544](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/public/app.js#L544), [server/routes/app.ts#L424](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L424)
- El export puede devolver `lineup.ownTeam.starting` y `bench` vacios incluso si la UI local conoce la alineacion.
  Evidencia: [server/routes/app.ts#L587](/Users/nimpedrojo/Documents/Desarrollo/SoccerTag/server/routes/app.ts#L587)
