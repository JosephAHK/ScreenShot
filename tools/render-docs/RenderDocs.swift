// Renders the README images from the app's real views. Run via tools/render-docs.sh,
// which compiles this file together with a lightly patched copy of ScreenShot/*.swift.
//
// Everything shown is neutral demo content drawn here. The overlay, toolbar, popover,
// compositor (arrow / rectangle / focus dim / censor) and OCR are the app's own code.

import AppKit
import SwiftUI

// MARK: - Output helpers

let outDir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["RENDER_OUT"] ?? "docs")
let capturesDir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["DEMO_CAPTURES"]!)
let renderScale: CGFloat = 2

func writePNG(_ image: CGImage, to url: URL) {
    let rep = NSBitmapImageRep(cgImage: image)
    try! rep.representation(using: .png, properties: [:])!.write(to: url)
    print("wrote \(url.lastPathComponent) (\(image.width)x\(image.height))")
}

func spin(_ seconds: TimeInterval) {
    RunLoop.main.run(until: Date().addingTimeInterval(seconds))
}

@MainActor
func renderSwiftUI<V: View>(_ view: V, scale: CGFloat = renderScale) -> CGImage {
    let r = ImageRenderer(content: view)
    r.scale = scale
    return r.cgImage!
}

/// Renders an AppKit view (including NSHostingView) offscreen at `scale`.
@MainActor
final class KeyableWindow: NSWindow {
    override var canBecomeKey: Bool { true }
}

/// `invisibleKey`: host the view in a fully transparent (alpha 0) key window on the main
/// display, so AppKit-backed controls draw at Retina scale and in their active state.
/// The window is never visible and nothing is read back from the screen.
@MainActor
func snapshot(_ view: NSView, size: NSSize, scale: CGFloat = renderScale, appearance: NSAppearance? = nil,
              invisibleKey: Bool = false) -> CGImage {
    let origin = invisibleKey ? (NSScreen.main?.frame.origin ?? .zero) : CGPoint(x: -20000, y: -20000)
    let window = KeyableWindow(contentRect: NSRect(origin: origin, size: size),
                               styleMask: .borderless, backing: .buffered, defer: false)
    window.isOpaque = false
    if invisibleKey {
        window.alphaValue = 0
        window.ignoresMouseEvents = true
        window.orderFrontRegardless()
        window.makeKey()
    }
    window.backgroundColor = .clear
    if let appearance { window.appearance = appearance }
    view.frame = NSRect(origin: .zero, size: size)
    window.contentView = view
    view.layoutSubtreeIfNeeded()
    spin(0.4)
    view.layoutSubtreeIfNeeded()
    view.display()
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil,
                               pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size
    view.cacheDisplay(in: view.bounds, to: rep)
    let img = rep.cgImage!
    window.contentView = nil
    window.orderOut(nil)
    window.close()
    return img
}

func layered(_ bottom: CGImage, _ top: CGImage) -> CGImage {
    let ctx = CGContext(data: nil, width: bottom.width, height: bottom.height, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let r = CGRect(x: 0, y: 0, width: bottom.width, height: bottom.height)
    ctx.draw(bottom, in: r)
    ctx.draw(top, in: r)
    return ctx.makeImage()!
}

// MARK: - Demo content (neutral, invented)

let desktopSize = CGSize(width: 1440, height: 900)
/// Selection used across the overlay shots, in top-left desktop coordinates.
let selectionTop = CGRect(x: 440, y: 156, width: 760, height: 400)

struct Wallpaper: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.16, green: 0.20, blue: 0.42), Color(red: 0.48, green: 0.27, blue: 0.55),
                                    Color(red: 0.93, green: 0.55, blue: 0.45)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(Color.white.opacity(0.07)).frame(width: 900).offset(x: 520, y: -380)
            Circle().fill(Color.white.opacity(0.05)).frame(width: 700).offset(x: -560, y: 360)
        }
    }
}

struct DemoToggle: View {
    var on: Bool
    var body: some View {
        ZStack(alignment: on ? .trailing : .leading) {
            Capsule().fill(on ? Color(red: 0.20, green: 0.78, blue: 0.35) : Color.gray.opacity(0.35))
            Circle().fill(.white).padding(2).shadow(color: .black.opacity(0.15), radius: 1, y: 1)
        }
        .frame(width: 44, height: 26)
    }
}

