import SwiftUI
import RealityKit
import Combine

/// Vista 3D (RealityKit, modo no-AR) compatible con iOS 17.
/// `yawOffset` permite renderizar el mismo avatar desde otro lado (caras del cubo).
struct AvatarView: UIViewRepresentable {
    @ObservedObject var model: AvatarModel
    var yawOffset: Float = 0
    var interactive = true

    func makeCoordinator() -> Coordinator { Coordinator(model: model, yawOffset: yawOffset) }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
        view.environment.background = .color(.black)
        view.renderOptions.insert(.disableMotionBlur)

        let anchor = AnchorEntity(world: .zero)
        anchor.addChild(context.coordinator.dog.root)

        let camera = PerspectiveCamera()
        camera.look(at: [0, 0.38, 0], from: [0, 0.55, 1.7], relativeTo: nil)
        anchor.addChild(camera)

        let light = DirectionalLight()
        light.light.intensity = 3500
        light.look(at: .zero, from: [0.8, 1.6, 1.2], relativeTo: nil)
        anchor.addChild(light)

        view.scene.addAnchor(anchor)

        let c = context.coordinator
        c.subscription = view.scene.subscribe(to: SceneEvents.Update.self) { [weak c] _ in
            guard let c else { return }
            let t = Date.timeIntervalSinceReferenceDate
            c.dog.update(time: t, yaw: c.model.yaw + c.yawOffset, jumpStart: c.model.jumpStart)
        }

        if interactive {
            view.addGestureRecognizer(UIPanGestureRecognizer(target: c, action: #selector(Coordinator.pan(_:))))
            view.addGestureRecognizer(UITapGestureRecognizer(target: c, action: #selector(Coordinator.tap)))
        }
        return view
    }

    func updateUIView(_ uiView: ARView, context: Context) {
        context.coordinator.dog.apply(tint: model.tint, secondary: model.secondaryTint)
        context.coordinator.dog.apply(aspect: model.aspect)
    }

    final class Coordinator: NSObject {
        let model: AvatarModel
        let yawOffset: Float
        let dog: DogAvatar
        var subscription: Cancellable?

        init(model: AvatarModel, yawOffset: Float) {
            self.model = model
            self.yawOffset = yawOffset
            self.dog = DogAvatar(tint: model.tint)
        }

        @objc func pan(_ g: UIPanGestureRecognizer) {
            let dx = g.translation(in: g.view).x
            model.yaw += Float(dx) * 0.012
            g.setTranslation(.zero, in: g.view)
        }

        @objc func tap() { model.jumpStart = Date.timeIntervalSinceReferenceDate }
    }
}
