// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import Darwin
import Foundation

// Only the 13 button identifiers used by the shortcut rule are accepted.
struct Button: Codable, Equatable {
  let key: Int
  let down: Bool
  var trigger: Trigger? = nil
  static func parse(_ payload: Data) -> Button? {
    guard payload.count <= 128, let event = try? JSONDecoder().decode(Button.self, from: payload),
      (0...12).contains(event.key)
    else { return nil }
    return event
  }
}

final class Bridge {
  static let directory = "/Library/Application Support/org.pqrs/tmp/user/\(getuid())"
  static let path = directory + "/rc-hints.sock"
  private var source: DispatchSourceRead?
  private var path = ""
  private var fd: Int32 = -1
  private var node: ino_t = 0
  var onButton: ((Button) -> Void)?
  private static func address(_ path: String) -> sockaddr_un {
    var addr = sockaddr_un()
    addr.sun_family = sa_family_t(AF_UNIX)
    addr.sun_len = UInt8(MemoryLayout<sockaddr_un>.size)
    withUnsafeMutableBytes(of: &addr.sun_path) { buf in buf.copyBytes(from: path.utf8) }
    return addr
  }
  static func send(_ data: Data, to path: String) -> Bool {
    let s = socket(AF_UNIX, SOCK_DGRAM, 0)
    guard s >= 0 else { return false }
    defer { close(s) }
    var addr = address(path)
    return withUnsafePointer(to: &addr) { ptr in
      ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { a in
        data.withUnsafeBytes { b in
          sendto(
            s, b.baseAddress, b.count, MSG_DONTWAIT, a, socklen_t(MemoryLayout<sockaddr_un>.size))
            == b.count
        }
      }
    }
  }
  func alive() -> Bool {
    var st = stat()
    return fd >= 0 && lstat(path, &st) == 0 && st.st_ino == node
  }
  func start(_ location: String) -> Bool {
    if alive() { return true }
    stop()
    guard location.utf8.count < 104 else { return false }
    var st = stat()
    if lstat(location, &st) == 0 {
      guard st.st_uid == getuid(), (st.st_mode & S_IFMT) == S_IFSOCK else { return false }
      if Self.send(Data("{}".utf8), to: location) || errno != ECONNREFUSED { return false }
      guard unlink(location) == 0 else { return false }
    }
    let s = socket(AF_UNIX, SOCK_DGRAM, 0)
    guard s >= 0 else { return false }
    var addr = Self.address(location)
    let bound = withUnsafePointer(to: &addr) { ptr in
      ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) {
        bind(s, $0, socklen_t(MemoryLayout<sockaddr_un>.size))
      }
    }
    guard bound == 0 else {
      close(s)
      return false
    }
    guard chmod(location, 0o600) == 0 && lstat(location, &st) == 0 else {
      close(s)
      unlink(location)
      return false
    }
    path = location
    node = st.st_ino
    fd = s
    let r = DispatchSource.makeReadSource(fileDescriptor: s, queue: .main)
    r.setEventHandler { [weak self] in
      guard let self = self, self.fd == s else { return }
      var bytes = [UInt8](repeating: 0, count: 256)
      for _ in 0..<64 {
        let n = recv(s, &bytes, bytes.count, MSG_DONTWAIT)
        if n < 0 { break }
        if let e = Button.parse(Data(bytes.prefix(n))) { self.onButton?(e) }
      }
    }
    r.setCancelHandler { close(s) }
    source = r
    r.resume()
    return true
  }
  func stop() {
    if alive() { unlink(path) }
    source?.cancel()
    source = nil
    fd = -1
    node = 0
  }
  deinit { stop() }
}

// Watch the closest existing Karabiner directory, including during early login.
// Re-arm on removal/rename. No periodic stat, heartbeat or retry timer.
final class Endpoint {
  let bridge = Bridge()
  let path: String
  private var watch: DispatchSourceFileSystemObject?
  private var watched: String?
  var onLoss: (() -> Void)?
  init(_ path: String) { self.path = path }

  func connect() {
    if bridge.alive(), watch != nil { return }
    var dir = (path as NSString).deletingLastPathComponent
    while !dir.isEmpty && dir != "/" {
      if watched == dir, watch != nil { break }
      let f = open(dir, O_EVTONLY | O_DIRECTORY | O_CLOEXEC)
      if f >= 0 {
        watch?.cancel()
        let next = DispatchSource.makeFileSystemObjectSource(
          fileDescriptor: f, eventMask: [.write, .rename, .delete, .revoke], queue: .main)
        next.setEventHandler { [weak self] in
          guard let self, let current = self.watch, current.handle == f else { return }
          let lost = !current.data.intersection([.rename, .delete, .revoke]).isEmpty
          if lost {
            current.cancel()
            self.watch = nil
            self.watched = nil
          }
          if lost || !self.bridge.alive() {
            self.onLoss?()
            self.connect()
          }
        }
        next.setCancelHandler { close(f) }
        watch = next
        watched = dir
        next.resume()
        break
      }
      dir = (dir as NSString).deletingLastPathComponent
    }
    _ = bridge.start(path)
  }

  func stop() {
    watch?.cancel()
    watch = nil
    watched = nil
    bridge.stop()
  }
  deinit { stop() }
}