/// A made-up "Settings" window. Every element sits at a fixed position so the overlay
/// shots can aim annotations at it.
struct DemoAppWindow: View {
    let rowLabels = ["Name", "Email", "Card on file", "Two-factor sign-in"]
    let rowValues = ["Alex Example", "alex@example.com", "4242 4242 4242 4242", ""]

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 12).fill(Color(white: 0.985))
                .shadow(color: .black.opacity(0.35), radius: 30, y: 14)
            // Title bar
            HStack(spacing: 8) {
                Circle().fill(Color(red: 1, green: 0.37, blue: 0.34)).frame(width: 12)
                Circle().fill(Color(red: 1, green: 0.74, blue: 0.18)).frame(width: 12)
                Circle().fill(Color(red: 0.16, green: 0.79, blue: 0.25)).frame(width: 12)
            }
            .offset(x: 18, y: 16)
            Text("Settings").font(.system(size: 13, weight: .semibold)).foregroundStyle(.secondary)
                .frame(width: 1000).offset(y: 12)
            // Sidebar
            Rectangle().fill(Color(white: 0.94)).frame(width: 200, height: 584).offset(y: 44)
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(["General", "Account", "Notifications", "Appearance", "Privacy", "Storage"].enumerated()),
                        id: \.offset) { i, name in
                    Text(name).font(.system(size: 13, weight: i == 1 ? .semibold : .regular))
                        .foregroundStyle(i == 1 ? Color.white : Color.primary)
                        .padding(.horizontal, 10).frame(width: 176, height: 28, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 6).fill(i == 1 ? Color.accentColor : .clear))
                }
            }
            .offset(x: 12, y: 60)
            Rectangle().fill(Color.black.opacity(0.06)).frame(width: 1000, height: 1).offset(y: 44)

            // Content (desktop x = window x + 220, desktop y = window y + 120)
            Text("Account").font(.system(size: 22, weight: .bold)).offset(x: 240, y: 70)
            Text("Changes apply to every device you're signed in on.")
                .font(.system(size: 13)).foregroundStyle(.secondary).offset(x: 240, y: 104)
            ForEach(0..<4, id: \.self) { i in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8).fill(Color.white)
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.black.opacity(0.08)))
                    Text(rowLabels[i]).font(.system(size: 14, weight: .medium)).offset(x: 16)
                    if i == 3 {
                        DemoToggle(on: true).offset(x: 646)
                    } else {
                        Text(rowValues[i]).font(.system(size: 14, design: i == 2 ? .monospaced : .default))
                            .foregroundStyle(.secondary).offset(x: 200)
                    }
                }
                .frame(width: 720, height: 46)
                .offset(x: 240, y: 140 + CGFloat(i) * 56)
            }
            Text("Save changes").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                .frame(width: 130, height: 34)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.accentColor))
                .offset(x: 240, y: 382)
            Text("Cancel").font(.system(size: 13, weight: .medium))
                .frame(width: 90, height: 34)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color(white: 0.92)))
                .offset(x: 382, y: 382)
            Text("Last saved 2 minutes ago").font(.system(size: 12)).foregroundStyle(.tertiary)
                .offset(x: 240, y: 440)
        }
        .frame(width: 1000, height: 628, alignment: .topLeading)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct DemoDesktop: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            Wallpaper()
            // Menu bar
            Rectangle().fill(Color.white.opacity(0.18)).frame(height: 26)
            HStack(spacing: 18) {
                Image(systemName: "apple.logo")
                Text("Settings").fontWeight(.semibold)
                Text("Edit"); Text("View"); Text("Window"); Text("Help")
                Spacer()
                Image(systemName: "camera.viewfinder")
                Image(systemName: "wifi")
                Text("Tue 9:41")
            }
            .font(.system(size: 13)).foregroundStyle(.white).padding(.horizontal, 16).frame(height: 26)
            DemoAppWindow().offset(x: 220, y: 100)
        }
        .frame(width: desktopSize.width, height: desktopSize.height, alignment: .topLeading)
        .environment(\.colorScheme, .light)
    }
}

/// A small dialog used for the OCR demo.
struct DemoDialog: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                                Text("Upload didn't finish").font(.system(size: 17, weight: .bold))
            }
            Text("The file \u{201C}Trip budget.pdf\u{201D} couldn't be uploaded\nbecause the server stopped responding.")
                .font(.system(size: 14))
            Text("Error code: NET-1001 (timed out after 30 s)")
                .font(.system(size: 13, design: .monospaced)).foregroundStyle(.secondary)
            HStack {
                Spacer()
                Text("Try Again").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor))
            }
        }
        .padding(22)
        .frame(width: 460)
        .background(Color.white)
        .environment(\.colorScheme, .light)
    }
}

