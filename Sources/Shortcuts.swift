// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import Foundation

struct Shortcut {
  let symbol: String
  let action: [String: Any]

  init(_ symbol: String, _ action: [String: Any]) {
    self.symbol = symbol
    self.action = action
  }

  // The array index determines both the displayed tile and the Karabiner action.
  static let all = [
    Shortcut("sun.min", ["consumer_key_code": "display_brightness_decrement"]),
    Shortcut("sun.max", ["consumer_key_code": "display_brightness_increment"]),
    Shortcut("rectangle.3.group", ["key_code": "mission_control"]),
    Shortcut("square.grid.3x3", ["key_code": "launchpad"]),
    Shortcut("mic", ["consumer_key_code": "dictation", "repeat": false]),
    Shortcut("moon", ["generic_desktop": "do_not_disturb", "repeat": false]),
    Shortcut("backward.end.fill", ["consumer_key_code": "scan_previous_track"]),
    Shortcut("playpause.fill", ["consumer_key_code": "play_or_pause"]),
    Shortcut("forward.end.fill", ["consumer_key_code": "scan_next_track"]),
    Shortcut("speaker.slash.fill", ["consumer_key_code": "mute"]),
    Shortcut("speaker.wave.1.fill", ["consumer_key_code": "volume_decrement"]),
    Shortcut("speaker.wave.3.fill", ["consumer_key_code": "volume_increment"]),
  ]
}

enum Karabiner {
  typealias Object = [String: Any]
  struct Device: Hashable {
    let vendor: UInt16
    let product: UInt16
  }

  private static let external: Object = ["is_keyboard": true, "is_built_in_keyboard": false]

  private static func condition(_ devices: [Object]) -> [Object] {
    [["type": "device_if", "identifiers": devices]]
  }

  private static func rule(standalone: Bool, swaps: [Device]) -> Object {
    func notice(_ key: Int, _ down: Bool) -> Object {
      let payload: Object = ["key": key, "down": down]
      return ["send_user_command": ["endpoint": Bridge.path, "payload": payload] as Object]
    }
    // Only the panel needs a notification for Right Control itself.
    let first = standalone ? 1 : 0
    var mappings: [Object] = (first...Shortcut.all.count).map { key in
      let name = key == 0 ? "right_control" : "f\(key)"
      let modifiers = key == 0 ? ["optional": ["any"]] : ["mandatory": ["right_control"]]
      let from: Object = ["key_code": name, "modifiers": modifiers]
      let action = key == 0 ? ["key_code": name] : Shortcut.all[key - 1].action
      var mapping: Object = [
        "type": "basic", "conditions": condition([external]), "from": from, "to": [action],
      ]
      if !standalone {
        // Karabiner repeats only the last output. Keep the real action last.
        mapping["to"] = [notice(key, true), action]
        mapping["to_after_key_up"] = [notice(key, false)]
      }
      return mapping
    }
    var description = "RightCtrlHints · Right Control + F1–F12 on external keyboards"
    if standalone { description += " (no panel)" }
    if !swaps.isEmpty {
      description += " + device-specific Command/Option swap"
      mappings += swapMappings(swaps)
    }
    return ["description": description, "manipulators": mappings]
  }

  private static func swapMappings(_ swaps: [Device]) -> [Object] {
    // Karabiner matches any entry in a single device_if condition.
    var seen = Set<Device>()
    let devices = swaps.filter { seen.insert($0).inserted }.map { swap in
      var device = external
      device["vendor_id"] = Int(swap.vendor)
      device["product_id"] = Int(swap.product)
      return device
    }
    var mappings: [Object] = []
    for side in ["left", "right"] {
      for (source, target) in [("command", "option"), ("option", "command")] {
        var from: Object = ["key_code": "\(side)_\(source)"]
        if side == "left" { from["modifiers"] = ["optional": ["any"]] }
        mappings.append([
          "type": "basic", "conditions": condition(devices), "from": from,
          "to": [["key_code": "\(side)_\(target)"]],
        ])
      }
    }
    return mappings
  }

  static func swapRule(_ swaps: [Device]) throws -> Data {
    guard !swaps.isEmpty else { throw CocoaError(.validationMissingMandatoryProperty) }
    return try json([
      "description": "RightCtrlHints · Command ↔ Option",
      "manipulators": swapMappings(swaps),
    ])
  }

  private static func json(_ object: Object) throws -> Data {
    try JSONSerialization.data(
      withJSONObject: object, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
  }

  static func asset(standalone: Bool, swaps: [Device]) throws -> Data {
    try json(["title": "RightCtrlHints", "rules": [rule(standalone: standalone, swaps: swaps)]])
  }

  static func export(_ arguments: [String]) throws -> Data {
    let usage = "Usage: RightCtrlHints --rule|--asset [--standalone] [--swap VENDOR_ID PRODUCT_ID]... (decimal IDs)"
    let invalid = NSError(
      domain: "RightCtrlHints", code: 64, userInfo: [NSLocalizedDescriptionKey: usage])
    guard let format = arguments.first, ["--rule", "--asset"].contains(format) else {
      throw invalid
    }
    let standalone = arguments.dropFirst().first == "--standalone"
    var options = arguments.dropFirst(standalone ? 2 : 1)
    var swaps: [Device] = []
    while let option = options.popFirst() {
      guard option == "--swap", let v = options.popFirst(), let p = options.popFirst(),
        let vendor = UInt16(v), let product = UInt16(p),
        vendor > 0, product > 0
      else { throw invalid }
      swaps.append(Device(vendor: vendor, product: product))
    }
    if format == "--asset" { return try asset(standalone: standalone, swaps: swaps) }
    return try json(rule(standalone: standalone, swaps: swaps))
  }
}
