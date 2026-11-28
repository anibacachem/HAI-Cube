import RealityKit
import UIKit

/// Plantilla procedural de perro hecha con primitivas.
/// Es un marcador de posición: más adelante se reemplaza por un USDZ modelado en Blender
/// conservando la misma API (tint, cola, salto).
final class DogAvatar {
    let root = Entity()
    private let body = Entity()
    private let tailPivot = Entity()
    private let head = Entity()
    private var materials: [(ModelEntity, Role)] = []

    private enum Role { case primary, accent, dark }

    init(tint: UIColor) {
        build()
        apply(tint: tint)
    }

    func apply(tint: UIColor) {
        let accent = tint.adjusted(brightness: 0.8)
        let light = tint.adjusted(brightness: 1.25, saturation: 0.6)
        for (entity, role) in materials {
            switch role {
            case .primary: entity.model?.materials = [SimpleMaterial(color: tint, roughness: 0.7, isMetallic: false)]
            case .accent: entity.model?.materials = [SimpleMaterial(color: accent, roughness: 0.7, isMetallic: false)]
            case .dark: break
            }
        }
        snout?.model?.materials = [SimpleMaterial(color: light, roughness: 0.7, isMetallic: false)]
    }

    private var snout: ModelEntity?

    private func add(_ mesh: MeshResource, role: Role, at p: SIMD3<Float>, to parent: Entity) -> ModelEntity {
        let color: UIColor = role == .dark ? UIColor(white: 0.08, alpha: 1) : .gray
        let e = ModelEntity(mesh: mesh, materials: [SimpleMaterial(color: color, roughness: 0.5, isMetallic: false)])
        e.position = p
        parent.addChild(e)
        materials.append((e, role))
        return e
    }

    private func build() {
        root.addChild(body)

        _ = add(.generateBox(size: [0.30, 0.28, 0.52], cornerRadius: 0.10), role: .primary, at: [0, 0.34, 0], to: body)

        head.position = [0, 0.52, 0.30]
        body.addChild(head)
        _ = add(.generateSphere(radius: 0.16), role: .primary, at: .zero, to: head)
        let s = add(.generateBox(size: [0.13, 0.10, 0.14], cornerRadius: 0.045), role: .primary, at: [0, -0.04, 0.15], to: head)
        snout = s
        _ = add(.generateSphere(radius: 0.028), role: .dark, at: [0, 0.015, 0.075], to: s)
        _ = add(.generateSphere(radius: 0.022), role: .dark, at: [-0.065, 0.04, 0.12], to: head)
        _ = add(.generateSphere(radius: 0.022), role: .dark, at: [0.065, 0.04, 0.12], to: head)

        for side: Float in [-1, 1] {
            let ear = add(.generateBox(size: [0.045, 0.16, 0.09], cornerRadius: 0.02), role: .accent, at: [side * 0.13, 0.09, -0.02], to: head)
            ear.orientation = simd_quatf(angle: side * 0.45, axis: [0, 0, -1])
        }

        for x: Float in [-0.10, 0.10] {
            for z: Float in [-0.18, 0.18] {
                _ = add(.generateBox(size: [0.09, 0.22, 0.09], cornerRadius: 0.035), role: .accent, at: [x, 0.11, z], to: body)
            }
        }

        tailPivot.position = [0, 0.42, -0.26]
        body.addChild(tailPivot)
        _ = add(.generateBox(size: [0.05, 0.05, 0.22], cornerRadius: 0.025), role: .accent, at: [0, 0, -0.11], to: tailPivot)
    }

    /// Anima: respiración, cabeceo, meneo de cola y salto al tocar.
    func update(time t: TimeInterval, yaw: Float, jumpStart: TimeInterval) {
        root.orientation = simd_quatf(angle: yaw, axis: [0, 1, 0])

        let breathe = 1 + 0.015 * Float(sin(t * 2.2))
        body.scale = [1, breathe, 1]

        head.orientation = simd_quatf(angle: 0.08 * Float(sin(t * 1.3)), axis: [0, 0, 1])

        let wag = 0.55 * Float(sin(t * 9))
        tailPivot.orientation = simd_quatf(angle: wag, axis: [0, 1, 0]) * simd_quatf(angle: 0.9, axis: [1, 0, 0])

        let dt = t - jumpStart
        var y: Float = 0
        if dt >= 0 && dt < 0.5 { y = 0.22 * Float(sin(dt / 0.5 * .pi)) }
        body.position = [0, y, 0]
    }
}

extension UIColor {
    func adjusted(brightness b: CGFloat = 1, saturation s: CGFloat = 1) -> UIColor {
        var h: CGFloat = 0, sat: CGFloat = 0, br: CGFloat = 0, a: CGFloat = 0
        getHue(&h, saturation: &sat, brightness: &br, alpha: &a)
        return UIColor(hue: h, saturation: min(1, sat * s), brightness: min(1, br * b), alpha: a)
    }
}