/// A few extra made-up captures so the popover grid looks lived-in.
struct DemoTile: View {
    let kind: Int
    var body: some View {
        ZStack {
            switch kind {
            case 0:
                LinearGradient(colors: [.teal, .blue], startPoint: .top, endPoint: .bottom)
                VStack(spacing: 6) {
                    Image(systemName: "sun.max.fill").font(.system(size: 64)).foregroundStyle(.yellow)
                    Text("21°").font(.system(size: 60, weight: .thin)).foregroundStyle(.white)
                    Text("Partly sunny").font(.system(size: 18)).foregroundStyle(.white.opacity(0.85))
                }
            case 1:
                Color(red: 0.11, green: 0.12, blue: 0.15)
                VStack(alignment: .leading, spacing: 6) {
                    Text("$ swift build").foregroundStyle(.green)
                    Text("Compiling ScreenShot (8 sources)").foregroundStyle(.white.opacity(0.8))
                    Text("Linking ScreenShot").foregroundStyle(.white.opacity(0.8))
                    Text("Build complete!").foregroundStyle(.white)
                }
                .font(.system(size: 17, design: .monospaced)).padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            case 2:
                Color(red: 0.98, green: 0.96, blue: 0.90)
                VStack(alignment: .leading, spacing: 10) {
                    Text("Groceries").font(.system(size: 26, weight: .bold))
                    ForEach(["Oat milk", "Lemons", "Basil", "Sourdough"], id: \.self) { s in
                        HStack { Image(systemName: "circle"); Text(s) }.font(.system(size: 19))
                    }
                }
                .padding(28).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            default:
                LinearGradient(colors: [Color(red: 0.98, green: 0.6, blue: 0.3), Color(red: 0.9, green: 0.25, blue: 0.4)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: "mountain.2.fill").font(.system(size: 120)).foregroundStyle(.white.opacity(0.9))
            }
        }
        .frame(width: 420, height: 320)
        .environment(\.colorScheme, .light)
    }
}

// MARK: - Driving the real SelectionView

@MainActor
func mouse(_ type: NSEvent.EventType, _ topLeft: CGPoint, in window: NSWindow) -> NSEvent {
    let p = CGPoint(x: topLeft.x, y: desktopSize.height - topLeft.y)
    return NSEvent.mouseEvent(with: type, location: p, modifierFlags: [], timestamp: 0,
                              windowNumber: window.windowNumber, context: nil, eventNumber: 0,
                              clickCount: 1, pressure: 1)!
}

@MainActor
func key(_ ch: String, in window: NSWindow) -> NSEvent {
    NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
                     windowNumber: window.windowNumber, context: nil, characters: ch,
                     charactersIgnoringModifiers: ch, isARepeat: false, keyCode: 0)!
}

@MainActor
func drag(_ view: NSView, _ window: NSWindow, from a: CGPoint, to b: CGPoint) {
    view.mouseDown(with: mouse(.leftMouseDown, a, in: window))
    for t in stride(from: 0.25, through: 1.0, by: 0.25) {
        let p = CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
        view.mouseDragged(with: mouse(.leftMouseDragged, p, in: window))
    }
    view.mouseUp(with: mouse(.leftMouseUp, b, in: window))
}

/// Annotations for the overlay shots, as (tool key, from, to) in top-left desktop coords.
let demoAnnotations: [(String, CGPoint, CGPoint)] = [
    ("x", CGPoint(x: 654, y: 362), CGPoint(x: 834, y: 392)),   // censor the card number
    ("r", CGPoint(x: 1094, y: 414), CGPoint(x: 1162, y: 448)),   // box the toggle
    ("a", CGPoint(x: 700, y: 550), CGPoint(x: 578, y: 520)), // point at Save changes
]

@MainActor
final class OverlayRig {
    let window: NSWindow
    let view: SelectionView
    let controller = SelectionOverlayController()

