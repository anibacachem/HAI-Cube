import RealityKit
import UIKit

/// Plantilla de perro. Carga `PerroBase.usdz` (modelado en Blender) y, si no lo encuentra,
/// usa un perro procedural hecho con primitivas como respaldo. Misma API en ambos casos
/// (tint, cola, salto).
final class DogAvatar {
    let root = Entity()
    private let body = Entity()
    private var tailPivot = Entity()
    private var head = Entity()
    private var materials: [(ModelEntity, Role)] = []

    // Giro base y eje de la cabeza y la cola. En el perro procedural son fijos;
    // en el USDZ se calculan al cargarlo, porque Blender usa Z como "arriba".
    private var usesUSDZ = false
    private var headBase = simd_quatf(angle: 0, axis: [0, 0, 1])
    private var headAxis: SIMD3<Float> = [0, 0, 1]
    private var tailBase = simd_quatf(angle: 0.9, axis: [1, 0, 0])
    private var tailAxis: SIMD3<Float> = [0, 1, 0]

    // Piezas que se mueven o se escalan para cambiar las proporciones (solo en el USDZ)
    private enum Kind { case front, rear, body }
    private struct Part {
        let entity: Entity
        let basePosition: SIMD3<Float>
        let kind: Kind
        let girthScaled: Bool   // true: también se engorda o adelgaza (cuello y pecho)
    }
    private var parts: [Part] = []
    private var targetShape: (length: Float, girth: Float) = (1, 1)
    private var currentShape: (length: Float, girth: Float) = (1, 1)
    private var lastShapeTime: TimeInterval?
    // Adelante, arriba y al costado, medidos en el sistema de ejes del modelo
    private var forward: SIMD3<Float> = [0, 0, 1]
    private var up: SIMD3<Float> = [0, 1, 0]
    private var side: SIMD3<Float> = [1, 0, 0]

    private enum Role { case primary, accent, dark }

    init(tint: UIColor) {
        if !loadUSDZ() { build() }
        apply(tint: tint)
    }

    /// Carga el modelo de Blender. Devuelve false si no existe o no tiene las piezas esperadas.
    private func loadUSDZ() -> Bool {
        guard let url = Bundle.main.url(forResource: "PerroBase", withExtension: "usdz")
                ?? Bundle.main.url(forResource: "PerroBase", withExtension: "usdz", subdirectory: "Modelos"),
              let model = try? Entity.load(contentsOf: url),
              let h = model.findEntity(named: "Cabeza"),
              let t = model.findEntity(named: "Cola") else { return false }

        root.addChild(body)
        body.addChild(model)

        // El perro es más largo que alto. Si quedó "parado" al revés, se acuesta sobre sus patas.
        let size = model.visualBounds(relativeTo: body).extents
        if size.y > size.z { model.orientation = simd_quatf(angle: -.pi / 2, axis: [1, 0, 0]) }

        head = h
        tailPivot = t
        headBase = h.orientation
        tailBase = t.orientation
        // Cuál es "arriba" y "adelante" dentro del sistema de ejes de cada pieza
        if let p = h.parent { headAxis = p.convert(direction: [0, 0, 1], from: root) }
        if let p = t.parent { tailAxis = p.convert(direction: [0, 1, 0], from: root) }
        collectParts(from: model)
        usesUSDZ = true
        return true
    }

    /// Anota la posición original de las piezas que cambian con las proporciones.
    private func collectParts(from model: Entity) {
        guard let frame = model.findEntity(named: "Cuerpo")?.parent else { return }
        forward = frame.convert(direction: [0, 0, 1], from: root)
        up = frame.convert(direction: [0, 1, 0], from: root)
        side = frame.convert(direction: [1, 0, 0], from: root)

        let groups: [(Kind, [String])] = [
            (.front, ["Cabeza", "Hocico", "Nariz", "Ojo_I", "Ojo_D", "Oreja_I", "Oreja_D",
                      "Pata_Del_I", "Pata_Del_D", "Cuello", "Pecho"]),
            (.rear, ["Cola", "Pata_Tras_I", "Pata_Tras_D"]),
            (.body, ["Cuerpo"]),
        ]
        for (kind, names) in groups {
            for name in names {
                guard let e = model.findEntity(named: name) else { continue }
                parts.append(Part(entity: e, basePosition: e.position, kind: kind,
                                  girthScaled: name == "Cuello" || name == "Pecho"))
            }
        }
    }

