// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import AppKit
import ServiceManagement

func check(_ ok: Bool, _ description: String) {
  if !ok { fatalError(description) }
}
func testLogic() {
  check(LoginControl.mode(.notRegistered, failed: false) == .toggle, "register available")
  check(LoginControl.mode(.enabled, failed: false) == .toggle, "unregister available")
  check(LoginControl.mode(.requiresApproval, failed: true) == .approve, "approval takes priority")
  check(LoginControl.mode(.notFound, failed: false) == .settings, "unavailable service")
  check(LoginControl.mode(.notRegistered, failed: true) == .settings, "failed registration")
  testRules()
  try! testTriggers()
  testKeyboards()
  try! testPresets()
  try! testLegacyPreset()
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
    let packet = try! JSONEncoder().encode(Button(key: k, down: down, trigger: k == 0 && down ? .rightAlt : nil))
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
    func labels(in view: NSView) -> [NSTextField] {
      if let field = view as? NSTextField { return [field] }
      return view.subviews.flatMap(labels)
    }
    let fields = labels(in: panel.contentView!)
    let expected = hints.enumerated().flatMap { ["F" + String($0.offset + 1), $0.element.1] }
    check(fields.map(\.stringValue).sorted() == expected.sorted(), "only F-keys and action labels")
    let textBounds = fields.reduce(NSRect.null) { $0.union($1.frame) }
    check(abs(textBounds.midY - bounds.midY) <= 1, "center the grid without a heading")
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
    testSwapPicker()
    testMenuIcon()
    MainActor.assumeIsolated { try! testPresetClipboard() }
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
      check(self.app.hud.title == PanelText.preferred(Locale.preferredLanguages).heading(.rightAlt), "live trigger")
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
    for key in Trigger.allCases {
      check(text.heading(key).contains(key.cap) && !text.heading(key).contains("%@"), "title \(code)")
    }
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
    ["--rule"] + swap + ["--swap", "42"],
    ["--rule"] + swap + ["--swap", "0", "42"],
  ] {
    check((try? Karabiner.export(invalid)) == nil, "invalid swap parameters")
  }
  print("PASS panel and standalone rules, external scope, actions, payloads and optional swaps")
}

func testKeyboards() {
  let data = Data("""
    [
      {"product":"Beta","transport":"USB","device_identifiers":{"is_keyboard":true,"vendor_id":123,"product_id":456}},
      {"product":"Beta","device_identifiers":{"is_keyboard":true,"vendor_id":123,"product_id":456}},
      {"product":"Alpha","device_identifiers":{"is_keyboard":true,"is_pointing_device":true,"vendor_id":12,"product_id":34}},
      {"is_built_in_keyboard":true,"device_identifiers":{"is_keyboard":true,"vendor_id":1,"product_id":1}},
      {"device_identifiers":{"is_virtual_device":true,"is_keyboard":true,"vendor_id":1,"product_id":2}},
      {"device_identifiers":{"is_pointing_device":true,"vendor_id":1,"product_id":3}},
      {"device_identifiers":{"is_keyboard":true,"vendor_id":1}},
      {"device_identifiers":{"is_keyboard":true,"vendor_id":0,"product_id":4}},
      {"device_identifiers":{"is_keyboard":true,"vendor_id":1,"product_id":65536}}
    ]
    """.utf8)
  let keyboards = try! Keyboard.parse(data)
  check(keyboards.map(\.name) == ["Alpha", "Beta"], "only unique external keyboard models")
  check(keyboards.last?.transport == "USB", "transport label")
  check((try? Keyboard.parse(Data("{}".utf8))) == nil, "unexpected device list")
  check((try? Karabiner.swapRule([])) == nil, "empty selection cannot create a swap")
  let devices = keyboards.map(\.device)
  let rule = try! Karabiner.swapRule(devices)
  typealias Object = Karabiner.Object
  let swap = try! JSONSerialization.jsonObject(with: rule) as! Object
  let mappings = swap["manipulators"] as! [Object]
  check(mappings.count == 4, "swap-only rule")
  for mapping in mappings {
    let conditions = mapping["conditions"] as! [Object]
    let ids = conditions.first?["identifiers"] as! NSArray
    let expected: [Object] = [
      ["vendor_id": 12, "product_id": 34, "is_keyboard": true, "is_built_in_keyboard": false],
      ["vendor_id": 123, "product_id": 456, "is_keyboard": true, "is_built_in_keyboard": false],
    ]
    check(conditions.count == 1 && conditions[0]["type"] as? String == "device_if"
      && ids.isEqual(to: expected), "all selected models share one condition")
    let from = mapping["from"] as! Object
    let left = (from["key_code"] as! String).hasPrefix("left_")
    check((from["modifiers"] != nil) == left, "preserve modifier matching")
  }
  for mode in [[], ["--standalone"]] {
    let args = ["--asset"] + mode + ["--swap", "12", "34", "--swap", "123", "456", "--swap", "12", "34"]
    let asset = try! JSONSerialization.jsonObject(with: Karabiner.export(args)) as! Object
    let combined = (asset["rules"] as! [Object])[0]["manipulators"] as! [Object]
    check(combined.count == (mode.isEmpty ? 17 : 16)
      && (mappings as NSArray).isEqual(to: Array(combined.suffix(4))), "repeatable --swap")
  }
  print("PASS keyboard discovery, deduplication and multi-model swap rules")
}