    init(appearance: NSAppearance?) {
        window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: desktopSize.width, height: desktopSize.height),
                          styleMask: .borderless, backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        if let appearance { window.appearance = appearance }
        view = SelectionView(frame: NSRect(origin: .zero, size: desktopSize))
        view.controller = controller
        window.contentView = view
        spin(0.2)
    }

    func select(_ r: CGRect) {
        drag(view, window, from: CGPoint(x: r.minX, y: r.minY), to: CGPoint(x: r.maxX, y: r.maxY))
        spin(0.3)
    }

    func annotate(_ items: [(String, CGPoint, CGPoint)]) {
        for (k, a, b) in items {
            view.keyDown(with: key(k, in: window))
            drag(view, window, from: a, to: b)
        }
        spin(0.3)
    }

    func render() -> CGImage {
        view.needsDisplay = true
        view.subviews.forEach { $0.layoutSubtreeIfNeeded() }
        spin(0.3)
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil,
                                   pixelsWide: Int(desktopSize.width * renderScale),
                                   pixelsHigh: Int(desktopSize.height * renderScale),
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        rep.size = desktopSize
        view.cacheDisplay(in: view.bounds, to: rep)
        return rep.cgImage!
    }
}

// MARK: - Main

@main
struct RenderDocs {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let dark = NSAppearance(named: .darkAqua)
        let light = NSAppearance(named: .aqua)
        try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

        // 0. App icon
        if let icns = ProcessInfo.processInfo.environment["ICON_ICNS"], let icon = NSImage(contentsOfFile: icns) {
            var r = CGRect(x: 0, y: 0, width: 512, height: 512)
            if let cg = icon.cgImage(forProposedRect: &r, context: nil, hints: nil) {
                writePNG(cg, to: outDir.appendingPathComponent("icon.png"))
            }
        }

        // 1. Demo desktop
        let desktop = renderSwiftUI(DemoDesktop())

        // 2. Overlay, before a selection: the centred hint
        let hintRig = OverlayRig(appearance: dark)
        let hint = layered(desktop, hintRig.render())
        writePNG(hint, to: outDir.appendingPathComponent("overlay-hint.png"))

        // 3. Overlay with selection, annotations and the toolbar
        let rig = OverlayRig(appearance: dark)
        rig.select(selectionTop)
        rig.annotate(demoAnnotations)
        let overlay = layered(desktop, rig.render())
        writePNG(overlay, to: outDir.appendingPathComponent("overlay.png"))

        // 4. Timed capture countdown (cancelled before it fires; capture is stubbed anyway)
        let cdRig = OverlayRig(appearance: dark)
        cdRig.select(selectionTop)
        cdRig.annotate(demoAnnotations)
        cdRig.view.commitTimedCopy()
        spin(0.3)
        let countdown = layered(desktop, cdRig.render())
        cdRig.view.cancelCountdownIfNeeded()
        cdRig.controller.setCountdownActive(false)
        writePNG(countdown, to: outDir.appendingPathComponent("overlay-countdown.png"))

        // 5. Toolbar close-up (real AnnotationToolbar, arrow tool on)
        let state = ToolbarState()
        state.tool = .arrow
        let tb = NSHostingView(rootView: AnnotationToolbar(state: state, onUndo: {}, onCopy: {}, onTimedCopy: {}, onCopyText: {}))
        let tbSize = tb.fittingSize
        let tbPad: CGFloat = 16
        let tbBack = NSView(frame: NSRect(x: 0, y: 0, width: tbSize.width + tbPad * 2, height: tbSize.height + tbPad * 2))
        tbBack.wantsLayer = true
        tbBack.layer?.backgroundColor = NSColor(white: 0.16, alpha: 1).cgColor
        tb.frame = NSRect(x: tbPad, y: tbPad, width: tbSize.width, height: tbSize.height)
        tbBack.addSubview(tb)
        let toolbar = snapshot(tbBack, size: tbBack.frame.size, scale: 3, appearance: dark)
        writePNG(toolbar, to: outDir.appendingPathComponent("toolbar.png"))

