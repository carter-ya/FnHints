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
}

struct KeyboardLayout: View {
  @Binding var trigger: Trigger
  let macLayout: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(tr("Mac 键盘参考", "Mac reference")).font(.subheadline).foregroundStyle(.secondary)
      HStack(spacing: 6) {
        reference("⌃ Ctrl")
        reference("⌥ Opt")
        reference("⌘ Cmd")
        reference("Space", wide: true)
        reference("⌘ Cmd")
        reference("⌥ Opt")
        reference("←")
        reference("↑ ↓")
        reference("→")
      }.accessibilityHidden(true)
      HStack {
        Text(tr("Windows 键盘", "Windows keyboard")).font(.headline)
        Spacer()
        Text(tr("触发键  ·  ", "Trigger  ·  ") + trigger.displayName)
          .font(.headline).foregroundStyle(.blue)
      }.padding(.top, 4)
      HStack(spacing: 6) {
        cap(.leftCtrl)
        cap(.leftWin)
        cap(.leftAlt)
        Text("Space").foregroundStyle(.secondary)
          .frame(maxWidth: .infinity).frame(height: 54)
          .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
          .accessibilityHidden(true)
        cap(.rightAlt)
        cap(.rightWin)
        cap(.fn)
        cap(.menu)
        cap(.rightCtrl)
      }
      Text(instruction).font(.callout).foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .environment(\.layoutDirection, .leftToRight)
  }

  private var instruction: String {
    switch trigger {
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
        "点击上方键帽，为所有外接键盘选择触发键。键帽下方的符号表示对应的 Mac 功能。",
        "Click a key to set the trigger for all external keyboards. Symbols show the mapped Mac functions."
      )
    }
  }

  private func reference(_ label: String, wide: Bool = false) -> some View {
    Text(label).font(.system(size: 12, weight: .medium))
      .foregroundStyle(.secondary)
      .frame(width: wide ? nil : 54, height: 32)
      .frame(maxWidth: wide ? .infinity : nil)
      .background(.quaternary.opacity(0.7), in: RoundedRectangle(cornerRadius: 7))
  }

  private func cap(_ key: Trigger) -> some View {
    let mapped = macLayout ? key.swapped ?? key : key
    let selected = key == trigger
    let help = key.displayName + "  →  " + mapped.function
    return SwiftUI.Button {
      trigger = key
    } label: {
      VStack(spacing: 3) {
        Text(key.cap).font(.system(size: 14, weight: .semibold))
        Text(mapped.symbol).font(.system(size: 14, weight: .medium))
          .opacity(selected ? 0.95 : 0.72)
          .contentTransition(.opacity)
          .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: mapped)
      }.frame(width: 54, height: 54)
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
        selected ? Color(nsColor: .systemBlue) : Color(nsColor: .controlBackgroundColor), in: shape
      )
      .overlay(shape.stroke(hovered ? Color.blue : .primary.opacity(0.12), lineWidth: 1))
      .shadow(color: .black.opacity(0.12), radius: 1, y: 1)
      .contentShape(shape)
      .scaleEffect(configuration.isPressed ? 0.96 : 1)
      .onHover { hovered = $0 }
  }
}
