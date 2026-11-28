import SwiftUI
import PhotosUI

struct ContentView: View {
    @StateObject private var model = AvatarModel()
    @State private var pickerItem: PhotosPickerItem?
    @State private var cubeMode = false
    @State private var status: String?

    var body: some View {
        ZStack(alignment: .bottom) {
            if cubeMode {
                CubeModeView(model: model)
            } else {
                AvatarView(model: model)
                    .ignoresSafeArea()
            }

            VStack(spacing: 10) {
                if let status {
                    Text(status)
                        .font(.footnote)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(.ultraThinMaterial, in: Capsule())
                }
                HStack(spacing: 12) {
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label("Foto", systemImage: "photo")
                    }
                    .buttonStyle(.borderedProminent)

                    Toggle(isOn: $cubeMode) { Label("Cubo", systemImage: "cube") }
                        .toggleStyle(.button)
                        .buttonStyle(.bordered)
                }
                if !cubeMode {
                    Text("Arrastra para girar · toca para saltar")
                        .font(.caption2).foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 24)
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task { await analyze(item) }
        }
    }

    @MainActor
    private func analyze(_ item: PhotosPickerItem) async {
        status = "Analizando foto…"
        defer { pickerItem = nil }
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else { status = "No se pudo leer la foto"; return }
            let traits = try await Task.detached { try SubjectAnalyzer.analyze(image) }.value
            model.tint = traits.color
            model.aspect = traits.aspect
            model.secondaryTint = traits.secondaryColor
            status = "Color actualizado · proporción ancho/alto: \(String(format: "%.2f", traits.aspect)) · segundo color: \(traits.secondaryColor == nil ? "no" : "sí")"
        } catch {
            status = "No se detectó un sujeto en la foto"
        }
        try? await Task.sleep(nanoseconds: 3_000_000_000)
        status = nil
    }
}
