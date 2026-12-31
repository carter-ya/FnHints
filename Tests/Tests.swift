// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import AppKit

func check(_ ok: Bool, _ description: String) {
  if !ok { fatalError(description) }
}
func testLogic() {
  testRules()
  testPanelText()
  let keyboard: [String: Any] = ["PrimaryUsagePage": 1, "PrimaryUsage": 6]
  let matches = DisconnectWatch.isExternalKeyboard
  check(matches(keyboard), "keyboard without vendor ID")
  check(
    matches(["PrimaryUsagePage": 1, "PrimaryUsage": 6, "Built-In": false, "Transport": "USB"]),
    "USB keyboard")
  check(
    matches([
      "PrimaryUsagePage": 1, "PrimaryUsage": 2,
      "DeviceUsagePairs": [["DeviceUsagePage": 1, "DeviceUsage": 6]],
    ]), "composite receiver")
  check(
    !matches(["PrimaryUsagePage": 1, "PrimaryUsage": 6, "Built-In": true]), "built-in keyboard")
  check(!matches(["PrimaryUsagePage": 1, "PrimaryUsage": 2]), "mouse")
  check(
    !matches([
      "PrimaryUsagePage": 1, "PrimaryUsage": 6,
      "Product": "Karabiner DriverKit VirtualHIDKeyboard 1.8.0",
    ]), "virtual HID")
  print("PASS external keyboard/USB/composite removal and built-in/mouse/virtual exclusions")
  var s = HintState()
  func send(_ k: Int, _ down: Bool, _ t: Double) {
    s.receive(Button(key: k, down: down), at: t)
  }
  func idle(_ t: Double) {
    let f = s.frame(at: t)
    check(!f.visible && f.lit.isEmpty && f.next == nil, "idle must have no deadline")
  }
  idle(0)
  send(1, true, 0.2)
  idle(0.3)
  send(0, true, 1)
  check(s.frame(at: 1.499).next == 1.5, "short hold")
  send(0, false, 1.499)
  idle(1.5)
  send(0, true, 2)
  send(0, true, 2.2)
  check(!s.frame(at: 2.49).visible && s.frame(at: 2.5).visible, "500 ms")
  for k in 1...12 {
    let t = Double(k + 3)
    send(k, true, t)
    let h = s.frame(at: t)
    check(h.lit == [k] && h.next == nil, "held key needs no polling")
    send(k, false, t + 0.03)
    let tap = s.frame(at: t + 0.04)
    check(tap.lit == [k] && tap.next == t + 0.11, "tap expiry")
    check(s.frame(at: t + 0.12).lit.isEmpty, "tap clears")
  }
  send(11, true, 17)
  send(12, true, 17.1)
  check(s.frame(at: 120).lit == [11, 12], "overlap and long hold")
  send(11, false, 120.1)
  check(s.frame(at: 120.2).lit == [12], "partial release")
  send(0, false, 120.3)
  send(12, false, 120.4)
  idle(120.4)
  s.preview(at: 121)
  check(s.frame(at: 122).next == 124, "preview")
  idle(124)
  check(Button.parse(Data("{}".utf8)) == nil && hints.count == 12, "validation")
  print("PASS no idle timer, 499/500ms, F1–F12, tap, held/overlap, release, preview")
}

