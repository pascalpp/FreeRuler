import Cocoa

final class RulerFreeRotation {
    let controller: RulerController
    private let pivot: NSPoint
    private let initialDegrees: CGFloat
    private let axisDegrees: CGFloat
    private var lastMouseLocation: NSPoint
    private var clickMonitor: Any?

    init(controller: RulerController, mouseLocation: NSPoint) {
        self.controller = controller
        pivot = controller.rulerWindow.zeroPoint()
        initialDegrees = controller.rulerWindow.rotationDegrees
        lastMouseLocation = mouseLocation

        let orientation: Orientation = controller.rulerWindow.isRuleVisible(.horizontal) ? .horizontal : .vertical
        let geometry = ZeroCornerGeometry(zeroCorner: controller.state.settings.zeroCorner)
        switch (orientation, geometry.growthDirection(for: orientation)) {
        case (.horizontal, .positive): axisDegrees = 0
        case (.horizontal, .negative): axisDegrees = 180
        case (.vertical, .positive): axisDegrees = -90
        case (.vertical, .negative): axisDegrees = 90
        }
    }

    deinit {
        stopMonitoringClicks()
    }

    func monitorClicks(onFinish: @escaping (Bool) -> Void) {
        guard clickMonitor == nil else { return }

        clickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self = self else { return event }

            let clickedRuler = event.type == .leftMouseDown && event.window === self.controller.rulerWindow
            onFinish(clickedRuler)
            return clickedRuler ? nil : event
        }
    }

    func update(at mouseLocation: NSPoint) {
        guard mouseLocation != lastMouseLocation else { return }
        lastMouseLocation = mouseLocation

        let dx = mouseLocation.x - pivot.x
        let dy = mouseLocation.y - pivot.y
        // The direction becomes unstable when the pointer passes close to the origin.
        guard hypot(dx, dy) >= 8 else { return }

        let mouseDegrees = atan2(-dy, dx) * 180 / .pi
        controller.previewRotation(degrees: mouseDegrees - axisDegrees, around: pivot)
    }

    func finish(keepAngle: Bool, at mouseLocation: NSPoint? = nil) {
        stopMonitoringClicks()
        if keepAngle {
            if let mouseLocation = mouseLocation {
                update(at: mouseLocation)
            }
            controller.setRotation(degrees: controller.rulerWindow.rotationDegrees)
        } else {
            controller.previewRotation(degrees: initialDegrees, around: pivot)
        }
    }

    private func stopMonitoringClicks() {
        guard let monitor = clickMonitor else { return }
        clickMonitor = nil
        NSEvent.removeMonitor(monitor)
    }
}
