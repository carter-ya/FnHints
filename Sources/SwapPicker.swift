// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import AppKit

final class SwapPicker: NSObject {
  static let chinese = Locale.preferredLanguages.first?.hasPrefix("zh") == true
  static let title = chinese ? "互换 Win 和 Alt 的功能" : "Swap Win and Alt"
  private var boxes: [NSButton] = []
  private var copyButton: NSButton?
  private var showing = false

  func show(completion: @escaping () -> Void = {}) {
    guard !showing else { return }
    showing = true
    DispatchQueue.global(qos: .userInitiated).async {
      let keyboards = try? Keyboard.connected()
      DispatchQueue.main.async {
        NSApp.activate()
        if let devices = self.choose(keyboards) {
          self.copyRule(devices)
        }
        self.showing = false
        completion()
      }
    }
  }

  func choose(_ keyboards: [Keyboard]?) -> [Karabiner.Device]? {
    let zh = Self.chinese
    let alert = NSAlert()
    alert.messageText = Self.title
    guard let keyboards, !keyboards.isEmpty else {
      if keyboards == nil {
        alert.informativeText =
          zh
          ? "无法读取设备。请确认 Karabiner-Elements 已安装在「应用程序」中并正在运行。"
          : "Could not read devices. Check that Karabiner-Elements is installed in Applications and running."
      } else {
        alert.informativeText =
          zh
          ? "未找到带厂商和产品编号的外接键盘。请连接键盘后再试。"
          : "No external keyboard with vendor and product IDs found. Connect one and try again."
      }
      alert.runModal()
      return nil
    }

    alert.informativeText =
      zh
      ? "勾选要互换的外接键盘，可多选。厂商和产品编号相同的键盘会一起生效。复制后需在 Karabiner 中粘贴并保存。"
      : "Select one or more external keyboards. Keyboards with the same IDs share a mapping. Paste and save the copied rule in Karabiner."
    copyButton = alert.addButton(withTitle: zh ? "复制互换规则" : "Copy Swap Rule")
    copyButton?.isEnabled = false
    alert.addButton(withTitle: zh ? "取消" : "Cancel").keyEquivalent = "\u{1b}"
    let height = CGFloat(keyboards.count) * 30
    let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 400, height: min(height, 240)))
    scroll.hasVerticalScroller = height > 240
    scroll.drawsBackground = false
    let list = NSView(frame: NSRect(x: 0, y: 0, width: scroll.contentSize.width, height: height))
    let byName = Dictionary(grouping: keyboards, by: \.displayName)
    boxes = keyboards.enumerated().map { index, keyboard in
      let showIDs = keyboard.name.isEmpty || byName[keyboard.displayName]?.count != 1
      let box = NSButton(
        checkboxWithTitle: showIDs ? keyboard.label : keyboard.displayName,
        target: self, action: #selector(changed))
      box.frame = NSRect(
        x: 2, y: height - CGFloat(index + 1) * 30, width: list.bounds.width - 8, height: 30)
      box.lineBreakMode = .byTruncatingMiddle
      box.toolTip = keyboard.label
      list.addSubview(box)
      return box
    }
    scroll.documentView = list
    list.scrollToVisible(boxes[0].frame)
    alert.accessoryView = scroll
    defer {
      boxes = []
      copyButton = nil
    }
    guard alert.runModal() == .alertFirstButtonReturn else { return nil }
    return zip(keyboards, boxes).compactMap { $1.state == .on ? $0.device : nil }
  }

  private func copyRule(_ devices: [Karabiner.Device]) {
    let zh = Self.chinese
    let result = NSAlert()
    guard let data = try? Karabiner.swapRule(devices),
      let json = String(data: data, encoding: .utf8)
    else {
      result.messageText = zh ? "无法生成互换规则" : "Could not create the swap rule"
      result.runModal()
      return
    }
    let clipboard = NSPasteboard.general
    clipboard.clearContents()
    guard clipboard.setString(json, forType: .string) else {
      result.messageText = zh ? "无法写入剪贴板" : "Could not write to the clipboard"
      result.runModal()
      return
    }

    result.messageText = zh ? "互换规则已复制" : "Swap rule copied"
    result.informativeText =
      zh
      ? "在「复杂修改 → 添加自定义规则」中全选示例，粘贴并保存。已有单独的互换规则时，请直接编辑它。若使用 Win 或 Alt 触发快捷键，请改用设置中的合并规则。"
      : "In Complex Modifications → Add your own rule, replace the sample, paste and save. If you already have a separate swap rule, edit it. For Win or Alt triggers, use the combined rule in Settings."
    result.addButton(withTitle: zh ? "打开 Karabiner-Elements" : "Open Karabiner-Elements")
    result.addButton(withTitle: zh ? "完成" : "Done")
    if result.runModal() == .alertFirstButtonReturn {
      NSWorkspace.shared.open(Keyboard.karabinerApp)
    }
  }

  @objc private func changed() {
    copyButton?.isEnabled = boxes.contains { $0.state == .on }
  }
}
