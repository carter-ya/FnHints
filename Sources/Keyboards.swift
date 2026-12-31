// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import Foundation

struct Keyboard {
  let device: Karabiner.Device
  let name: String
  let transport: String

  var displayName: String {
    [name, transport].filter { !$0.isEmpty }.joined(separator: "  ·  ")
  }

  var label: String {
    let ids = "\(device.vendor) / \(device.product)"
    return name.isEmpty ? ids : "\(displayName)  ·  \(ids)"
  }

  // Use the identifiers Karabiner matches, not transient HID or connection IDs.
  static func parse(_ data: Data) throws -> [Keyboard] {
    guard let entries = try JSONSerialization.jsonObject(with: data) as? [Karabiner.Object] else {
      throw CocoaError(.propertyListReadCorrupt)
    }
    var seen = Set<Karabiner.Device>()
    return entries.compactMap { entry -> Keyboard? in
      guard let ids = entry["device_identifiers"] as? Karabiner.Object,
        ids["is_keyboard"] as? Bool == true,
        entry["is_built_in_keyboard"] as? Bool != true,
        ids["is_built_in_keyboard"] as? Bool != true,
        entry["is_virtual_device"] as? Bool != true,
        ids["is_virtual_device"] as? Bool != true,
        let vendor = ids["vendor_id"] as? UInt16, vendor > 0,
        let product = ids["product_id"] as? UInt16, product > 0
      else { return nil }
      let device = Karabiner.Device(vendor: vendor, product: product)
      let name = entry["product"] as? String ?? entry["manufacturer"] as? String ?? ""
      guard !name.hasPrefix("Karabiner DriverKit VirtualHID"), seen.insert(device).inserted
      else { return nil }
      return Keyboard(device: device, name: name, transport: entry["transport"] as? String ?? "")
    }.sorted { $0.label.localizedStandardCompare($1.label) == .orderedAscending }
  }

  static let karabinerApp = URL(fileURLWithPath: "/Applications/Karabiner-Elements.app")

  static func connected() throws -> [Keyboard] {
    let process = Process()
    process.executableURL = karabinerApp.appendingPathComponent("Contents/Helpers/karabiner_cli")
    process.arguments = ["--list-connected-devices"]
    let pipe = Pipe()
    process.standardOutput = pipe
    try process.run()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    guard process.terminationStatus == 0 else {
      throw NSError(domain: "karabiner_cli", code: Int(process.terminationStatus))
    }
    return try parse(data)
  }
}
