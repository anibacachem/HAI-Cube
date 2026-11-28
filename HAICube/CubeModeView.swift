import SwiftUI

/// Simula el HAIcube: 4 vistas del mismo avatar dispuestas en cruz, cada una orientada
/// hacia el centro, como se proyectaría sobre una pirámide invertida (efecto Pepper's ghost).
struct CubeModeView: View {
    @ObservedObject var model: AvatarModel

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height) / 3
            ZStack {
                Color.black
                face(rotation: 180, offset: 0, side: side).offset(y: -side)   // arriba
                face(rotation: 0, offset: .pi, side: side).offset(y: side)    // abajo
                face(rotation: 90, offset: -.pi / 2, side: side).offset(x: -side) // izquierda
                face(rotation: -90, offset: .pi / 2, side: side).offset(x: side)  // derecha
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
    }

    private func face(rotation: Double, offset: Float, side: CGFloat) -> some View {
        AvatarView(model: model, yawOffset: offset, interactive: false)
            .frame(width: side, height: side)
            .rotationEffect(.degrees(rotation))
    }
}