        // 6. The four tools, each run through the real compositor
        let selPx = CGRect(x: selectionTop.minX * renderScale, y: selectionTop.minY * renderScale,
                           width: selectionTop.width * renderScale, height: selectionTop.height * renderScale)
        let crop = desktop.cropping(to: selPx)!
        func local(_ p: CGPoint) -> CGPoint {   // top-left desktop -> selection-local Y-up points
            CGPoint(x: p.x - selectionTop.minX, y: selectionTop.maxY - p.y)
        }
        func ann(_ kind: Annotation.Kind, _ a: CGPoint, _ b: CGPoint) -> Annotation {
            Annotation(kind: kind, start: local(a), end: local(b))
        }
        let c = SelectionOverlayController()
        let toolShots: [(String, [Annotation])] = [
            ("Arrow (A)", [ann(.arrow, demoAnnotations[2].1, demoAnnotations[2].2)]),
            ("Rectangle (R)", [ann(.rectangle, demoAnnotations[1].1, demoAnnotations[1].2)]),
            ("Focus dim (F)", [ann(.focusBlur, CGPoint(x: 452, y: 290), CGPoint(x: 1188, y: 348))]),
            ("Censor (X)", [ann(.censor, demoAnnotations[0].1, demoAnnotations[0].2)]),
        ]
        var toolImages: [(String, NSImage)] = []
        for (i, (label, anns)) in toolShots.enumerated() {
            let rep = c.composite(cgImage: crop, selectionSizePoints: selectionTop.size, annotations: anns)
            let img = rep.cgImage!
            if i == 2 || i == 3 {
                try! rep.representation(using: .png, properties: [:])!
                    .write(to: capturesDir.appendingPathComponent("Screenshot 2026-06-07 at 10.0\(i).00.png"))
            }
            toolImages.append((label, NSImage(cgImage: img, size: selectionTop.size)))
        }
        // The everything-at-once output, exactly what lands on the clipboard and in the folder.
        let all = demoAnnotations.map { item -> Annotation in
            let kind: Annotation.Kind = item.0 == "x" ? .censor : item.0 == "r" ? .rectangle : .arrow
            return ann(kind, item.1, item.2)
        }
        let outRep = c.composite(cgImage: crop, selectionSizePoints: selectionTop.size, annotations: all)
        writePNG(outRep.cgImage!, to: outDir.appendingPathComponent("output.png"))
        try! outRep.representation(using: .png, properties: [:])!
            .write(to: capturesDir.appendingPathComponent("Screenshot 2026-06-09 at 10.30.00.png"))

