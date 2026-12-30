// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import Foundation
import IOKit

// Subscribe to device removal only. Never open the HID device or listen to text.
final class DisconnectWatch {
  private var port: IONotificationPortRef?
  private var iterator: io_iterator_t = 0
  var removed: (() -> Void)?
  func start() {
    guard let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
    self.port = port
    IONotificationPortSetDispatchQueue(port, .main)
    // Some wireless receivers expose keyboard as a secondary HID collection.
    let matching = ["IOProviderClass": "IOHIDDevice"] as CFDictionary
    let result = IOServiceAddMatchingNotification(
      port, kIOTerminatedNotification, matching,
      { ctx, it in
        guard let ctx else { return }
        let owner = Unmanaged<DisconnectWatch>.fromOpaque(ctx).takeUnretainedValue()
        owner.drain(it, notify: true)
      }, Unmanaged.passUnretained(self).toOpaque(), &iterator)
    if result == KERN_SUCCESS { drain(iterator, notify: false) }
  }
  static func isExternalKeyboard(_ values: [String: Any]) -> Bool {
    if (values["Built-In"] as? NSNumber)?.boolValue == true { return false }
    if (values["Product"] as? String)?.hasPrefix("Karabiner DriverKit VirtualHID") == true {
      return false
    }
    if values["PrimaryUsagePage"] as? Int == 1, values["PrimaryUsage"] as? Int == 6 { return true }
    let pairs = values["DeviceUsagePairs"] as? [[String: Any]] ?? []
    return pairs.contains { $0["DeviceUsagePage"] as? Int == 1 && $0["DeviceUsage"] as? Int == 6 }
  }
  private func drain(_ it: io_iterator_t, notify: Bool) {
    while true {
      let entry = IOIteratorNext(it)
      if entry == 0 { break }
      defer { IOObjectRelease(entry) }
      guard notify else { continue }
      var meta: [String: Any] = [:]
      for key in ["Built-In", "Product", "PrimaryUsagePage", "PrimaryUsage", "DeviceUsagePairs"] {
        meta[key] = IORegistryEntryCreateCFProperty(entry, key as CFString, nil, 0)?
          .takeRetainedValue()
      }
      if Self.isExternalKeyboard(meta) { removed?() }
    }
  }
  deinit {
    if iterator != 0 { IOObjectRelease(iterator) }
    if let port { IONotificationPortDestroy(port) }
  }
}
