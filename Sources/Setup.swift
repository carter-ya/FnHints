// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import AppKit
import ServiceManagement
import SwiftUI

func tr(_ chinese: String, _ english: String) -> String {
  SwapPicker.chinese ? chinese : english
}

extension Preset {
  // Repeat the copy even if the same preset is already on disk.
  @MainActor func saveAndCopy(to url: URL, clipboard: NSPasteboard) throws -> Bool {
    let data = try Karabiner.singleRule(standalone: standalone, swaps: swaps, trigger: trigger)
    try save(to: url)
    clipboard.clearContents()
    return clipboard.setString(String(decoding: data, as: UTF8.self), forType: .string)
  }
}

enum LoginControl {
  case toggle, approve, settings

  static func mode(_ status: SMAppService.Status, failed: Bool) -> Self {
    if status == .requiresApproval { return .approve }
    if failed { return .settings }
    switch status {
    case .notRegistered, .enabled: return .toggle
    default: return .settings
    }
  }
}

enum Dependency: Equatable {
  case missing, outdated, ready

  static func check() -> Self {
    let info = Keyboard.karabinerApp.appendingPathComponent("Contents/Info.plist")
    guard let data = try? Data(contentsOf: info),
      let plist = try? PropertyListSerialization.propertyList(from: data, format: nil)
        as? [String: Any],
      let version = plist["CFBundleShortVersionString"] as? String
    else { return .missing }
    return version.compare("16.0", options: .numeric) == .orderedAscending ? .outdated : .ready
  }
}

@MainActor
final class SetupWindow: NSWindowController, NSWindowDelegate {
  static let title = tr("快捷键与键盘设置", "Shortcuts & Keyboards")
  static let shownKey = "hasShownSetup"

  init(preview: @escaping (Trigger) -> Void) {
    let window = NSWindow(
      contentRect: .zero, styleMask: [.titled, .closable],
      backing: .buffered, defer: false)
    let controller = NSHostingController(
      rootView: SetupView(preview: preview) { [weak window] in window?.close() })
    window.contentViewController = controller
    window.setContentSize(controller.view.fittingSize)
    window.title = tr("FnHints 设置", "FnHints Settings")
    window.isReleasedWhenClosed = false
    window.center()
    super.init(window: window)
    window.delegate = self
  }

  required init?(coder: NSCoder) { fatalError() }

  func windowWillClose(_ notification: Notification) {
    if CommandLine.arguments.dropFirst().first == "--setup" {
      DispatchQueue.main.async { NSApp.terminate(nil) }
    }
  }

  func present() {
    NSApp.activate()
    showWindow(nil)
    window?.makeKeyAndOrderFront(nil)
  }
}

private struct SetupView: View {
  let preview: (Trigger) -> Void
  let close: () -> Void
  @State private var showingKeyboard = false
  @State private var showingInstructions = false
  @State private var dependency = Dependency.check()
  @State private var preset = (try? Preset.load(from: Preset.file)) ?? Preset()
  @State private var selected: Karabiner.Device?
  @State private var previewMac = false
  @State private var connected: [Keyboard] = []
  @State private var loading = false
  @State private var failed = false
  @State private var prepared = false
  @State private var problem: String?
  @State private var login = SMAppService.mainApp.status
  @State private var loginFailure: String?

  private var keyboards: [Keyboard] {
    preset.choices(connected: connected, offline: tr("未连接", "Disconnected"))
  }

  private var device: Karabiner.Device? {
    keyboards.first(where: { $0.device == selected })?.device ?? keyboards.first?.device
  }

  private var layout: Binding<Bool> {
    guard let device else { return $previewMac }
    return Binding(
      get: { preset.swaps.contains(device) },
      set: { enabled in
        preset.swaps.removeAll { $0 == device }
        if enabled { preset.swaps.append(device) }
      })
  }

  private func settingRow<Content: View>(_ title: String, @ViewBuilder content: () -> Content)
    -> some View
  {
    HStack(alignment: .firstTextBaseline, spacing: 12) {
      Text(title).frame(width: 84, alignment: .trailing)
      content().frame(maxWidth: .infinity, alignment: .leading)
    }
  }

