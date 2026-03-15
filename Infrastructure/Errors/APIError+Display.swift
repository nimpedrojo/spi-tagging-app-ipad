import Foundation

extension APIError {
    var displayMessage: String {
        switch self {
        case .invalidURL:
            return "Configuracion de URL invalida"
        case .network(let message):
            return message.isEmpty ? "Error de red" : "Error de red: \(message)"
        case .invalidResponse:
            return "Respuesta HTTP invalida"
        case .validation(let message):
            return message ?? "Error de validacion"
        case .server(_, let message):
            return message ?? "Error de servidor"
        case .decoding:
            return "Error al decodificar la respuesta"
        }
    }
}