// Standalone test bundle, isolated from the real Karabiner endpoint.
final class DesktopTests {
  unowned let app: Agent
  var dir: String { (app.endpoint.path as NSString).deletingLastPathComponent }
  var started: Double?
  var latency: Double?
  var seen = Set<Int>()
  var cleared = Set<Int>()
  var early = true
  var recovered = false
  init(_ app: Agent) { self.app = app }
  func send(_ k: Int, _ down: Bool) {
    let packet = try! JSONEncoder().encode(Button(key: k, down: down))
    check(Bridge.send(packet, to: app.endpoint.path), "test socket")
  }
  func after(_ delay: Double, _ fn: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: fn)
  }
  func observe() {
    let h = app.hud
    if !h.isVisible { return }
    check(!early && !h.isKeyWindow && h.ignoresMouseEvents, "visible too early or stole focus")
    if latency == nil, let started { latency = app.now - started }
    for i in 1...12 {
      check(h.marked(i) == h.lit.contains(i), "wrong tile")
      if h.marked(i) { seen.insert(i) } else if seen.contains(i) { cleared.insert(i) }
    }
  }
  func checkBackground() {
    let panel = app.hud
    check(!panel.isOpaque && panel.backgroundColor.alphaComponent == 0, "clear panel backing")
    let bounds = NSRect(origin: .zero, size: panel.frame.size)
    let fallback: NSVisualEffectView
    #if compiler(>=6.2)
      if #available(macOS 26.0, *) {
        guard let glass = panel.contentView as? NSGlassEffectView else {
          fatalError("missing native glass")
        }
        check(glass.cornerRadius == HUD.cornerRadius && glass.contentView?.frame.size == bounds.size,
          "glass shape and content size")
        fallback = HUD.legacyBackground(frame: bounds)
      } else {
        fallback = panel.contentView as! NSVisualEffectView
      }
    #else
      fallback = panel.contentView as! NSVisualEffectView
    #endif
    guard let mask = fallback.maskImage, let data = mask.tiffRepresentation,
      let bitmap = NSBitmapImageRep(data: data)
    else { fatalError("missing material mask") }
    let w = bitmap.pixelsWide
    let h = bitmap.pixelsHigh
    for x in [0, w - 1] {
      for y in [0, h - 1] {
        check(bitmap.colorAt(x: x, y: y)?.alphaComponent == 0, "opaque material corner")
      }
    }
    check(bitmap.colorAt(x: w / 2, y: h / 2)?.alphaComponent == 1, "missing material center")
    print("PASS transparent panel, rounded background and material mask")
  }
  func start() {
    testLogic()
    for (symbol, _) in hints {
      check(NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil, symbol)
    }
    check(mkdir(dir, 0o700) == 0, "make test dir")
    app.reconnect()
    check(app.endpoint.bridge.alive(), "bind")
    send(0, true)
    after(0.15) { self.send(0, false) }
    after(0.65) {
      check(self.app.deadline == nil && !self.app.hud.isVisible, "tap left timer")
      self.early = false
      self.started = self.app.now
      self.send(0, true)
    }
    after(1.45) {
      check(self.app.hud.isVisible && self.app.deadline == nil, "hold must be steady")
      self.checkBackground()
      self.testKey(1)
    }
  }
  func testKey(_ i: Int) {
    if i > 12 {
      send(0, false)
      after(0.10) { self.rebind() }
      return
    }
    send(i, true)
    after(0.04) {
      check(self.app.hud.marked(i), "not lit")
      self.send(i, false)
      self.after(0.13) {
        check(
          self.app.hud.isVisible && self.app.hud.lit.isEmpty && self.app.deadline == nil,
          "tap did not clear")
        self.testKey(i + 1)
      }
    }
  }
  func rebind() {
    check(
      !app.hud.isVisible && app.deadline == nil && seen.count == 12 && cleared.count == 12,
      "release")
    check(unlink(app.endpoint.path) == 0, "simulate socket removal")
    after(0.35) {
      check(self.app.endpoint.bridge.alive(), "socket not restored")
      self.send(0, true)
      self.after(0.65) {
        check(self.app.hud.isVisible, "rebind did not receive")
        self.app.reset()
        check(!self.app.hud.isVisible && self.app.deadline == nil, "sleep reset")
        let ms = (self.latency ?? 0) * 1000
        check(ms >= 499 && ms < 800, "long press latency")
        let out =
          "PASS: 12 down/up pairs, fast tap suppressed, hold \(ms) ms, no pending idle timer, socket recovery, sleep reset, nonactivating window.\n"
        print(out, terminator: "")
        NSApp.terminate(nil)
      }
    }
  }
  func cleanup() { _ = rmdir(dir) }
}

func testPanelText() {
  let languages = [
    "en-US": "en", "zh": "zh-Hans", "zh-CN": "zh-Hans", "zh-SG": "zh-Hans",
    "zh-TW": "zh-Hant", "zh_HK": "zh-Hant", "zh-MO": "zh-Hant",
    "zh-Hans-TW": "zh-Hans", "zh-Hant-CN": "zh-Hant", "ja-JP": "ja", "ko-KR": "ko",
    "es-MX": "es", "de-DE": "de", "fr-CA": "fr", "it-IT": "it", "pt-BR": "pt",
    "pt-PT": "pt", "ru-RU": "ru", "ar-EG": "ar", "hi-IN": "hi", "id-ID": "id",
    "tr-TR": "tr", "vi-VN": "vi",
  ]
  let texts = PanelText.translations
  check(Set(languages.values) == Set(texts.keys), "language coverage")
  for (locale, code) in languages {
    check(PanelText.preferred([locale]) == texts[code], "locale \(locale)")
  }
  check(PanelText.preferred(["zz", "ko", "en"]) == texts["ko"], "preference order")
  check(PanelText.preferred(["zz"]) == texts["en"] && PanelText.preferred([]) == texts["en"],
    "English fallback")
  for (code, text) in texts {
    check(!text.title.isEmpty && text.labels.count == Shortcut.all.count, "panel text \(code)")
    check(text.labels.allSatisfy { !$0.isEmpty }, "empty label \(code)")
    for width: CGFloat in [375, 500, 930, 1280, 1920] {
      let layout = PanelLayout(labels: text.labels, screenWidth: width)
      check(12 % layout.columns == 0 && CGFloat(layout.columns) * layout.tileWidth + 50 <= width,
        "panel width \(code)")
      for label in text.labels {
        let size = (label as NSString).size(withAttributes: [.font: layout.font])
        check(size.width + 10 <= layout.tileWidth, "clipped label \(code) \(label)")
      }
    }
  }
  print("PASS \(texts.count) localizations, regional variants, fallback and label widths")
}

