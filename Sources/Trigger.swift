// SPDX-License-Identifier: LicenseRef-MITNC-1.0

// Names refer to the printed Windows keycap, before any device-specific swap.
enum Trigger: String, Codable, CaseIterable {
  case leftCtrl = "left_control"
  case leftWin = "left_command"
  case leftAlt = "left_option"
  case rightAlt = "right_option"
  case rightWin = "right_command"
  case rightCtrl = "right_control"
  case menu = "application"
  case fn

  var cap: String {
    switch self {
    case .leftCtrl, .rightCtrl: return "Ctrl"
    case .leftWin, .rightWin: return "Win"
    case .leftAlt, .rightAlt: return "Alt"
    case .menu: return "Menu"
    case .fn: return "Fn"
    }
  }

  var swapped: Trigger? {
    switch self {
    case .leftWin: return .leftAlt
    case .leftAlt: return .leftWin
    case .rightWin: return .rightAlt
    case .rightAlt: return .rightWin
    default: return nil
    }
  }

  var symbol: String {
    switch self {
    case .leftCtrl, .rightCtrl: return "⌃"
    case .leftWin, .rightWin: return "⌘"
    case .leftAlt, .rightAlt: return "⌥"
    case .menu: return "☰"
    case .fn: return "fn"
    }
  }

  func name(left: String, right: String) -> String {
    switch self {
    case .menu, .fn: return cap
    case .leftCtrl, .leftWin, .leftAlt: return left + " " + cap
    case .rightCtrl, .rightWin, .rightAlt: return right + " " + cap
    }
  }

  var english: String { name(left: "Left", right: "Right") }
}
