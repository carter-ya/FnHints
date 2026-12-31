// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import AppKit

final class Agent: NSObject, NSApplicationDelegate {
  static func menuIcon(at url: URL) -> NSImage? {
    guard let image = NSImage(contentsOf: url) else { return nil }
    image.size = NSSize(width: 20, height: 18)
    image.isTemplate = true
    image.accessibilityDescription = "FnHints"
    return image
  }

  let hud = HUD()
  let disconnect = DisconnectWatch()
  #if TESTING
    private var suite: DesktopTests?
    let endpoint = Endpoint("/tmp/rch-\(UUID().uuidString)/hints.sock")
  #else
    let endpoint = Endpoint(Bridge.path)
    private let picker = SwapPicker()
    private var setup: SetupWindow?
    private var statusItem: NSStatusItem?

    @MainActor private func installMenu() {
      let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
      if let url = Bundle.main.url(forResource: "MenuBarTemplate", withExtension: "svg"),
        let icon = Self.menuIcon(at: url)
      {
        item.button?.image = icon
      } else {
        item.button?.title = "Fn"
      }
      item.button?.setAccessibilityLabel("FnHints")
      item.button?.toolTip = "FnHints"
      let menu = NSMenu()
      menu.addItem(withTitle: SetupWindow.title + "…", action: #selector(configure), keyEquivalent: ",").target = self
      menu.addItem(withTitle: SwapPicker.chinese ? "预览快捷键" : "Preview Shortcuts",
        action: #selector(preview), keyEquivalent: "").target = self
      menu.addItem(.separator())
      menu.addItem(withTitle: SwapPicker.chinese ? "单独复制互换规则…" : "Copy Separate Swap Rule…",
        action: #selector(configureSwap), keyEquivalent: "").target = self
      menu.addItem(withTitle: SwapPicker.chinese ? "退出 FnHints" : "Quit FnHints",
        action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
      item.menu = menu
      statusItem = item
    }

    @objc private func configureSwap() { picker.show() }

    @MainActor @objc private func configure() {
      if setup?.window?.isVisible != true {
        setup = SetupWindow { [weak self] trigger in self?.showPreview(trigger) }
      }
      setup?.present()
    }
  #endif
  private var state = HintState()
  private var alarm: DispatchSourceTimer?
  private(set) var deadline: Double?
  var now: Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e9 }

  func applicationDidFinishLaunching(_ note: Notification) {
    #if !TESTING
      if CommandLine.arguments.dropFirst().first == "--setup" {
        configure()
        return
      }
      if CommandLine.arguments.dropFirst().first == "--configure-swap" {
        // The standalone picker must never take over a running panel's socket.
        picker.show { NSApp.terminate(nil) }
        return
      }
      installMenu()
    #endif
    endpoint.bridge.onButton = { [weak self] e in
      guard let self else { return }
      self.state.receive(e, at: self.now)
      self.render()
    }
    endpoint.onLoss = { [weak self] in self?.reset() }
    let nc = NSWorkspace.shared.notificationCenter
    for name in [
      NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification,
      NSWorkspace.screensDidSleepNotification,
    ] {
      nc.addObserver(self, selector: #selector(reset), name: name, object: nil)
    }
    for name in [
      NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification,
      NSWorkspace.screensDidWakeNotification,
    ] {
      nc.addObserver(self, selector: #selector(reconnect), name: name, object: nil)
    }
    #if TESTING
      suite = DesktopTests(self)
      suite?.start()
    #else
      disconnect.removed = { [weak self] in self?.reset() }
      disconnect.start()
      reconnect()
      if CommandLine.arguments.contains("--preview") {
        preview()
      } else if !UserDefaults.standard.bool(forKey: SetupWindow.shownKey) {
        configure()
        UserDefaults.standard.set(true, forKey: SetupWindow.shownKey)
      }
    #endif
  }
  func applicationWillTerminate(_ note: Notification) {
    alarm?.cancel()
    endpoint.stop()
    #if TESTING
      suite?.cleanup()
    #endif
  }
  @objc func reconnect() { endpoint.connect() }
  @objc func reset() {
    state = HintState()
    render()
  }
  @objc func preview() {
    let preset = try? Preset.load(from: Preset.file)
    showPreview(preset?.trigger ?? .rightCtrl)
  }
  private func showPreview(_ trigger: Trigger) {
    state.preview(at: now, trigger: trigger)
    render()
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    preview()
    return false
  }

  // At most one pending deadline. Cancel a short tap before it wakes us.
  private func schedule(_ next: Double?) {
    if next == deadline { return }
    alarm?.cancel()
    alarm = nil
    deadline = next
    guard let next else { return }
    let timer = DispatchSource.makeTimerSource(flags: .strict, queue: .main)
    timer.schedule(
      deadline: .init(uptimeNanoseconds: UInt64((next * 1e9).rounded(.up))),
      repeating: .never, leeway: .milliseconds(1))
    timer.setEventHandler { [weak self] in
      guard let self, self.deadline == next else { return }
      self.alarm?.cancel()
      self.alarm = nil
      self.deadline = nil
      self.render()
    }
    alarm = timer
    timer.resume()
  }
  private func render() {
    let frame = state.frame(at: now)
    schedule(frame.next)
    if frame.visible {
      if !hud.isVisible { hud.present(trigger: state.trigger) }
      hud.highlight(frame.lit)
    } else if hud.isVisible {
      hud.highlight([])
      hud.orderOut(nil)
    }
    #if TESTING
      suite?.observe()
    #endif
  }
}
#if TESTING
  if !CommandLine.arguments.contains("--test") {
    testLogic()
    exit(0)
  }
#else
  let arguments = Array(CommandLine.arguments.dropFirst())
  if arguments == ["--list-keyboards"] {
    do {
      for keyboard in try Keyboard.connected() { print(keyboard.label) }
    } catch {
      fputs("Cannot list Karabiner keyboards: \(error.localizedDescription)\n", stderr)
      exit(1)
    }
    exit(0)
  }
  if let flag = arguments.first, ["--rule", "--asset", "--standalone", "--swap", "--trigger"].contains(flag) {
    var data: Data
    do {
      data = try Karabiner.export(arguments)
    } catch {
      fputs(error.localizedDescription + "\n", stderr)
      exit(64)
    }
    data.append(0x0A)
    do {
      try FileHandle.standardOutput.write(contentsOf: data)
    } catch {
      fputs("Cannot write Karabiner JSON: \(error.localizedDescription)\n", stderr)
      exit(74)
    }
    exit(0)
  }
#endif
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let agent = Agent()
app.delegate = agent
app.run()
