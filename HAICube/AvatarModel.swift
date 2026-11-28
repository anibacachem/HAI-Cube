import SwiftUI
import UIKit

/// Estado compartido del avatar. Lo leen todas las vistas 3D (vista normal y las 4 caras del cubo).
final class AvatarModel: ObservableObject {
    @Published var tint: UIColor = UIColor(red: 0.80, green: 0.55, blue: 0.30, alpha: 1)
    /// Segundo color del pelaje (patas, pecho y hocico). `nil` = la mascota es de un solo color.
    @Published var secondaryTint: UIColor?
    /// Proporción ancho/alto del sujeto de la foto. `nil` = todavía no hay foto (se usa el perro tal cual).
    @Published var aspect: Double?
    /// Rotación acumulada (radianes) controlada por el gesto de arrastre.
    var yaw: Float = 0.5
    /// Marca de tiempo del último toque; dispara el salto.
    var jumpStart: TimeInterval = -10
}
