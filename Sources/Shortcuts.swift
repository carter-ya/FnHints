// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import Foundation

struct Shortcut {
  let symbol: String
  let english: String
  let chinese: String
  let action: [String: Any]

  init(_ symbol: String, _ english: String, _ chinese: String, _ action: [String: Any]) {
    self.symbol = symbol
    self.english = english
    self.chinese = chinese
    self.action = action
  }

  // The array index determines both the displayed tile and the Karabiner action.
  static let all = [
    Shortcut("sun.min", "Dimmer", "亮度减", ["consumer_key_code": "display_brightness_decrement"]),
    Shortcut("sun.max", "Brighter", "亮度加", ["consumer_key_code": "display_brightness_increment"]),
    Shortcut("rectangle.3.group", "Mission Ctrl", "调度中心", ["key_code": "mission_control"]),
    Shortcut("square.grid.3x3", "Apps", "应用", ["key_code": "launchpad"]),
    Shortcut("mic", "Dictation", "听写", ["consumer_key_code": "dictation", "repeat": false]),
    Shortcut("moon", "Focus", "勿扰模式", ["generic_desktop": "do_not_disturb", "repeat": false]),
    Shortcut("backward.end.fill", "Previous", "上一首", ["consumer_key_code": "scan_previous_track"]),
    Shortcut("playpause.fill", "Play/Pause", "播放 / 暂停", ["consumer_key_code": "play_or_pause"]),
    Shortcut("forward.end.fill", "Next", "下一首", ["consumer_key_code": "scan_next_track"]),
    Shortcut("speaker.slash.fill", "Mute", "静音", ["consumer_key_code": "mute"]),
    Shortcut("speaker.wave.1.fill", "Vol down", "音量减", ["consumer_key_code": "volume_decrement"]),
    Shortcut("speaker.wave.3.fill", "Vol up", "音量加", ["consumer_key_code": "volume_increment"]),
  ]
}

enum Karabiner {
  typealias Object = [String: Any]
  struct Device {
    let vendor: UInt16
    let product: UInt16
  }

  static func rule(swap: Device? = nil) -> Object {
    let external: Object = ["is_keyboard": true, "is_built_in_keyboard": false]
    func condition(_ device: Object) -> [Object] {
      [["type": "device_if", "identifiers": [device]]]
    }
    func notice(_ key: Int, _ down: Bool) -> Object {
      let payload: Object = ["key": key, "down": down]
      return ["send_user_command": ["endpoint": Bridge.path, "payload": payload] as Object]
    }
    var mappings: [Object] = (0...Shortcut.all.count).map { key in
      let name = key == 0 ? "right_control" : "f\(key)"
      let modifiers = key == 0 ? ["optional": ["any"]] : ["mandatory": ["right_control"]]
      let from: Object = ["key_code": name, "modifiers": modifiers]
      let action = key == 0 ? ["key_code": name] : Shortcut.all[key - 1].action
      // Karabiner repeats only the last output. Keep the real action last.
      return [
        "type": "basic", "conditions": condition(external), "from": from,
        "to": [notice(key, true), action], "to_after_key_up": [notice(key, false)],
      ]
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
    if swap != nil { description += " + device-specific Command/Option swap" }
    return ["description": description, "manipulators": mappings]
  }

  static func export(_ arguments: [String]) throws -> Data {
    let usage = "Usage: RightCtrlHints --rule|--asset [--swap VENDOR_ID PRODUCT_ID] (decimal IDs)"
    let invalid = NSError(
      domain: "RightCtrlHints", code: 64, userInfo: [NSLocalizedDescriptionKey: usage])
    guard let format = arguments.first, ["--rule", "--asset"].contains(format) else {
      throw invalid
    }
    var swap: Device?
    if arguments.count > 1 {
      guard arguments.count == 4, arguments[1] == "--swap",
        let vendor = UInt16(arguments[2]), let product = UInt16(arguments[3]),
        vendor > 0, product > 0
      else { throw invalid }
      swap = Device(vendor: vendor, product: product)
    }
    let mapping = rule(swap: swap)
    let asset: Object = ["title": "RightCtrlHints", "rules": [mapping]]
    return try JSONSerialization.data(
      withJSONObject: format == "--rule" ? mapping : asset,
      options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
  }
}
