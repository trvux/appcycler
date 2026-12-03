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
    @Published var windowTitle: String?
}

enum Metrics {
    static let icon: CGFloat = 38
    static let cell: CGFloat = 46      // icon + padding quanh icon
    static let gap: CGFloat = 4
    static let pad: CGFloat = 10
    static let label: CGFloat = 14
    static let titleLine: CGFloat = 14
    static func size(count n: Int, hasTitle: Bool = false) -> NSSize {
        let row = CGFloat(n) * cell + CGFloat(max(n - 1, 0)) * gap
        let w = max(row, 120) + pad * 2
        let h = pad * 2 + cell + 2 + label + (hasTitle ? titleLine : 0)
        return NSSize(width: w, height: h)
    }
}

struct BarView: View {
    @ObservedObject var model: Model

    var body: some View {
        let size = Metrics.size(count: model.items.count, hasTitle: model.windowTitle != nil)
        let step = Metrics.cell + Metrics.gap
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
                Text(model.items.indices.contains(model.selected) ? model.items[model.selected].name : "")
                    .font(.system(size: 11, weight: .medium))
                    .frame(height: Metrics.label)
                if let title = model.windowTitle {
                    Text(title)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .frame(width: size.width - Metrics.pad * 2, height: Metrics.titleLine)
                }
            }
            .frame(width: size.width, height: size.height)
            .glassEffect(.clear, in: .rect(cornerRadius: 20))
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

    /// Shows or clears a window title under the app name, keeping the bar's bottom edge in place.
    func setTitle(_ title: String?) {
        model.windowTitle = title
        let size = Metrics.size(count: model.items.count, hasTitle: title != nil)
        let f = panel.frame
        panel.setFrame(NSRect(x: f.midX - size.width / 2, y: f.minY, width: size.width, height: size.height), display: true)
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

