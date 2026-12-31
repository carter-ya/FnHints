// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import Foundation

// Deadlines are absolute monotonic times. Idle and steady holds need no ticks.
struct HintState {
  static let delay = 0.5
  static let minimumFlash = 0.110

  private(set) var trigger = Trigger.rightCtrl
  private(set) var revealAt: Double?
  private var previewUntil: Double?
  private var pressed = Set<Int>()
  private var flashEnds = [Int: Double]()

  mutating func preview(at now: Double, trigger: Trigger = .rightCtrl) {
    guard revealAt == nil else { return }
    self.trigger = trigger
    previewUntil = now + 3
  }

  mutating func receive(_ event: Button, at now: Double) {
    if event.key == 0 {
      if !event.down {
        self = HintState()
      } else if revealAt == nil {
        trigger = event.trigger ?? .rightCtrl
        previewUntil = nil
        revealAt = now + Self.delay
      }
      return
    }
    guard revealAt != nil else { return }
    if event.down {
      if pressed.insert(event.key).inserted {
        // A new key replaces the tail of a previous tap, not a held key.
        flashEnds = flashEnds.filter { pressed.contains($0.key) }
        flashEnds[event.key] = now + Self.minimumFlash
      }
    } else {
      pressed.remove(event.key)
    }
  }

  struct Frame {
    let visible: Bool
    let lit: Set<Int>
    let next: Double?
  }

  mutating func frame(at now: Double) -> Frame {
    if let end = previewUntil {
      if now < end { return Frame(visible: true, lit: [], next: end) }
      previewUntil = nil
    }
    guard let reveal = revealAt else {
      return Frame(visible: false, lit: [], next: nil)
    }
    guard now >= reveal else {
      return Frame(visible: false, lit: [], next: reveal)
    }
    flashEnds = flashEnds.filter { $0.value > now }
    let expiry = flashEnds.compactMap { pressed.contains($0.key) ? nil : $0.value }.min()
    return Frame(visible: true, lit: pressed.union(flashEnds.keys), next: expiry)
  }
}
