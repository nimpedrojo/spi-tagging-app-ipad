# Recuperación del partido activo durante F1

En F1 se mantiene el esquema SwiftData de la base. `StoredActiveMatch` conserva ID, equipos, lado, periodo, estado del reloj, acumulado, ancla del tramo y marcador visible. El arranque lee la sesión y el último activo guardado. Un fallo de apertura o lectura muestra recuperación con «Reintentar». Antes de abrir un store SQLite existente se protege el almacén y sus auxiliares con una copia. Si SwiftData falla, se reponen los archivos existentes que modificó. Si esa reposición falla, se conserva la copia para recuperación.

En directo, «Salir y conservar» vuelve al menú sin modificar el reloj guardado ni borrar filas. El menú vuelve a dar acceso al mismo partido. Cerrar sesión elimina únicamente las filas de sesión tras guardar. El reloj suspendido se mantiene pausado y el que estaba corriendo sigue usando el cálculo legado a partir de su ancla. El cierre durable y el reloj monotónico con recuperación explícita pertenecen a F2.

Un alta o actualización se guarda por ID. Conservar otras filas de activo evita que un alta borre capturas previas. En F1 el menú ofrece el último activo y el historial sigue siendo el legado. F2 sustituirá ese modelo con el núcleo local.

[Arranque](../App/SoccerTagiPadApp.swift), [store de partido](../Application/Match/ActiveMatchStore.swift) y [backlog](audit/implementation-backlog.md).
