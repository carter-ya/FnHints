// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import AppKit

private let panelText = PanelText.preferred(Locale.preferredLanguages)
let hints = Array(zip(Shortcut.all.map(\.symbol), panelText.labels))

struct PanelLayout {
  let columns: Int
  let tileWidth: CGFloat
  let font: NSFont

  init(labels: [String], screenWidth: CGFloat) {
    // Keep each row aligned and leave space for the highlight around the longest label.
    let available = screenWidth - 50
    for count in [12, 6, 4, 3, 2, 1] {
      let limit = floor(available / CGFloat(count))
      guard limit >= 73 else { continue }
      for size: CGFloat in [12, 11, 10] {
        let candidate = NSFont.systemFont(ofSize: size, weight: .medium)
        let longest = labels.map { ($0 as NSString).size(withAttributes: [.font: candidate]).width }
          .max() ?? 0
        let required = ceil(longest) + 10
        if required <= limit {
          columns = count
          tileWidth = min(limit, max(83, required))
          font = candidate
          return
        }
      }
    }
    columns = 1
    tileWidth = max(1, available)
    font = .systemFont(ofSize: 10, weight: .medium)
  }
}

final class HUD: NSPanel {
  static let cornerRadius: CGFloat = 21
  private var tiles: [NSView] = []
  private(set) var lit = Set<Int>()
  func highlight(_ next: Set<Int>) {
    guard next != lit else { return }
    for (i, view) in tiles.enumerated() where next.contains(i + 1) != lit.contains(i + 1) {
      view.isHidden = !next.contains(i + 1)
    }
    lit = next
  }
  func marked(_ n: Int) -> Bool { tiles.indices.contains(n - 1) && !tiles[n - 1].isHidden }
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
  init() {
    super.init(
      contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    level = .popUpMenu
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]
    hidesOnDeactivate = false
    isReleasedWhenClosed = false
    isOpaque = false
    backgroundColor = .clear
    hasShadow = true
    ignoresMouseEvents = true
    animationBehavior = .none
    appearance = NSAppearance(named: .darkAqua)
    title = panelText.heading(.rightCtrl)
  }

  // The material and its window shadow need the same silhouette. A layer
  // corner radius alone does not mask behind-window blending.
  static func legacyBackground(frame: NSRect) -> NSVisualEffectView {
    let view = NSVisualEffectView(frame: frame)
    view.material = .hudWindow
    view.state = .active
    view.blendingMode = .behindWindow
    let r = cornerRadius
    let size = NSSize(width: 2 * r + 1, height: 2 * r + 1)
    let mask = NSImage(size: size, flipped: false) { rect in
      NSColor.black.setFill()
      NSBezierPath(roundedRect: rect, xRadius: r, yRadius: r).fill()
      return true
    }
    mask.capInsets = NSEdgeInsets(top: r, left: r, bottom: r, right: r)
    mask.resizingMode = .stretch
    view.maskImage = mask
    return view
  }

  private func installBackground(size: NSSize) -> NSView {
    let bounds = NSRect(origin: .zero, size: size)
    let content = NSView(frame: bounds)
    content.autoresizingMask = [.width, .height]
    #if compiler(>=6.2)
      if #available(macOS 26.0, *) {
        let glass = NSGlassEffectView(frame: bounds)
        glass.style = .regular
        glass.cornerRadius = Self.cornerRadius
        glass.contentView = content
        contentView = glass
        return content
      }
    #endif
    let background = Self.legacyBackground(frame: bounds)
    background.addSubview(content)
    contentView = background
    return content
  }

  private let heading = NSTextField(labelWithString: "")

  func present(trigger: Trigger) {
    title = panelText.heading(trigger)
    heading.stringValue = title
    let point = NSEvent.mouseLocation
    guard let screen = NSScreen.screens.first(where: { $0.frame.contains(point) }) ?? NSScreen.main
    else { return }
    let frame = screen.visibleFrame
    let layout = PanelLayout(labels: panelText.labels, screenWidth: frame.width)
    let cols = layout.columns
    let rows = 12 / cols
    let w = layout.tileWidth
    let width = w * CGFloat(cols) + 24
    let height = CGFloat(96 * rows + 40)
    let rect = NSRect(
      x: round(frame.midX - width / 2), y: frame.minY + 32, width: width, height: height)
    if self.frame.size != rect.size || contentView == nil {
      setFrame(rect, display: false)
      let content = installBackground(size: rect.size)
      heading.frame = NSRect(x: 12, y: height - 28, width: width - 24, height: 19)
      heading.alignment = .center
      heading.font = .systemFont(ofSize: 13, weight: .semibold)
      heading.textColor = .white
      content.addSubview(heading)
      tiles.removeAll()
      lit.removeAll()
      func label(_ s: String, _ x: CGFloat, _ y: CGFloat, _ font: NSFont, _ opacity: CGFloat) {
        let l = NSTextField(labelWithString: s)
        l.frame = NSRect(x: x, y: y, width: w, height: 19)
        l.font = font
        l.maximumNumberOfLines = 1
        l.lineBreakMode = .byTruncatingTail
        l.alignment = .center
        l.textColor = NSColor.white.withAlphaComponent(opacity)
        content.addSubview(l)
      }
      for (i, h) in hints.enumerated() {
        let x = 12 + w * CGFloat(i % cols)
        let y = height - 127 - CGFloat(96 * (i / cols))
        if i % cols != 0 && [2, 4, 6, 9].contains(i) {
          let line = NSView(frame: NSRect(x: x, y: y + 15, width: 1, height: 66))
          line.wantsLayer = true
          line.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.18).cgColor
          content.addSubview(line)
        }
        let tile = NSView(frame: NSRect(x: x + 3, y: y + 3, width: w - 6, height: 90))
        tile.wantsLayer = true
        tile.layer?.cornerRadius = 14
        tile.layer?.cornerCurve = .continuous
        tile.layer?.backgroundColor =
          NSColor(srgbRed: 0.02, green: 0.36, blue: 0.79, alpha: 0.96).cgColor
        tile.layer?.borderWidth = 1
        tile.layer?.borderColor = NSColor(srgbRed: 0.46, green: 0.82, blue: 1, alpha: 0.9).cgColor
        tile.isHidden = true
        tiles.append(tile)
        content.addSubview(tile)
        label(
          "F" + String(i + 1), x, y + 68, .monospacedDigitSystemFont(ofSize: 12, weight: .semibold),
          0.74)
        let icon = NSImageView(frame: NSRect(x: x + (w - 34) / 2, y: y + 34, width: 34, height: 32))
        icon.image = NSImage(systemSymbolName: h.0, accessibilityDescription: h.1)
        icon.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 20, weight: .medium)
        icon.contentTintColor = .white
        content.addSubview(icon)
        label(h.1, x, y + 9, layout.font, 0.95)
      }
      invalidateShadow()
    } else {
      setFrameOrigin(rect.origin)
    }
    orderFrontRegardless()
  }
}
