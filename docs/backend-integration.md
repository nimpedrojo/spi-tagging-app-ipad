# Backend Integration

## Alcance

Esta integracion usa solo contratos documentados en [current-backend-contract.md](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/docs/current-backend-contract.md).

## Endpoints integrados

- `POST /api/login`
- `POST /api/register`
- `GET /catalog/event-types`
- `GET /catalog/zones`
- `POST /api/user/team`
- `POST /api/matches`
- `POST /api/events`
- `DELETE /api/events/last?matchId=...`
- `GET /api/matches/:id/export`
- `GET /api/matches`

## Estructura

- DTOs:
  - [AuthDTOs.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Domain/API/AuthDTOs.swift)
  - [MatchDTOs.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Domain/API/MatchDTOs.swift)
  - [CommonDTOs.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Domain/API/CommonDTOs.swift)
- Dominio:
  - [AuthSession.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Domain/Models/AuthSession.swift)
  - [MatchModels.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Domain/Models/MatchModels.swift)
- Servicios:
  - [AuthenticationService.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Domain/Services/AuthenticationService.swift)
  - [MatchService.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Domain/Services/MatchService.swift)
  - [LiveAuthenticationService.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Infrastructure/Services/LiveAuthenticationService.swift)
  - [LiveMatchService.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Infrastructure/Services/LiveMatchService.swift)

## Mapeo DTO -> dominio

- `LoginResponseDTO -> AuthSession`
- `CreateMatchResponseDTO -> CreatedMatch`
- `MatchSummaryDTO -> MatchSummary`
- `MatchExportResponseDTO -> MatchExportBundle`

Codigo: [BackendMappers.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Infrastructure/Mappers/BackendMappers.swift)

## Manejo de errores

`LiveAPIClient` clasifica errores en:

- red: `APIError.network`
- validacion: `APIError.validation`
- servidor: `APIError.server`
- decodificacion: `APIError.decoding`

Codigo: [APIError.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Domain/Errors/APIError.swift), [LiveAPIClient.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Infrastructure/Networking/LiveAPIClient.swift)

## Integracion visible en UI

- acceso real: [AccessView.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Presentation/Access/AccessView.swift)
- configuracion minima: [ConfigurationView.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Presentation/Configuration/ConfigurationView.swift)
- alta de partido: [NewMatchView.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Presentation/NewMatch/NewMatchView.swift)
- partido en vivo: [LiveMatchView.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Presentation/LiveMatch/LiveMatchView.swift)
- listado de partidos: [MatchesListView.swift](/Users/nimpedrojo/Documents/Desarrollo/soccertag_ipad/Presentation/Matches/MatchesListView.swift)
