# Edge Cases Tested

## Casos cubiertos

- acumulado correcto al pausar
- restauracion de partido activo desde persistencia local
- restauracion tras background manteniendo tiempo corrido
- `resume` no reinicia accidentalmente el tiempo ya acumulado

Tests: [ActiveMatchStoreTests.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Tests/ActiveMatchStoreTests.swift)

## Casos no cubiertos aun

- cambio de reloj del sistema mientras el partido esta corriendo
- corrupcion de SwiftData
- multiples partidos activos locales, que hoy no se soportan
