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

  init() {
    let window = NSWindow(
      contentRect: .zero, styleMask: [.titled, .closable],
      backing: .buffered, defer: false)
    window.contentViewController = NSHostingController(
      rootView: SetupView { [weak window] in
        window?.close()
      })
    window.title = Self.title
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
  let close: () -> Void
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

  private var keyboardSettings: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 10) {
        if let device {
          Picker(
            tr("外接键盘", "Keyboard"),
            selection: Binding(
              get: { device }, set: { selected = $0 }
            )
          ) {
            ForEach(keyboards, id: \.device) { keyboard in
              let duplicate = keyboards.filter { $0.displayName == keyboard.displayName }.count > 1
              let showID =
                duplicate || keyboard.name.isEmpty
                || !connected.contains { $0.device == keyboard.device }
              let name = showID ? keyboard.label : keyboard.displayName
              Text(name.replacingOccurrences(of: "Bluetooth Low Energy", with: "BLE")).tag(
                keyboard.device)
            }
          }.lineLimit(1).help(keyboards.first { $0.device == device }?.label ?? "")
        } else {
          Text(loading ? tr("正在读取键盘…", "Loading keyboards…") : tr("布局预览", "Layout preview")).font(
            .headline)
          Spacer()
        }
        SwiftUI.Button(action: refresh) {
          Image(systemName: "arrow.clockwise")
        }.help(tr("刷新键盘", "Refresh keyboards")).disabled(loading)
        Picker(tr("键盘布局", "Layout"), selection: layout) {
          Text(tr("Windows 默认", "Windows default")).tag(false)
          Text(tr("Mac 布局", "Mac layout")).tag(true)
        }.pickerStyle(.segmented).labelsHidden().frame(width: 238)
      }
      if failed {
        Text(tr("无法读取设备，请启动 Karabiner 后刷新。", "Open Karabiner and refresh to list keyboards."))
          .foregroundStyle(.orange)
      }
      Text(
        device == nil
          ? tr(
            "当前仅预览布局。连接外接键盘并刷新后，即可为该型号保存布局。",
            "Preview only. Connect a keyboard and refresh to save its layout.")
          : tr(
            "Mac 布局互换 Win 和 Alt 的功能。布局按型号保存，同型号键盘共用。",
            "Mac layout swaps Win and Alt. Each keyboard model has its own layout.")
      )
      .font(.callout).foregroundStyle(.secondary)
      Divider()
      KeyboardLayout(trigger: $preset.trigger, macLayout: layout.wrappedValue)
    }.padding(16).background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 14))
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack(spacing: 14) {
        Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 48, height: 48)
        VStack(alignment: .leading, spacing: 4) {
          Text("FnHints").font(.title.bold())
          Text(
            tr(
              "按住\(preset.trigger.displayName)，使用 F1～F12 控制 Mac。",
              "Hold \(preset.trigger.displayName) and use F1–F12 to control your Mac.")
          )
          .foregroundStyle(.secondary)
        }
      }
      if dependency != .ready {
        HStack {
          Label(
            tr("需要 Karabiner-Elements 16 或更高版本", "Karabiner-Elements 16 or later required"),
            systemImage: "exclamationmark.triangle"
          ).foregroundStyle(.orange)
          Spacer()
          Link(
            dependency == .missing ? tr("下载", "Download") : tr("更新", "Update"),
            destination: URL(string: "https://karabiner-elements.pqrs.org/")!)
        }
      }
      keyboardSettings
      Toggle(
        tr("长按 0.5 秒显示快捷键提示窗", "Show shortcuts after holding for 0.5 seconds"),
        isOn: Binding(get: { !preset.standalone }, set: { preset.standalone = !$0 }))
      if !preset.standalone {
        switch LoginControl.mode(login, failed: loginFailure != nil) {
        case .approve:
          SwiftUI.Button(tr("在登录项设置中允许自启", "Approve in Login Items")) {
            SMAppService.openSystemSettingsLoginItems()
          }
        case .settings:
          VStack(alignment: .leading, spacing: 5) {
            SwiftUI.Button(tr("在系统设置中管理登录自启…", "Manage Login Items in System Settings…")) {
              SMAppService.openSystemSettingsLoginItems()
            }
            if let loginFailure {
              Text(loginFailure).foregroundStyle(.orange)
            }
            Text(tr(
              "在「登录时打开」中点「+」选择 FnHints.app，或选中它点「−」取消自启。以系统列表为准。",
              "Under Open at Login, click + to add FnHints.app or select it and click − to remove it. Check the list for its current status."))
              .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
          }
        case .toggle:
          Toggle(
            tr("登录时启动 FnHints", "Start FnHints at login"),
            isOn: Binding(get: { login == .enabled }, set: setLogin))
        }
      }
      Divider()
      VStack(alignment: .leading, spacing: 6) {
        Text(
          prepared
            ? tr("预设已保存，合并规则已复制", "Preset saved and combined rule copied")
            : tr("保存时会将完整规则复制到剪贴板", "Saving copies one complete rule to the clipboard")
        ).font(.headline)
        Text(
          tr(
            "在 Karabiner「复杂修改 → 添加自定义规则」中全选示例，粘贴并保存。也可直接启用 FnHints 预设，二选一。更新时请替换旧规则。",
            "In Karabiner → Complex Modifications → Add your own rule, replace the sample with the copied rule and save. Alternatively enable the FnHints preset. Use only one copy."
          )
        )
        .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      }
      HStack {
        SwiftUI.Button(tr("关闭", "Close"), action: close).keyboardShortcut(
          .cancelAction)
        SwiftUI.Button(tr("恢复默认", "Restore Defaults")) {
          preset = Preset()
          previewMac = false
        }.help(
          tr(
            "恢复右 Ctrl、提示窗和所有型号的 Windows 默认布局",
            "Reset the trigger, panel and layouts for all keyboards"))
        Spacer()
        SwiftUI.Button(tr("保存、复制规则并打开 Karabiner", "Save, Copy Rule and Open Karabiner"), action: save)
          .keyboardShortcut(.defaultAction).disabled(dependency != .ready || loading)
      }
    }
    .padding(22).frame(width: 704)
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
          "The preset was saved, but copying failed. Try again or enable the FnHints preset in Karabiner.")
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
      let action = enable
        ? tr("macOS 未能添加登录项", "macOS could not add the login item")
        : tr("macOS 未能移除登录项", "macOS could not remove the login item")
      loginFailure = "\(action) (\(failure.domain) \(failure.code))"
    }
    login = SMAppService.mainApp.status
    if login == (enable ? .enabled : .notRegistered) { loginFailure = nil }
  }
}
