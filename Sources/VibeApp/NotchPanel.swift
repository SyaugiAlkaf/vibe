// AppKit panel and controller. The panel is sized once to its maximum
// expected dimensions; the SwiftUI view morphs inside without resizing
// the window itself, which keeps the Mission Control / Spaces behavior
// stable across state transitions.
import AppKit
import Combine
import SwiftUI

@MainActor
final class NotchPanel: NSPanel {
    init(contentRect: NSRect, hosting: NSView) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        level = .statusBar
        collectionBehavior = [.fullScreenAuxiliary, .canJoinAllSpaces, .ignoresCycle]
        hidesOnDeactivate = false
        isMovable = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        // The panel is oversized (900×300) to give SwiftUI room to morph
        // between states without resizing the window. Most of that area is
        // transparent padding. vibe has zero click-driven UI — every
        // interaction is a global hotkey — so we pass mouse events through
        // to whatever's underneath. Prevents us from eating menu-bar icon
        // clicks and window close buttons that overlap our bounds.
        ignoresMouseEvents = true
        contentView = hosting
        isReleasedWhenClosed = false
    }

    override var canBecomeKey:  Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class NotchPanelController {
    let panel: NotchPanel
    let model: AppModel
    private let hosting: NSHostingView<AnyView>
    private var fullscreenMonitor: FullscreenMonitor!
    private var suppressedByFullscreen = false
    private var mouseGateCancellable: AnyCancellable?
    private var shrinkWorkItem: DispatchWorkItem?

    /// Compact frame used when the notch is idle / closed — sized just
    /// around the pill so clicks beside the notch reach the menu bar.
    private static let closedPanelSize = NSSize(width: 340, height: 48)
    /// Roomy frame used when the notch is opened — gives SwiftUI space
    /// to morph between picker/preview/stack/sessions without clipping.
    private static let openedPanelSize = NSSize(width: 900, height: 300)

    init(model: AppModel) {
        self.model = model
        let root = AnyView(NotchView(model: model).environment(\.colorScheme, .dark))
        self.hosting = NSHostingView(rootView: root)

        let rect = NSRect(origin: .zero, size: Self.closedPanelSize)
        self.panel = NotchPanel(contentRect: rect, hosting: hosting)
        hosting.frame = rect

        self.fullscreenMonitor = FullscreenMonitor { [weak self] fullscreen in
            MainActor.assumeIsolated { self?.handleFullscreen(fullscreen) }
        }

        mouseGateCancellable = model.$state
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.panel.ignoresMouseEvents = !self.model.wantsMouseInteraction
                self.updatePanelSize()
            }
    }

    /// Resizes the panel to match the current open/closed state. Grows
    /// instantly when opening so SwiftUI has room to morph; delays the
    /// shrink so the close animation finishes before we clip the panel.
    private func updatePanelSize() {
        shrinkWorkItem?.cancel()
        if model.isOpened {
            applySize(Self.openedPanelSize)
        } else {
            let item = DispatchWorkItem { [weak self] in
                guard let self, !self.model.isOpened else { return }
                self.applySize(Self.closedPanelSize)
            }
            shrinkWorkItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55, execute: item)
        }
    }

    private func applySize(_ size: NSSize) {
        guard let screen = model.screen else { return }
        let origin = NSPoint(
            x: screen.frame.midX - size.width / 2,
            y: screen.frame.maxY - size.height
        )
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        hosting.frame = NSRect(origin: .zero, size: size)
    }

    /// Snaps the panel to the requested display. Logs geometry so we can
    /// debug positioning issues by tailing stderr.
    func reposition(target: DisplayTarget) {
        guard let pick = ScreenPicker.pick(target: target) else {
            panel.orderOut(nil)
            return
        }
        snap(to: pick.screen, hasHardwareNotch: pick.hasHardwareNotch)
    }

    /// Snaps the panel to a specific screen chosen from the dropdown
    /// picker. Auto-detects whether that screen has a hardware notch via
    /// `safeAreaInsets.top` and adapts the pill geometry accordingly.
    func reposition(toScreen screen: NSScreen) {
        snap(to: screen, hasHardwareNotch: screen.safeAreaInsets.top > 0)
    }

    private func snap(to screen: NSScreen, hasHardwareNotch: Bool) {
        model.notchSize = screen.notchSize
        model.hasHardwareNotch = hasHardwareNotch
        model.screen = screen

        logGeometry(screen: screen, notchSize: screen.notchSize, hasHardwareNotch: hasHardwareNotch)

        // Reposition through applySize so the panel frame AND the hosting
        // view frame are set together and re-centered on the notch.
        // Moving only the origin (and trusting the current panel size)
        // left a stale hosting frame, which drifted the SwiftUI pill to
        // one side after a screen-picker reposition.
        shrinkWorkItem?.cancel()
        applySize(model.isOpened ? Self.openedPanelSize : Self.closedPanelSize)

        fullscreenMonitor.setTarget(screen)
        if !suppressedByFullscreen {
            panel.orderFrontRegardless()
        }
    }

    private func handleFullscreen(_ fullscreen: Bool) {
        suppressedByFullscreen = fullscreen
        if fullscreen {
            panel.orderOut(nil)
            FileHandle.standardError.write(
                Data("[vibe.fullscreen] notch hidden — fullscreen detected on target display\n".utf8)
            )
        } else {
            panel.orderFrontRegardless()
            FileHandle.standardError.write(
                Data("[vibe.fullscreen] notch restored — fullscreen exited\n".utf8)
            )
        }
    }

    private func logGeometry(screen: NSScreen, notchSize: CGSize, hasHardwareNotch: Bool) {
        let gap = screen.frame.maxY - screen.visibleFrame.maxY
        let msg = "[vibe.geom] screen=\(Int(screen.frame.width))x\(Int(screen.frame.height)) " +
            "safeAreaTop=\(screen.safeAreaInsets.top) visibleFrameGap=\(gap) " +
            "statusThickness=\(NSStatusBar.system.thickness) " +
            "→ notchSize=\(notchSize) hardwareNotch=\(hasHardwareNotch)\n"
        FileHandle.standardError.write(Data(msg.utf8))
    }
}
