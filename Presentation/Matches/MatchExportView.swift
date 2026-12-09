import SwiftUI
import UniformTypeIdentifiers

struct MatchExportView: View {
    @Environment(AppDependencies.self) private var dependencies
    let matchID: UUID
    @State private var snapshot: LocalMatchExport?
    @State private var format = LocalMatchExport.Format.canonical
    @State private var staged: URL?
    @State private var document: ExportDocument?
    @State private var showFiles = false
    @State private var error: String?

    var body: some View {
        Form {
            if let snapshot {
                Section("Formato") {
                    Picker("Formato de exportación", selection: $format) {
                        ForEach(LocalMatchExport.Format.allCases) { Text($0.title).tag($0) }
                    }
                    .accessibilityIdentifier("export-format")
                    if snapshot.match.phase != .closed {
                        Label("Partido abierto · exportación parcial", systemImage: "clock")
                    }
                    if format == .legacy {
                        ForEach(snapshot.legacy().omissions, id: \.self) { Text($0) }
                    } else {
                        Text("Incluye cronología, correcciones, anulaciones y orientación del partido.")
                    }
                }
                Section {
                    if let staged {
                        ShareLink(item: staged) { Label("Compartir JSON", systemImage: "square.and.arrow.up").frame(minHeight: 44) }
                            .accessibilityIdentifier("share-match-json")
                        Button {
                            do {
                                document = try ExportDocument(data: Data(contentsOf: staged))
                                showFiles = true
                                error = nil
                            } catch { self.error = "No se pudo leer el fichero preparado." }
                        } label: { Label("Guardar en Archivos", systemImage: "folder").frame(minHeight: 44) }
                        .accessibilityIdentifier("save-match-json")
                    } else {
                        Button {
                            do {
                                staged = try snapshot.stage(format)
                                error = nil
                            } catch { self.error = "No se pudo preparar el fichero. Comprueba el espacio disponible y vuelve a intentarlo." }
                        } label: { Label("Preparar JSON", systemImage: "doc.badge.plus").frame(minHeight: 44) }
                        .accessibilityIdentifier("prepare-match-json")
                    }
                }
            }
            if let error {
                Section {
                    Text(error).foregroundStyle(.red)
                    if snapshot == nil { Button("Reintentar", action: load) }
                }
            }
        }
        .navigationTitle("Exportar partido")
        .task { if snapshot == nil { load() } }
        .onChange(of: format) { discardStagedFile(); error = nil }
        .onDisappear { discardStagedFile() }
        .fileExporter(isPresented: $showFiles, document: document, contentType: .json,
                      defaultFilename: staged?.deletingPathExtension().lastPathComponent) { result in
            if case let .failure(failure) = result, (failure as? CocoaError)?.code != .userCancelled {
                error = "No se pudo guardar el fichero en Archivos."
            }
        }
    }

    private func load() {
        do {
            snapshot = try dependencies.matches.exportSnapshot(matchID: matchID)
            error = nil
        } catch { self.error = "No se pudo leer la instantánea del partido." }
    }

    private func discardStagedFile() {
        if let staged { try? FileManager.default.removeItem(at: staged.deletingLastPathComponent()) }
        staged = nil
        document = nil
    }
}

private struct ExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
