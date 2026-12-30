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
  struct Device {
    let vendor: UInt16
    let product: UInt16
  }

  static func rule(standalone: Bool = false, swap: Device? = nil) -> Object {
    let external: Object = ["is_keyboard": true, "is_built_in_keyboard": false]
    func condition(_ device: Object) -> [Object] {
      [["type": "device_if", "identifiers": [device]]]
    }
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
        "type": "basic", "conditions": condition(external), "from": from, "to": [action],
      ]
      if !standalone {
        // Karabiner repeats only the last output. Keep the real action last.
        mapping["to"] = [notice(key, true), action]
        mapping["to_after_key_up"] = [notice(key, false)]
      }
      return mapping
    }
    if let swap {
      var device = external
      device["vendor_id"] = Int(swap.vendor)
      device["product_id"] = Int(swap.product)
      for side in ["left", "right"] {
        for (source, target) in [("command", "option"), ("option", "command")] {
          var from: Object = ["key_code": "\(side)_\(source)"]
          if side == "left" { from["modifiers"] = ["optional": ["any"]] }
          mappings.append([
            "type": "basic", "conditions": condition(device), "from": from,
            "to": [["key_code": "\(side)_\(target)"]],
          ])
        }
      }
    }
    var description = "RightCtrlHints · Right Control + F1–F12 on external keyboards"
    if standalone { description += " (no panel)" }
    if swap != nil { description += " + device-specific Command/Option swap" }
    return ["description": description, "manipulators": mappings]
  }

  static func export(_ arguments: [String]) throws -> Data {
    let usage = "Usage: RightCtrlHints --rule|--asset [--standalone] [--swap VENDOR_ID PRODUCT_ID] (decimal IDs)"
    let invalid = NSError(
      domain: "RightCtrlHints", code: 64, userInfo: [NSLocalizedDescriptionKey: usage])
    guard let format = arguments.first, ["--rule", "--asset"].contains(format) else {
      throw invalid
    }
    let standalone = arguments.dropFirst().first == "--standalone"
    let options = Array(arguments.dropFirst(standalone ? 2 : 1))
    var swap: Device?
    if !options.isEmpty {
      guard options.count == 3, options[0] == "--swap",
        let vendor = UInt16(options[1]), let product = UInt16(options[2]),
        vendor > 0, product > 0
      else { throw invalid }
      swap = Device(vendor: vendor, product: product)
    }
    let mapping = rule(standalone: standalone, swap: swap)
    let asset: Object = ["title": "RightCtrlHints", "rules": [mapping]]
    return try JSONSerialization.data(
      withJSONObject: format == "--rule" ? mapping : asset,
      options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
  }
}