    /// Convierte la proporción ancho/alto de la foto en (largo, grosor) del cuerpo.
    /// 1.4 es la proporción del perro actual. El largo varía hasta ±20 % y el grosor hasta ±10 %.
    static func proportions(aspect: Double?) -> (length: Float, girth: Float) {
        guard let aspect else { return (1, 1) }
        let ratio = Float(aspect) / 1.4
        let length = min(1.2, max(0.8, 1 + (ratio - 1) * 0.5))
        // Si el cuerpo se alarga, se adelgaza un poco (y al revés)
        let girth = min(1.1, max(0.9, 1 - (length - 1) * 0.5))
        return (length, girth)
    }

    /// Define las proporciones a las que quiere llegar el perro. El cambio se hace suave en `update`.
    func apply(aspect: Double?) {
        guard usesUSDZ else { return }
        targetShape = DogAvatar.proportions(aspect: aspect)
    }

    /// Acerca las proporciones actuales a las deseadas un poco en cada cuadro (~0,3 s en llegar).
    private func smoothShape(time t: TimeInterval) {
        defer { lastShapeTime = t }
        guard usesUSDZ, let last = lastShapeTime else { return }
        let dt = Float(min(max(t - last, 0), 0.1))
        let k = 1 - exp(-10 * dt)
        let dL = targetShape.length - currentShape.length
        let dG = targetShape.girth - currentShape.girth
        guard abs(dL) > 0.0005 || abs(dG) > 0.0005 else { return }
        currentShape = (currentShape.length + dL * k, currentShape.girth + dG * k)
        layoutShape(length: currentShape.length, girth: currentShape.girth)
    }

    /// Alarga o acorta el cuerpo y lo engorda o adelgaza, moviendo las piezas para que sigan unidas.
    private func layoutShape(length: Float, girth: Float) {
        let shift = (length - 1) * 0.26   // mitad del cambio de largo del cuerpo (mide 0,52 m)
        func axis(_ v: SIMD3<Float>) -> SIMD3<Float> { [abs(v.x), abs(v.y), abs(v.z)] }
        let lenAxis = axis(forward), thick = axis(up) + axis(side)

        for p in parts {
            switch p.kind {
            case .front: p.entity.position = p.basePosition + forward * shift
            case .rear: p.entity.position = p.basePosition - forward * shift
            case .body: p.entity.scale = lenAxis * length + thick * girth
            }
            if p.girthScaled { p.entity.scale = lenAxis + thick * girth }
        }
    }

    /// Recorre una entidad y todas sus hijas.
    private func forEachEntity(_ e: Entity, _ f: (Entity) -> Void) {
        f(e)
        for c in e.children { forEachEntity(c, f) }
    }

    /// Pinta el USDZ según el nombre de cada pieza (nariz y ojos conservan su material oscuro).
    private func tintUSDZ(_ tint: UIColor, secondary: UIColor?) {
        func mat(_ c: UIColor) -> Material { SimpleMaterial(color: c, roughness: 0.7, isMetallic: false) }
        let accent = mat(tint.adjusted(brightness: 0.8))
        let light = mat(tint.adjusted(brightness: 1.25, saturation: 0.6))
        let primary = mat(tint)
        // Con segundo color (por ejemplo pecho blanco), patas, pecho y hocico lo usan.
        // Sin segundo color, quedan como antes: hocico claro y patas más oscuras.
        let second = secondary.map { mat($0) }
        forEachEntity(body) { e in
            guard var m = e.components[ModelComponent.self] else { return }
            switch e.name {
            case "Cuerpo", "Cabeza", "Cuello": m.materials = [primary]
            case "Pecho": m.materials = [second ?? primary]
            case "Hocico": m.materials = [second ?? light]
            case "Oreja_I", "Oreja_D", "Cola": m.materials = [accent]
            case let n where n.hasPrefix("Pata_"): m.materials = [second ?? accent]
            default: return
            }
            e.components.set(m)
        }
    }

    func apply(tint: UIColor, secondary: UIColor? = nil) {
        if usesUSDZ { tintUSDZ(tint, secondary: secondary); return }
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
        smoothShape(time: t)

        let breathe = 1 + 0.015 * Float(sin(t * 2.2))
        body.scale = [1, breathe, 1]

        head.orientation = simd_quatf(angle: 0.08 * Float(sin(t * 1.3)), axis: headAxis) * headBase

        let wag = 0.55 * Float(sin(t * 9))
        tailPivot.orientation = simd_quatf(angle: wag, axis: tailAxis) * tailBase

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
