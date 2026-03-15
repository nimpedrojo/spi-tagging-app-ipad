# Next Steps

## Mejoras solo de cliente iPad

- separar parte de la coordinación de [LiveMatchViewModel.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Presentation/LiveMatch/LiveMatchViewModel.swift) si el flujo en vivo sigue creciendo
- añadir UI tests básicos de acceso, nuevo partido y partido en vivo
- mejorar feedback visual de sincronización sin introducir estados complejos innecesarios
- revisar accesibilidad táctil y tamaños de interacción en iPad real

## Mejoras que dependen del backend

- introducir idempotencia real para registro de eventos
- definir si existe cierre formal de partido en backend y su contrato
- clarificar si `equipo` debe enviarse como `Equipo propio` / `Equipo rival` o como códigos estables
- documentar contratos de catálogos y su estabilidad para móvil

## Mejoras que requieren validación en campo

- comprobar si el flujo de cronómetro y eventos aguanta una operativa de partido completa sin fricción
- medir frecuencia real de pérdida de conectividad y volumen típico de pendientes
- validar si la lista reciente de eventos es suficiente o si hace falta una navegación de timeline más rápida
- validar si la configuración mínima actual cubre las necesidades previas al partido
