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

  private static func rule(standalone: Bool, swaps: [Device], trigger: Trigger) -> Object {
    func notice(_ key: Int, _ down: Bool) -> Object {
      var payload: Object = ["key": key, "down": down]
      // Identify the live rule even when the saved preset has since changed.
      if key == 0 && down && trigger != .rightCtrl { payload["trigger"] = trigger.rawValue }
      return ["send_user_command": ["endpoint": Bridge.path, "payload": payload] as Object]
    }

    let alternate = swaps.isEmpty ? nil : trigger.swapped
    let layer = "fnhints_" + trigger.rawValue
    let needsLayer = trigger == .menu || alternate != nil
    var mappings: [Object] = []
    let selectedDevices = swapConditions(swaps)
    if !standalone || needsLayer {
      let from: Object = ["key_code": trigger.rawValue, "modifiers": ["optional": ["any"]]]
      func addTrigger(_ output: Trigger, conditions: [Object]) {
        var actions: [Object] = standalone ? [] : [notice(0, true)]
        if needsLayer {
          actions.append([
            "set_variable": ["name": layer, "value": true, "key_up_value": false] as Object
          ])
        }
        var mapping: Object = ["type": "basic", "conditions": conditions, "from": from]
        if trigger == .menu {
          mapping["to_if_alone"] = [["key_code": trigger.rawValue]]
          mapping["parameters"] = [
            "basic.to_if_alone_timeout_milliseconds": Int(HintState.delay * 1000)
          ]
        } else {
          actions.append(["key_code": output.rawValue])
        }
        mapping["to"] = actions
        if !standalone { mapping["to_after_key_up"] = [notice(0, false)] }
        mappings.append(mapping)
      }
      // Karabiner uses the first matching manipulator. Combine the swap and
      // notification on this physical key before the external-keyboard fallback.
      if let alternate { addTrigger(alternate, conditions: selectedDevices) }
      addTrigger(trigger, conditions: condition([external]))
    }

    var conditions = condition([external])
    if needsLayer {
      conditions.append(["type": "variable_if", "name": layer, "value": true])
    }
    // Swapped and unswapped devices emit different modifiers. Only a press
    // of the chosen physical cap sets the variable, never its swap partner.
    for modifier in [trigger, alternate].compactMap({ $0 }) {
      for (i, shortcut) in Shortcut.all.enumerated() {
        let key = i + 1
        var from: Object = ["key_code": "f\(key)"]
        if modifier != .menu { from["modifiers"] = ["mandatory": [modifier.rawValue]] }
        var mapping: Object = [
          "type": "basic", "conditions": conditions, "from": from, "to": [shortcut.action],
        ]
        if !standalone {
          mapping["to"] = [notice(key, true), shortcut.action]
          mapping["to_after_key_up"] = [notice(key, false)]
        }
        mappings.append(mapping)
      }
    }
    let label = trigger == .rightCtrl ? "Right Control" : trigger.english
    var description = "FnHints · \(label) + F1–F12 on external keyboards"
    if standalone { description += " (no panel)" }
    if !swaps.isEmpty {
      description += " + device-specific Command/Option swap"
      mappings += swapMappings(selectedDevices, excluding: trigger)
    }
    return ["description": description, "manipulators": mappings]
  }

  private static func swapConditions(_ swaps: [Device]) -> [Object] {
    // Karabiner matches any entry in a single device_if condition.
    var seen = Set<Device>()
    let devices = swaps.filter { seen.insert($0).inserted }.map { swap in
      var device = external
      device["vendor_id"] = Int(swap.vendor)
      device["product_id"] = Int(swap.product)
      return device
    }
    return condition(devices)
  }

  private static func swapMappings(_ conditions: [Object], excluding trigger: Trigger? = nil)
    -> [Object]
  {
    var mappings: [Object] = []
    for key in [Trigger.leftWin, .leftAlt, .rightWin, .rightAlt] where key != trigger {
      guard let target = key.swapped else { continue }
      var from: Object = ["key_code": key.rawValue]
      if key == .leftWin || key == .leftAlt { from["modifiers"] = ["optional": ["any"]] }
      mappings.append([
        "type": "basic", "conditions": conditions, "from": from,
        "to": [["key_code": target.rawValue]],
      ])
    }
    return mappings
  }

  static func swapRule(_ swaps: [Device]) throws -> Data {
    guard !swaps.isEmpty else { throw CocoaError(.validationMissingMandatoryProperty) }
    return try json([
      "description": "FnHints · Command ↔ Option",
      "manipulators": swapMappings(swapConditions(swaps)),
    ])
  }

  private static func json(_ object: Object) throws -> Data {
    try JSONSerialization.data(
      withJSONObject: object, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
  }

  // Karabiner's custom rule editor accepts one rule, not an asset pack.
  static func singleRule(standalone: Bool, swaps: [Device], trigger: Trigger) throws -> Data {
    try json(rule(standalone: standalone, swaps: swaps, trigger: trigger))
  }

  static func asset(standalone: Bool, swaps: [Device], trigger: Trigger = .rightCtrl) throws -> Data
  {
    try json([
      "title": "FnHints",
      "rules": [rule(standalone: standalone, swaps: swaps, trigger: trigger)],
    ])
  }

  static func export(_ arguments: [String]) throws -> Data {
    let usage =
      "Usage: FnHints --rule|--asset [--standalone] [--trigger KEY_CODE] [--swap VENDOR_ID PRODUCT_ID]... (decimal IDs)"
    let invalid = NSError(
      domain: "FnHints", code: 64, userInfo: [NSLocalizedDescriptionKey: usage])
    guard let format = arguments.first, ["--rule", "--asset"].contains(format) else {
      throw invalid
    }
    let standalone = arguments.dropFirst().first == "--standalone"
    var options = arguments.dropFirst(standalone ? 2 : 1)
    var swaps: [Device] = []
    var selected: Trigger?
    while let option = options.popFirst() {
      if option == "--trigger" {
        guard selected == nil, let name = options.popFirst(), let key = Trigger(rawValue: name)
        else { throw invalid }
        selected = key
        continue
      }
      guard option == "--swap", let v = options.popFirst(), let p = options.popFirst(),
        let vendor = UInt16(v), let product = UInt16(p),
        vendor > 0, product > 0
      else { throw invalid }
      swaps.append(Device(vendor: vendor, product: product))
    }
    let trigger = selected ?? .rightCtrl
    if format == "--asset" {
      return try asset(standalone: standalone, swaps: swaps, trigger: trigger)
    }
    return try singleRule(standalone: standalone, swaps: swaps, trigger: trigger)
  }
}