  @ViewBuilder private var keyboardSettings: some View {
    settingRow(tr("外接键盘", "Keyboard")) {
      HStack {
        if let device {
          Picker(
            tr("外接键盘", "Keyboard"),
            selection: Binding(get: { device }, set: { selected = $0 })
          ) {
            ForEach(keyboards, id: \.device) { keyboard in
              Text(deviceLabel(keyboard)).tag(keyboard.device)
            }
          }
          .labelsHidden().lineLimit(1).truncationMode(.middle)
          .help(keyboards.first { $0.device == device }?.label ?? "")
        } else {
          Text(loading ? tr("正在读取…", "Loading…") : tr("未连接", "Disconnected"))
            .foregroundStyle(.secondary)
        }
        SwiftUI.Button(action: refresh) {
          Label(tr("刷新键盘", "Refresh keyboards"), systemImage: "arrow.clockwise")
        }
        .labelStyle(.iconOnly).help(tr("刷新键盘", "Refresh keyboards")).disabled(loading)
      }
    }
    settingRow(tr("键盘布局", "Layout")) {
      VStack(alignment: .leading, spacing: 5) {
        Picker(tr("键盘布局", "Layout"), selection: layout) {
          Text(tr("Windows 默认", "Windows default")).tag(false)
          Text(tr("Mac 布局", "Mac layout")).tag(true)
        }.pickerStyle(.segmented).labelsHidden().fixedSize()
        if failed {
          Text(tr("无法读取设备，请启动 Karabiner 后刷新。", "Open Karabiner and refresh to list keyboards."))
            .font(.callout).foregroundStyle(.orange)
        } else {
          note(
            device == nil
              ? tr("仅供预览，连接键盘并刷新后可保存。", "Preview only. Connect a keyboard and refresh to save.")
              : tr(
                "Mac 布局互换 Win 和 Alt 的功能。布局按型号保存。",
                "Mac layout swaps Win and Alt for this keyboard model."))
        }
      }
    }
  }

  private func deviceLabel(_ keyboard: Keyboard) -> String {
    let duplicate = keyboards.filter { $0.displayName == keyboard.displayName }.count > 1
    let showID =
      duplicate || keyboard.name.isEmpty || !connected.contains { $0.device == keyboard.device }
    let name = showID ? keyboard.label : keyboard.displayName
    return name.replacingOccurrences(of: "Bluetooth Low Energy", with: "BLE")
  }

  private func note(_ text: String) -> some View {
    Text(text).font(.callout).foregroundStyle(.secondary)
      .fixedSize(horizontal: false, vertical: true)
  }

  private var shortcuts: some View {
    settingRow(tr("触发键", "Trigger key")) {
      VStack(alignment: .leading, spacing: 6) {
        HStack {
          Picker(tr("触发键", "Trigger key"), selection: $preset.trigger) {
            ForEach(Trigger.allCases, id: \.self) { key in
              Text(key.displayName).tag(key)
            }
          }.labelsHidden()
          SwiftUI.Button {
            showingKeyboard = true
          } label: {
            Label(tr("键盘视图", "Keyboard View"), systemImage: "keyboard")
          }
          .popover(isPresented: $showingKeyboard) {
            KeyboardLayout(trigger: $preset.trigger, macLayout: layout.wrappedValue)
              .padding(18).frame(width: 600)
          }
        }
        note(preset.trigger.instruction)
      }
    }
  }

  @ViewBuilder private var panelSettings: some View {
    settingRow(tr("提示窗", "Panel")) {
      HStack {
        Toggle(
          tr("长按触发键 0.5 秒后显示", "Show after a 0.5-second hold"),
          isOn: Binding(get: { !preset.standalone }, set: { preset.standalone = !$0 }))
        SwiftUI.Button(tr("预览", "Preview")) { preview(preset.trigger) }
          .disabled(preset.standalone)
      }
    }
    if !preset.standalone {
      settingRow(tr("登录时", "At login")) {
        switch LoginControl.mode(login, failed: loginFailure != nil) {
        case .toggle:
          Toggle(
            tr("启动 FnHints", "Start FnHints"),
            isOn: Binding(get: { login == .enabled }, set: setLogin)
          ).frame(height: 24)
        case .approve, .settings:
          VStack(alignment: .leading, spacing: 5) {
            SwiftUI.Button(
              login == .requiresApproval
                ? tr("在登录项中允许启动…", "Approve in Login Items…")
                : tr("在系统设置中管理…", "Manage in System Settings…")
            ) {
              SMAppService.openSystemSettingsLoginItems()
            }
            .help(
              tr("在「登录时打开」中添加或移除 FnHints.app。", "Add or remove FnHints.app under Open at Login."))
            if let loginFailure { Text(loginFailure).font(.callout).foregroundStyle(.orange) }
          }
        }
      }
    }
  }

