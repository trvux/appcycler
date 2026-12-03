import AppKit
import SwiftUI

struct Item: Identifiable {
    let id: pid_t
    let name: String
    let icon: NSImage
}

final class Model: ObservableObject {
    @Published var items: [Item] = []
    @Published var selected = 0
}

enum Metrics {
    static var icon: CGFloat { CGFloat(Settings.iconSize) }
    static var cell: CGFloat { icon + 8 } // icon plus padding around it
    static let gap: CGFloat = 4
    static let pad: CGFloat = 10
    static let label: CGFloat = 14
    static func size(count n: Int) -> NSSize {
        let row = CGFloat(n) * cell + CGFloat(max(n - 1, 0)) * gap
        let w = max(row, 3 * cell + 2 * gap) + pad * 2 // at least three icons wide, so the app name fits
        let h = pad * 2 + cell + 2 + label
        return NSSize(width: w, height: h)
    }
}

struct BarView: View {
    @ObservedObject var model: Model
    // Read here so the bar redraws when these change; Metrics reads the same keys.
    @AppStorage(Settings.iconSizeKey) private var iconSize = Settings.defaultIconSize
    @AppStorage(Settings.glassStyleKey) private var glassStyle = "clear"
    @AppStorage(Settings.glassDarknessKey) private var glassDarkness = 0.0

    private var barGlass: Glass {
        let base: Glass = glassStyle == "regular" ? .regular : .clear
        return glassDarkness > 0 ? base.tint(.black.opacity(glassDarkness)) : base
    }

    var body: some View {
        let n = model.items.count
        let step = Metrics.cell + Metrics.gap
        let rowWidth = CGFloat(n) * Metrics.cell + CGFloat(max(n - 1, 0)) * Metrics.gap
        let _ = iconSize // dependency only: makes the bar redraw when the size changes
        GlassEffectContainer(spacing: 0) {
            VStack(spacing: 2) {
                ZStack(alignment: .topLeading) {
                    // glass "lens" that slides to the selected app
                    Color.clear
                        .frame(width: Metrics.cell, height: Metrics.cell)
                        .glassEffect(.regular.tint(.white.opacity(0.22)), in: .rect(cornerRadius: 13))
                        .offset(x: CGFloat(model.selected) * step)
                        .animation(.spring(response: 0.2, dampingFraction: 0.85), value: model.selected)
                    HStack(spacing: Metrics.gap) {
                        ForEach(Array(model.items.enumerated()), id: \.element.id) { i, item in
                            Image(nsImage: item.icon)
                                .resizable()
                                .frame(width: Metrics.icon, height: Metrics.icon)
                                .padding((Metrics.cell - Metrics.icon) / 2)
                                .scaleEffect(i == model.selected ? 1.06 : 1)
                                .animation(.spring(response: 0.2, dampingFraction: 0.85), value: model.selected)
                        }
                    }
                }
                .frame(width: rowWidth, height: Metrics.cell, alignment: .topLeading)
                Text(model.items.indices.contains(model.selected) ? model.items[model.selected].name : "")
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                    .frame(height: Metrics.label)
            }
            // Fill the panel, so the glass always matches the panel frame, even mid-resize.
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .glassEffect(barGlass, in: .rect(cornerRadius: 20))
        }
    }
}

final class Bar {
    let model = Model()
    let panel: NSPanel
    private var generation = 0

    init() {
        let host = NSHostingView(rootView: BarView(model: model))
        panel = NSPanel(contentRect: .zero,
                        styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        panel.ignoresMouseEvents = true
        panel.contentView = host
    }

    func show(items: [Item], selected: Int) {
        generation += 1
        model.items = items
        model.selected = selected
        let size = Metrics.size(count: items.count)
        guard let screen = Screens.underMouse() else { return }
        let vf = screen.visibleFrame // already excludes the Dock and menu bar
        panel.setFrame(NSRect(x: vf.midX - size.width / 2, y: vf.minY + 10,
                              width: size.width, height: size.height), display: true)
        panel.alphaValue = 1
        panel.orderFrontRegardless()
    }

    /// Renders the bar once, fully transparent, so the first real press does not pay for SwiftUI and glass setup.
    func warmUp(items: [Item]) {
        guard let screen = Screens.underMouse() else { return }
        generation += 1
        let g = generation
        model.items = items
        model.selected = 0
        let size = Metrics.size(count: items.count)
        let vf = screen.visibleFrame
        panel.setFrame(NSRect(x: vf.midX - size.width / 2, y: vf.minY + 10,
                              width: size.width, height: size.height), display: true)
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self, self.generation == g else { return } // a real show or hide took over
            self.panel.orderOut(nil)
            self.model.items = []
        }
    }

    func hide() {
        generation += 1
        let g = generation
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.08
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            if let self, self.generation == g { self.panel.orderOut(nil) }
        })
    }
}