func testRules() {
  typealias Object = Karabiner.Object
  func decode(_ args: [String]) -> Object {
    let data = try! Karabiner.export(args)
    return try! JSONSerialization.jsonObject(with: data) as! Object
  }
  func targets(_ mapping: Object) -> [Object] {
    let conditions = mapping["conditions"] as! [Object]
    check(
      conditions.count == 1 && conditions[0]["type"] as? String == "device_if", "device filtering")
    return conditions[0]["identifiers"] as! [Object]
  }
  let base = decode(["--rule"])
  let asset = decode(["--asset"])
  check((asset["rules"] as! NSArray).isEqual(to: [base]), "asset must wrap the same rule")
  let mappings = base["manipulators"] as! [Object]
  check(mappings.count == 13, "default mapping count")
  let controls = [
    "right_control", "display_brightness_decrement", "display_brightness_increment",
    "mission_control", "launchpad", "dictation", "do_not_disturb", "scan_previous_track",
    "play_or_pause", "scan_next_track", "mute", "volume_decrement", "volume_increment",
  ]
  for (key, mapping) in mappings.enumerated() {
    let device = targets(mapping)
    check(
      (device as NSArray).isEqual(to: [["is_keyboard": true, "is_built_in_keyboard": false]]),
      "external keyboards only")
    let from = mapping["from"] as! Object
    check(from["key_code"] as? String == (key == 0 ? "right_control" : "f\(key)"), "key order")
    let modifiers = from["modifiers"] as! [String: [String]]
    check(
      modifiers == (key == 0 ? ["optional": ["any"]] : ["mandatory": ["right_control"]]),
      "right control modifier")
    let down = mapping["to"] as! [Object]
    let up = mapping["to_after_key_up"] as! [Object]
    check(down.count == 2 && up.count == 1, "output count")
    check(down[1].values.contains { $0 as? String == controls[key] }, "unexpected action")
    for (output, pressed) in [(down[0], true), (up[0], false)] {
      let command = output["send_user_command"] as! Object
      check(command["endpoint"] as? String == Bridge.path, "current user endpoint")
      let payload = try! JSONSerialization.data(withJSONObject: command["payload"]!)
      check(Button.parse(payload) == Button(key: key, down: pressed), "wire protocol")
    }
  }
  let standalone = decode(["--rule", "--standalone"])
  let plainAsset = decode(["--asset", "--standalone"])
  check((plainAsset["rules"] as! NSArray).isEqual(to: [standalone]), "standalone asset")
  let plain = standalone["manipulators"] as! [Object]
  check(plain.count == 12, "standalone must leave Right Control alone")
  for (index, mapping) in plain.enumerated() {
    var expected = mappings[index + 1]
    expected["to"] = [(expected["to"] as! [Object])[1]]
    expected.removeValue(forKey: "to_after_key_up")
    check((mapping as NSDictionary).isEqual(to: expected), "standalone F\(index + 1)")
  }
  let swap = ["--swap", "1234", "5678"]
  let custom = decode(["--rule"] + swap)["manipulators"] as! [Object]
  let plainCustom = decode(["--rule", "--standalone"] + swap)["manipulators"] as! [Object]
  check((plainCustom as NSArray).isEqual(to: plain + custom.suffix(4)), "standalone swaps")
  check(
    custom.count == 17 && (mappings as NSArray).isEqual(to: Array(custom.prefix(13))),
    "optional additions")
  let pairs = [
    "left_command": "left_option", "left_option": "left_command",
    "right_command": "right_option", "right_option": "right_command",
  ]
  var seen = Set<String>()
  for m in custom.dropFirst(13) {
    let ids = targets(m)
    check(
      ids.count == 1 && ids[0]["vendor_id"] as? Int == 1234 && ids[0]["product_id"] as? Int == 5678
        && ids[0]["is_built_in_keyboard"] as? Bool == false
        && ids[0]["is_keyboard"] as? Bool == true, "target model")
    let from = (m["from"] as! Object)["key_code"] as! String
    let to = (m["to"] as! [Object])[0]["key_code"] as! String
    check(seen.insert(from).inserted && pairs[from] == to, "modifier pairing")
  }
  for invalid in [
    ["--standalone"], ["--rule", "--standalone", "--standalone"],
    ["--asset", "--standalone", "--swap", "1234"], ["--rule", "--unknown"],
    ["--asset", "--swap"], ["--rule", "--swap", "0", "1"], ["--rule", "--swap", "2", "65536"],
    ["--rule", "--swap", "-1", "abc"],
  ] {
    check((try? Karabiner.export(invalid)) == nil, "invalid swap parameters")
  }
  print("PASS panel and standalone rules, external scope, actions, payloads and optional swaps")
}