        let toolsGrid = renderSwiftUI(
            VStack(spacing: 18) {
                ForEach(0..<2, id: \.self) { row in
                    HStack(spacing: 18) {
                        ForEach(0..<2, id: \.self) { col in
                            let (label, img) = toolImages[row * 2 + col]
                            VStack(alignment: .leading, spacing: 8) {
                                Image(nsImage: img).resizable().frame(width: 380, height: 186)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.black.opacity(0.12)))
                                Text(label).font(.system(size: 15, weight: .semibold)).foregroundStyle(Color(white: 0.15))
                            }
                        }
                    }
                }
            }
            .padding(24)
            .background(Color(white: 0.965))
        )
        writePNG(toolsGrid, to: outDir.appendingPathComponent("tools.png"))

        // 7. OCR: run the real OCRService on a rendered dialog
        let dialog = renderSwiftUI(DemoDialog())
        let text = (try? OCRService.recognizeText(in: dialog)) ?? "(no text)"
        print("OCR result:\n\(text)")
        let ocr = renderSwiftUI(
            HStack(alignment: .center, spacing: 22) {
                Image(nsImage: NSImage(cgImage: dialog, size: NSSize(width: CGFloat(dialog.width) / renderScale,
                                                                     height: CGFloat(dialog.height) / renderScale)))
                    .overlay(Rectangle().strokeBorder(Color.white, lineWidth: 1.5))
                    .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
                Image(systemName: "arrow.right").font(.system(size: 26, weight: .bold)).foregroundStyle(.white.opacity(0.8))
                VStack(alignment: .leading, spacing: 8) {
                    Label("Clipboard (plain text)", systemImage: "text.viewfinder")
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.75))
                    Text(text).font(.system(size: 13, design: .monospaced)).foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(14)
                        .frame(width: 540, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.08)))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.white.opacity(0.15)))
                }
            }
            .padding(30)
            .background(Color(red: 0.13, green: 0.14, blue: 0.18))
        )
        writePNG(ocr, to: outDir.appendingPathComponent("ocr.png"))
        try! NSBitmapImageRep(cgImage: dialog).representation(using: .png, properties: [:])!
            .write(to: capturesDir.appendingPathComponent("Screenshot 2026-06-05 at 11.15.00.png"))

        // 8. Captures popover: empty first, then with demo captures
        func popoverShot() -> CGImage {
            let host = NSHostingView(rootView:
                CapturesPopoverView(onCapture: {}, onOpenFolder: {})
                    .background(Color(nsColor: .windowBackgroundColor)))
            return snapshot(host, size: NSSize(width: 360, height: 440), appearance: light, invisibleKey: true)
        }
        // Move demo files aside, render empty, bring them back.
        let fm = FileManager.default
        let stash = capturesDir.deletingLastPathComponent().appendingPathComponent("stash")
        try? fm.removeItem(at: stash)
        try! fm.moveItem(at: capturesDir, to: stash)
        try! fm.createDirectory(at: capturesDir, withIntermediateDirectories: true)
        CapturesStore.shared.refresh()
        let emptyPop = popoverShot()
        try! fm.removeItem(at: capturesDir)
        try! fm.moveItem(at: stash, to: capturesDir)
        for k in 0..<4 {
            let tile = renderSwiftUI(DemoTile(kind: k))
            try! NSBitmapImageRep(cgImage: tile).representation(using: .png, properties: [:])!
                .write(to: capturesDir.appendingPathComponent("Screenshot 2026-06-0\(k + 1) at 09.00.0\(k).png"))
        }
        // Stagger modification dates so the grid order is stable (newest first).
        let files = try! fm.contentsOfDirectory(atPath: capturesDir.path).sorted()
        for (i, f) in files.enumerated() {
            try? fm.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1_780_000_000 + Double(i * 60))],
                                  ofItemAtPath: capturesDir.appendingPathComponent(f).path)
        }
        // Make the annotated output the newest.
        try? fm.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1_790_000_000)],
                              ofItemAtPath: capturesDir.appendingPathComponent("Screenshot 2026-06-09 at 10.30.00.png").path)
        CapturesStore.shared.refresh()
        let fullPop = popoverShot()

        func framed(_ img: CGImage, title: String) -> some View {
            VStack(spacing: 10) {
                Image(nsImage: NSImage(cgImage: img, size: NSSize(width: 360, height: 440)))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.black.opacity(0.15)))
                    .shadow(color: .black.opacity(0.25), radius: 14, y: 6)
                Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(Color(white: 0.3))
            }
        }
        writePNG(renderSwiftUI(framed(fullPop, title: "Recent captures").padding(28).background(Color(white: 0.93))),
                 to: outDir.appendingPathComponent("popover.png"))
        writePNG(renderSwiftUI(framed(emptyPop, title: "Before your first capture").padding(28).background(Color(white: 0.93))),
                 to: outDir.appendingPathComponent("popover-empty.png"))

        // 9. Hero banner: the real overlay, framed, with the title
        let heroOverlay = NSImage(cgImage: overlay, size: desktopSize)
        let iconImg = NSImage(contentsOf: outDir.appendingPathComponent("icon.png"))
        let hero = renderSwiftUI(
            ZStack {
                LinearGradient(colors: [Color(red: 0.07, green: 0.08, blue: 0.12), Color(red: 0.16, green: 0.10, blue: 0.20)],
                               startPoint: .top, endPoint: .bottom)
                HStack(spacing: 48) {
                    VStack(alignment: .leading, spacing: 18) {
                        if let iconImg {
                            Image(nsImage: iconImg).resizable().frame(width: 96, height: 96)
                                .shadow(color: .black.opacity(0.4), radius: 12, y: 6)
                        }
                        Text("ScreenShot").font(.system(size: 56, weight: .bold)).foregroundStyle(.white)
                        Text("Press F4. Drag. Mark it up.\nEnter: it's on your clipboard\nand saved to disk.")
                            .font(.system(size: 22, weight: .medium)).foregroundStyle(.white.opacity(0.78))
                            .lineSpacing(4)
                        HStack(spacing: 10) {
                            ForEach(["macOS", "Windows", "On-device OCR"], id: \.self) { s in
                                Text(s).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                                    .padding(.horizontal, 12).padding(.vertical, 6)
                                    .background(Capsule().fill(Color.white.opacity(0.12)))
                            }
                        }
                    }
                    .frame(width: 380, alignment: .leading)
                    Image(nsImage: heroOverlay).resizable().frame(width: 864, height: 540)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.white.opacity(0.18)))
                        .shadow(color: .black.opacity(0.5), radius: 30, y: 14)
                }
            }
            .frame(width: 1440, height: 640)
        )
        writePNG(hero, to: outDir.appendingPathComponent("hero.png"))
        print("done")
    }
}