func testSwapPicker() {
  let picker = SwapPicker()
  let keyboards = (1...3).map {
    Keyboard(device: .init(vendor: 1, product: UInt16($0)), name: "Keyboard \($0)", transport: "USB")
  }
  func buttons(_ view: NSView) -> [NSButton] {
    if let button = view as? NSButton { return [button] }
    return view.subviews.flatMap(buttons)
  }
  for cancel in [true, false] {
    RunLoop.current.perform(inModes: [.modalPanel]) {
      let all = buttons(NSApp.modalWindow!.contentView!)
      let boxes = all.filter { $0.title.hasPrefix("Keyboard ") }.sorted { $0.title < $1.title }
      let copy = all.first { $0.title == (SwapPicker.chinese ? "复制互换规则" : "Copy Swap Rule") }!
      check(boxes.count == 3 && !copy.isEnabled, "no default selection")
      boxes[0].performClick(nil)
      boxes[2].performClick(nil)
      check(copy.isEnabled, "enable copy after selection")
      if cancel {
        NSApp.stopModal(withCode: .alertSecondButtonReturn)
      } else {
        copy.performClick(nil)
      }
    }
    let selection = picker.choose(keyboards)
    check(selection == (cancel ? nil : [keyboards[0].device, keyboards[2].device]), "picker selection")
  }
  print("PASS picker multi-selection and cancellation")
}

