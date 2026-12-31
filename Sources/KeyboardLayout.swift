// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import SwiftUI

extension Trigger {
  var displayName: String { name(left: tr("左", "Left"), right: tr("右", "Right")) }

  var function: String {
    switch self {
    case .leftCtrl, .rightCtrl: return "Control"
    case .leftWin, .rightWin: return "Command"
    case .leftAlt, .rightAlt: return "Option"
    case .fn: return tr("需要键盘单独发送 Fn", "Requires a separate Fn event")
    case .menu: return tr("菜单键", "Menu key")
    }
  }

  var instruction: String {
    switch self {
    case .fn:
      return tr(
        "Fn 需要键盘单独上报。若 EventViewer 检测不到 Fn 或标准 F 键，请改选其他键。",
        "Fn requires separate Fn and F-key events. If EventViewer cannot see both, choose another key."
      )
    case .menu:
      return tr(
        "轻点 Menu 保留菜单键功能，按住可搭配 F1～F12。所有外接键盘共用触发键。",
        "Tap Menu for its normal action. Hold it with F1–F12 on any external keyboard.")
    default:
      return tr(
        "在任一外接键盘上按住\(displayName)，再按 F1～F12。",
        "Hold \(displayName) and press F1–F12 on any external keyboard."
      )
    }
  }
}

struct KeyboardLayout: View {
  @Binding var trigger: Trigger
  let macLayout: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    let keys = ["⌃ Ctrl", "⌥ Opt", "⌘ Cmd", tr("空格", "Space"), "⌘ Cmd", "⌥ Opt", "←", "↑ ↓", "→"]
    VStack(alignment: .leading, spacing: 10) {
      Text(tr("Mac 键盘参考", "Mac keyboard reference")).font(.subheadline).foregroundStyle(.secondary)
      HStack(spacing: 6) {
        ForEach(keys.indices, id: \.self) { index in
          Text(keys[index]).font(.callout).foregroundStyle(.secondary)
            .frame(width: index == 3 ? nil : 48, height: 32)
            .frame(maxWidth: index == 3 ? .infinity : nil)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 6))
        }
      }.accessibilityHidden(true)
      HStack {
        Text(tr("Windows 键盘", "Windows keyboard")).font(.headline)
        Spacer()
        Text(trigger.displayName + " + F1–F12").foregroundStyle(.secondary)
      }.padding(.top, 4)
      HStack(spacing: 6) {
        cap(.leftCtrl)
        cap(.leftWin)
        cap(.leftAlt)
        Text(tr("空格", "Space")).font(.callout).foregroundStyle(.secondary)
          .frame(maxWidth: .infinity).frame(height: 50)
          .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 7))
          .accessibilityHidden(true)
        cap(.rightAlt)
        cap(.rightWin)
        cap(.fn)
        cap(.menu)
        cap(.rightCtrl)
      }
      Text(
        tr(
          "点选键帽以更改触发键。下方符号表示对应的 Mac 功能。",
          "Click a key to set the trigger. Symbols show the mapped Mac functions.")
      ).font(.callout).foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .padding(.vertical, 4)
    .environment(\.layoutDirection, .leftToRight)
  }

  private func cap(_ key: Trigger) -> some View {
    let mapped = macLayout ? key.swapped ?? key : key
    let selected = key == trigger
    let help = key.displayName + "  →  " + mapped.function
    return SwiftUI.Button {
      trigger = key
    } label: {
      VStack(spacing: 3) {
        Text(key.cap).font(.system(size: 13, weight: .semibold))
        Text(mapped.symbol).font(.system(size: 13, weight: .medium))
          .opacity(selected ? 0.95 : 0.72)
          .contentTransition(.opacity)
          .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: mapped)
      }.frame(width: 48, height: 50)
    }
    .buttonStyle(KeycapStyle(selected: selected))
    .help(help).accessibilityLabel(help)
    .accessibilityAddTraits(selected ? .isSelected : [])
  }
}

private struct KeycapStyle: ButtonStyle {
  let selected: Bool
  @State private var hovered = false

  func makeBody(configuration: Configuration) -> some View {
    let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
    return configuration.label
      .foregroundStyle(selected ? Color.white : .primary)
      .background(
        selected ? Color.accentColor : Color(nsColor: .controlBackgroundColor), in: shape
      )
      .overlay(shape.stroke(hovered ? Color.accentColor : .primary.opacity(0.12), lineWidth: 1))
      .shadow(color: .black.opacity(0.12), radius: 1, y: 1)
      .contentShape(shape)
      .scaleEffect(configuration.isPressed ? 0.96 : 1)
      .onHover { hovered = $0 }
  }
}
