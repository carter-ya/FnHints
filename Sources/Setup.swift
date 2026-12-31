// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import AppKit
import ServiceManagement
import SwiftUI

func tr(_ chinese: String, _ english: String) -> String {
  SwapPicker.chinese ? chinese : english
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
  @State private var preset = (try? Preset.read(from: Preset.file)) ?? Preset()
  @State private var selected: Karabiner.Device?
  @State private var previewMac = false
  @State private var connected: [Keyboard] = []
  @State private var loading = false
  @State private var failed = false
  @State private var prepared = false
  @State private var problem: String?
  @State private var login = SMAppService.mainApp.status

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
          Text("RightCtrlHints").font(.title.bold())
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
        if login == .requiresApproval {
          SwiftUI.Button(tr("在登录项设置中允许自启", "Approve in Login Items")) {
            SMAppService.openSystemSettingsLoginItems()
          }
        } else {
          Toggle(
            tr("登录时启动 RightCtrlHints", "Start RightCtrlHints at login"),
            isOn: Binding(get: { login == .enabled }, set: setLogin))
        }
      }
      Divider()
      VStack(alignment: .leading, spacing: 6) {
        Text(
          prepared
            ? tr("预设已保存，请在 Karabiner 中启用", "Preset saved. Enable it in Karabiner.")
            : tr("在 Karabiner 中启用一条规则", "Enable one rule in Karabiner")
        ).font(.headline)
        Text(
          tr(
            "在「设备」中打开「修改事件」，再到「复杂修改 → 添加预设规则」中启用 RightCtrlHints。更新时先移除旧的 RightCtrlHints 规则，避免重复。",
            "Turn on Modify events in Devices. In Complex Modifications → Add predefined rule, enable RightCtrlHints. Remove older RightCtrlHints rules first when updating."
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
        SwiftUI.Button(tr("保存预设并打开 Karabiner", "Save Preset and Open Karabiner"), action: save)
          .keyboardShortcut(.defaultAction).disabled(dependency != .ready || loading)
      }
    }
    .padding(22).frame(width: 704)
    .onAppear(perform: refresh)
    .onChange(of: preset) { _, _ in prepared = false }
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification))
    { _ in
      login = SMAppService.mainApp.status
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
    do {
      try preset.save(to: Preset.file)
      prepared = true
      if !NSWorkspace.shared.open(Keyboard.karabinerApp) {
        problem = tr(
          "预设已保存，请手动打开 Karabiner-Elements。", "Preset saved. Open Karabiner-Elements manually.")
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
    do {
      if enable {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
    } catch {
      problem =
        tr(
          "请先将应用移到「应用程序」，也可从系统设置添加登录项。",
          "Move the app to Applications or add it in System Settings.") + "\n"
        + error.localizedDescription
    }
    login = SMAppService.mainApp.status
  }
}
