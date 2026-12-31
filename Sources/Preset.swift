// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import Foundation

// One predefined rule for this account. Only Karabiner edits the active profile.
struct Preset: Equatable {
  var standalone = false
  var trigger: Trigger = .rightCtrl
  var swaps: [Karabiner.Device] = []

  static let file = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent(
      ".config/karabiner/assets/complex_modifications/FnHints.generated.json")

  // Read a legacy preset only when there is no FnHints file. Save always
  // writes the new path and never edits the old file or the active profile.
  static func load(from url: URL) throws -> Preset? {
    if let current = try read(from: url) { return current }
    let legacy = url.deletingLastPathComponent().appendingPathComponent("RightCtrlHints.generated.json")
    return try read(from: legacy, legacy: true)
  }

  static func read(from url: URL, legacy: Bool = false) throws -> Preset? {
    guard FileManager.default.fileExists(atPath: url.path) else { return nil }
    let data = try Data(contentsOf: url)
    typealias Object = Karabiner.Object
    guard let asset = try JSONSerialization.jsonObject(with: data) as? Object,
      let rules = asset["rules"] as? [Object], let rule = rules.first,
      let mappings = rule["manipulators"] as? [Object]
    else { throw CocoaError(.fileReadCorruptFile) }

    let conditions = mappings.last?["conditions"] as? [Object]
    let identifiers = conditions?.first?["identifiers"] as? [Object] ?? []
    let swaps = identifiers.compactMap { id -> Karabiner.Device? in
      guard let v = id["vendor_id"] as? UInt16, v > 0,
        let p = id["product_id"] as? UInt16, p > 0
      else { return nil }
      return .init(vendor: v, product: p)
    }
    let standalone = mappings.first?["to_after_key_up"] == nil
    // Shortcuts-only presets can begin directly with F1.
    guard let from = mappings.first?["from"] as? Object,
      let code = from["key_code"] as? String
    else { throw CocoaError(.fileReadCorruptFile) }
    let modifiers = from["modifiers"] as? [String: [String]]
    let key = code == "f1" ? modifiers?["mandatory"]?.first : code
    guard let key, let trigger = Trigger(rawValue: key) else {
      throw CocoaError(.fileReadCorruptFile)
    }
    // Refuse to overwrite a foreign or hand-edited rule pack.
    var expected = try Karabiner.asset(standalone: standalone, swaps: swaps, trigger: trigger)
    if legacy {
      // Compare the full generated structure, including the old variable names.
      let original = String(decoding: expected, as: UTF8.self)
        .replacingOccurrences(of: "FnHints", with: "RightCtrlHints")
        .replacingOccurrences(of: "fnhints_", with: "rightctrlhints_")
      expected = Data(original.utf8)
    }
    guard (asset as NSDictionary).isEqual(try JSONSerialization.jsonObject(with: expected))
    else { throw CocoaError(.fileWriteFileExists) }
    return Preset(standalone: standalone, trigger: trigger, swaps: swaps)
  }

  func save(to url: URL) throws {
    if try Self.read(from: url) == self { return }
    let data = try Karabiner.asset(standalone: standalone, swaps: swaps, trigger: trigger)
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try data.write(to: url, options: .atomic)
  }

  // Preserve previous choices when a keyboard is not connected today.
  func choices(connected: [Keyboard], offline: String) -> [Keyboard] {
    let online = Set(connected.map(\.device))
    return connected
      + swaps.filter { !online.contains($0) }.map {
        Keyboard(device: $0, name: offline, transport: "")
      }
  }
}