  private var instructions: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(tr("在 Karabiner 中启用规则", "Enable the rule in Karabiner")).font(.headline)
      Text(
        tr(
          "打开「复杂修改 → 添加自定义规则」，全选示例，粘贴并保存。",
          "Open Complex Modifications → Add your own rule. Replace the sample with the copied rule and save."
        ))
      Text(
        tr(
          "也可以在「添加预设规则」中启用 FnHints。两种方式选一种，更新时请移除旧规则。",
          "Alternatively, enable FnHints under Add predefined rule. Use one method and remove old copies when updating."
        ))
    }
    .fixedSize(horizontal: false, vertical: true).frame(width: 300).padding()
  }

  private var ruleActions: some View {
    VStack(spacing: 16) {
      HStack {
        if dependency != .ready {
          Label(
            tr("需要 Karabiner-Elements 16 或更高版本", "Karabiner-Elements 16 or later required"),
            systemImage: "exclamationmark.triangle.fill"
          ).foregroundStyle(.orange)
          Spacer()
          Link(
            dependency == .missing ? tr("下载", "Download") : tr("更新", "Update"),
            destination: URL(string: "https://karabiner-elements.pqrs.org/")!)
        } else {
          if prepared { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green) }
          note(
            prepared
              ? tr("规则已复制。请在 Karabiner 中粘贴并保存。", "Rule copied. Paste and save it in Karabiner.")
              : tr(
                "保存后会打开 Karabiner，请在「复杂修改」中粘贴规则。",
                "Paste the rule in Complex Modifications when Karabiner opens."))
          Spacer()
          SwiftUI.Button(tr("如何启用？", "How to enable")) { showingInstructions = true }
            .buttonStyle(.link).font(.callout)
            .popover(isPresented: $showingInstructions) { instructions }
        }
      }
      HStack {
        SwiftUI.Button(tr("恢复默认", "Restore Defaults")) {
          preset = Preset()
          previewMac = false
        }.help(
          tr(
            "恢复右 Ctrl、提示窗和所有型号的 Windows 默认布局",
            "Reset the trigger, panel and layouts for all keyboards"))
        Spacer()
        SwiftUI.Button(tr("关闭", "Close"), action: close).keyboardShortcut(.cancelAction)
        SwiftUI.Button(tr("保存并复制规则", "Save & Copy Rule"), action: save)
          .keyboardShortcut(.defaultAction)
          .disabled(dependency != .ready || loading)
      }
    }
  }

  var body: some View {
    VStack(spacing: 18) {
      VStack(spacing: 10) {
        keyboardSettings
        Divider().padding(.vertical, 3)
        shortcuts
        panelSettings
      }
      Divider()
      ruleActions
    }
    .padding(22).frame(width: 508)
    .onAppear(perform: refresh)
    .onChange(of: preset) { _, _ in prepared = false }
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification))
    { _ in
      login = SMAppService.mainApp.status
      if login == .enabled || login == .requiresApproval { loginFailure = nil }
      if dependency != .ready { refresh() }
    }
    .alert(
      tr("设置未完成", "Setup incomplete"),
      isPresented: Binding(
        get: { problem != nil }, set: { if !$0 { problem = nil } })
    ) {
      SwiftUI.Button(tr("好", "OK")) {}
    } message: {
      Text(problem ?? "")
    }
  }

  private func refresh() {
    guard !loading else { return }
    dependency = Dependency.check()
    guard dependency == .ready else { return }
    loading = true
    DispatchQueue.global(qos: .userInitiated).async {
      let devices = try? Keyboard.connected()
      DispatchQueue.main.async {
        connected = devices ?? []
        failed = devices == nil
        loading = false
      }
    }
  }

  private func save() {
    prepared = false
    do {
      guard try preset.saveAndCopy(to: Preset.file, clipboard: .general) else {
        problem = tr(
          "预设已保存，但写入剪贴板失败。请重试，或在 Karabiner 中添加 FnHints 预设。",
          "The preset was saved, but copying failed. Try again or enable the FnHints preset in Karabiner."
        )
        return
      }
      prepared = true
      if !NSWorkspace.shared.open(Keyboard.karabinerApp) {
        problem = tr(
          "预设已保存，规则已复制。请手动打开 Karabiner-Elements。",
          "Preset saved and rule copied. Open Karabiner-Elements manually.")
      }
    } catch {
      problem =
        tr(
          "无法保存预设。请检查文件权限，或将同名自定义文件移到其他位置。",
          "Could not save the preset. Check permissions or move any custom file with the same name."
        ) + "\n" + Preset.file.path
    }
  }

  private func setLogin(_ enable: Bool) {
    loginFailure = nil
    do {
      if enable {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
    } catch {
      let failure = error as NSError
      let action =
        enable
        ? tr("macOS 未能添加登录项", "macOS could not add the login item")
        : tr("macOS 未能移除登录项", "macOS could not remove the login item")
      loginFailure = "\(action) (\(failure.domain) \(failure.code))"
    }
    login = SMAppService.mainApp.status
    if login == (enable ? .enabled : .notRegistered) { loginFailure = nil }
  }
}
