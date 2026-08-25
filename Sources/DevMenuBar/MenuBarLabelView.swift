import SwiftUI
import AppKit

private enum MenuBarIconFrames {
    /// Number of frames for one direction of the fade (the full cycle mirrors this back).
    static let oneWayStepCount = 10
    private static let minAlpha = 0.25

    private static var cache: [String: [NSImage]] = [:]

    static func frames(for symbolName: String) -> [NSImage] {
        if let cached = cache[symbolName] { return cached }
        guard let base = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil) else {
            return []
        }
        let images = breathingAlphas().map { render(base, alpha: $0) }
        cache[symbolName] = images
        return images
    }

    /// A palindrome sequence (1.0 down to minAlpha, then back up) baked into
    /// discrete frames, so the label just steps through an array — no
    /// runtime opacity modifier is involved.
    private static func breathingAlphas() -> [Double] {
        let down = (0..<oneWayStepCount).map { step in
            1.0 - (1.0 - minAlpha) * Double(step) / Double(oneWayStepCount - 1)
        }
        return down + down.reversed()
    }

    private static func render(_ base: NSImage, alpha: Double) -> NSImage {
        let size = base.size
        let image = NSImage(size: size)
        image.lockFocus()
        base.draw(in: NSRect(origin: .zero, size: size), from: .zero, operation: .sourceOver, fraction: alpha)
        image.unlockFocus()
        image.isTemplate = true
        return image
    }
}

struct MenuBarLabelView: View {
    @ObservedObject var brewMonitor: BrewMonitor
    @ObservedObject var npmMonitor: NpmMonitor
    @State private var frameIndex = 0
    @State private var blinkTimer: Timer?

    /// Either package manager's own top-level tool (Homebrew itself / npm
    /// itself) has an update pending — shown as a "!" next to the icon,
    /// separate from the numeric package count.
    private var corePending: Bool {
        brewMonitor.corePending || npmMonitor.npmCoreOutdated != nil
    }

    private var totalPackageCount: Int {
        brewMonitor.upgradablePendingCount + npmMonitor.upgradablePackages.count
    }

    private var hasPending: Bool {
        corePending || totalPackageCount > 0
    }

    private var isBusy: Bool {
        brewMonitor.isBusy || npmMonitor.isBusy
    }

    private var busyFrames: [NSImage] {
        MenuBarIconFrames.frames(for: hasPending ? "wrench.and.screwdriver.fill" : "wrench.and.screwdriver")
    }

    var body: some View {
        HStack(spacing: 3) {
            if isBusy, !busyFrames.isEmpty {
                Image(nsImage: busyFrames[frameIndex % busyFrames.count])
            } else {
                Image(systemName: hasPending ? "wrench.and.screwdriver.fill" : "wrench.and.screwdriver")
            }
            if corePending {
                Text("!")
            }
            if totalPackageCount > 0 {
                Text("\(totalPackageCount)")
            }
        }
        .onAppear {
            updateBlink(isBusy)
        }
        .onChange(of: isBusy) { _, busy in
            updateBlink(busy)
        }
        .onDisappear {
            stopBlink()
        }
    }

    private func updateBlink(_ busy: Bool) {
        stopBlink()
        guard busy else { return }
        blinkTimer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { _ in
            Task { @MainActor in
                frameIndex += 1
            }
        }
    }

    private func stopBlink() {
        blinkTimer?.invalidate()
        blinkTimer = nil
        frameIndex = 0
    }
}