func testPresets() throws {
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  let file = directory.appendingPathComponent("assets/complex_modifications/FnHints.generated.json")
  defer { try? FileManager.default.removeItem(at: directory) }
  let devices = [Karabiner.Device(vendor: 12, product: 34), .init(vendor: 123, product: 456)]
  for standalone in [false, true] {
    for count in 0...2 {
      let preset = Preset(standalone: standalone, swaps: Array(devices.prefix(count)))
      try preset.save(to: file)
      try preset.save(to: file)
      let restored = try Preset.read(from: file)
      check(restored == preset, "preserve previous model selection")
      let data = try Data(contentsOf: file)
      let asset = try JSONSerialization.jsonObject(with: data) as! Karabiner.Object
      let rules = asset["rules"] as! [Karabiner.Object]
      let mappings = rules.first!["manipulators"] as! [Karabiner.Object]
      check(rules.count == 1 && mappings.count == (standalone ? 12 : 13) + (count > 0 ? 4 : 0),
        "exactly one combined rule")
      var args = standalone ? ["--asset", "--standalone"] : ["--asset"]
      if count > 0 { args += ["--swap", "12", "34"] }
      if count > 1 { args += ["--swap", "123", "456"] }
      check(data == (try Karabiner.export(args)), "preset matches CLI")
    }
  }
  let online = Keyboard(device: devices[1], name: "Keyboard", transport: "USB")
  let choices = Preset(swaps: devices).choices(connected: [online], offline: "Offline")
  check(choices.map(\.device) == devices.reversed(), "preserve offline selections without duplicates")
  let foreign = Data(#"{"title":"My custom rules","rules":[]}"#.utf8)
  try foreign.write(to: file)
  check((try? Preset().save(to: file)) == nil, "reject custom preset")
  check(try Data(contentsOf: file) == foreign, "custom file unchanged")
  print("PASS combined presets, both modes, reconnects, updates and file protection")
}

func testTriggers() throws {
  typealias Object = Karabiner.Object
  let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  defer { try? FileManager.default.removeItem(at: file) }
  let device = Karabiner.Device(vendor: 10, product: 20)
  for key in Trigger.allCases {
    for standalone in [false, true] {
      for swapped in [false, true] {
        let preset = Preset(standalone: standalone, trigger: key, swaps: swapped ? [device] : [])
        try preset.save(to: file)
        check(try Preset.read(from: file) == preset, "round-trip \(preset)")
        let args = ["--rule"] + (standalone ? ["--standalone"] : [])
          + ["--trigger", key.rawValue] + (swapped ? ["--swap", "10", "20"] : [])
        let data = try Karabiner.export(args)
        let rule = try JSONSerialization.jsonObject(with: data) as! Object
        let entries = rule["manipulators"] as! [Object]
        check(String(decoding: data, as: UTF8.self).contains("send_user_command") != standalone,
          "standalone must not contact HUD")
        func source(_ entry: Object) -> String { (entry["from"] as! Object)["key_code"] as! String }
        let triggers = entries.filter { source($0) == key.rawValue }
        let alternate = swapped ? key.swapped : nil
        let layer = key == .menu || alternate != nil
        check(triggers.count == (alternate != nil ? 2 : (layer || !standalone ? 1 : 0)),
          "one handler per physical key and layout")
        for (index, entry) in triggers.enumerated() {
          let conditions = entry["conditions"] as! [Object]
          let id = (conditions[0]["identifiers"] as! [Object])[0]
          let specific = alternate != nil && index == 0
          check((id["vendor_id"] != nil) == specific, "model override precedes fallback")
          let actions = entry["to"] as! [Object]
          if key == .menu {
            check((entry["to_if_alone"] as? [Object])?.first?["key_code"] as? String == "application",
              "preserve menu tap")
          } else {
            check(actions.last?["key_code"] as? String == (specific ? alternate : key)?.rawValue,
              "correct modifier output")
          }
          if layer {
            let flag = actions.compactMap { $0["set_variable"] as? Object }.first!
            check(flag["value"] as? Bool == true && flag["key_up_value"] as? Bool == false,
              "hold flag resets on release")
          }
          if !standalone {
            let command = actions[0]["send_user_command"] as! Object
            let packet = try JSONSerialization.data(withJSONObject: command["payload"]!)
            var state = HintState()
            state.preview(at: 0, trigger: .fn)
            state.receive(Button.parse(packet)!, at: 1)
            check(state.trigger == key, "actual trigger overrides preview")
          }
        }
        for i in 1...12 {
          let matches = entries.filter { source($0) == "f\(i)" }
          check(matches.count == (alternate == nil ? 1 : 2), "cover both layouts")
          for (index, entry) in matches.enumerated() {
            let from = entry["from"] as! Object
            let modifier = (from["modifiers"] as? [String: [String]])?["mandatory"]
            let expected = index == 0 ? key : alternate!
            check(modifier == (key == .menu ? nil : [expected.rawValue]), "F-key modifier")
            let conditions = entry["conditions"] as! [Object]
            let gate = conditions.first { $0["type"] as? String == "variable_if" }
            check((gate != nil) == layer, "physical key gate")
            if layer {
              let actions = triggers[0]["to"] as! [Object]
              let flag = actions.compactMap { $0["set_variable"] as? Object }.first!
              check(gate?["name"] as? String == flag["name"] as? String && gate?["value"] as? Bool == true,
                "F-key gated by selected cap")
            }
          }
        }
      }
    }
  }
  for args in [["--trigger"], ["--trigger", "left_shift"], ["--trigger", "fn", "--trigger", "application"]] {
    check((try? Karabiner.export(["--rule"] + args)) == nil, "invalid trigger")
  }
  check(Button.parse(Data(#"{"key":0,"down":true,"trigger":"unknown"}"#.utf8)) == nil, "unknown trigger")
  check(PanelText.preferred(["zh"]).heading(.rightAlt) == "右 Alt 快捷键", "physical label")
  print("PASS eight physical triggers × two layouts × two modes, preset and HUD labels")
}

func testLegacyPreset() throws {
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
  defer { try? FileManager.default.removeItem(at: directory) }
  let file = directory.appendingPathComponent("FnHints.generated.json")
  let old = directory.appendingPathComponent("RightCtrlHints.generated.json")
  let original = Preset(trigger: .rightAlt, swaps: [.init(vendor: 10, product: 20)])
  let data = try Karabiner.asset(standalone: false, swaps: original.swaps, trigger: .rightAlt)
  let legacy = Data(String(decoding: data, as: UTF8.self)
    .replacingOccurrences(of: "FnHints", with: "RightCtrlHints")
    .replacingOccurrences(of: "fnhints_", with: "rightctrlhints_").utf8)
  try legacy.write(to: old)
  check(try Preset.load(from: file) == original, "read old keyboard choices")
  try original.save(to: file)
  check(try Data(contentsOf: file) == data, "save new name even with identical choices")
  try Preset(standalone: true, trigger: .menu).save(to: file)
  check(try Preset.load(from: file)?.trigger == .menu, "prefer new preset")
  check(try Data(contentsOf: old) == legacy, "keep original preset unchanged")
  print("PASS RightCtrlHints upgrade, original preserved, FnHints takes priority")
}

func testMenuIcon() {
  let url = URL(fileURLWithPath: "Resources/MenuBarTemplate.svg")
  guard let image = Agent.menuIcon(at: url) else { fatalError("missing Fn mark") }
  check(image.isTemplate && image.size == NSSize(width: 20, height: 18), "menu bar template")
  guard let data = image.tiffRepresentation, let pixels = NSBitmapImageRep(data: data) else {
    fatalError("could not render menu icon")
  }
  func alpha(_ x: Int, _ y: Int) -> CGFloat {
    pixels.colorAt(x: x * pixels.pixelsWide / 20, y: y * pixels.pixelsHigh / 18)!.alphaComponent
  }
  check(alpha(2, 1) > 0.8 && alpha(10, 1) > 0.8 && alpha(17, 1) > 0.8, "three indicators")
  check(alpha(6, 1) < 0.2 && alpha(13, 1) < 0.2, "indicator gaps")
  check(alpha(2, 10) > 0.8 && alpha(4, 10) < 0.2 && alpha(15, 13) < 0.2, "Fn cutouts")
  print("PASS FnHints monochrome menu bar template and letter cutouts")
}

@MainActor
func testPresetClipboard() throws {
  let clipboard = NSPasteboard.withUniqueName()
  let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  let file = dir.appendingPathComponent("FnHints.generated.json")
  defer {
    clipboard.releaseGlobally()
    try? FileManager.default.removeItem(at: dir)
  }
  for standalone in [true, false] {
    for key in Trigger.allCases {
      for swaps in [[], [Karabiner.Device(vendor: 12, product: 34)]] {
        let preset = Preset(standalone: standalone, trigger: key, swaps: swaps)
        for _ in 0..<2 {
          clipboard.clearContents()
          check(clipboard.setString("old", forType: .string), "seed private clipboard")
          check(try preset.saveAndCopy(to: file, clipboard: clipboard), "copy on every click")
          let string = clipboard.string(forType: .string)!
          let copied = try JSONSerialization.jsonObject(with: Data(string.utf8)) as! NSDictionary
          let asset = try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as! Karabiner.Object
          let rules = asset["rules"] as! [Karabiner.Object]
          check(copied.isEqual(to: rules[0]) && copied["manipulators"] != nil && copied["rules"] == nil,
            "paste only one rule matching the saved preset")
        }
      }
    }
  }
  try Data("{}".utf8).write(to: file)
  let count = clipboard.changeCount
  check((try? Preset().saveAndCopy(to: file, clipboard: clipboard)) == nil, "save refused")
  check(clipboard.changeCount == count, "failed save leaves clipboard untouched")
  print("PASS private clipboard, all 32 combinations, repeated copy and failed save")
}
