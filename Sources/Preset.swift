// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import Foundation

// One predefined rule for this account. Only Karabiner edits the active profile.
struct Preset: Equatable {
  var standalone = false
  var swaps: [Karabiner.Device] = []

  static let file = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent(
      ".config/karabiner/assets/complex_modifications/RightCtrlHints.generated.json")

  static func read(from url: URL) throws -> Preset? {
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
    // Refuse to overwrite a foreign or hand-edited rule pack.
    let expected = try Karabiner.asset(standalone: standalone, swaps: swaps)
    guard (asset as NSDictionary).isEqual(try JSONSerialization.jsonObject(with: expected))
    else { throw CocoaError(.fileWriteFileExists) }
    return Preset(standalone: standalone, swaps: swaps)
  }

  func save(to url: URL) throws {
    if try Self.read(from: url) == self { return }
    let data = try Karabiner.asset(standalone: standalone, swaps: swaps)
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
