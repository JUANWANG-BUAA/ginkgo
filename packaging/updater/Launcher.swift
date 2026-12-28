import AppKit
import Security

// The sandboxed runner can pass an opened document, not arbitrary launch
// arguments. Accept only a fresh ticket from a running copy of this bundle.
final class Launcher: NSObject, NSApplicationDelegate {
  private var started = false

  func application(_ sender: NSApplication, openFiles filenames: [String]) {
    guard !started, filenames.count == 1 else {
      sender.reply(toOpenOrPrint: .failure)
      return
    }
    started = true
    let ticket = URL(fileURLWithPath: filenames[0])
    do {
      let info = try ticket.resourceValues(forKeys: [.fileSizeKey, .isSymbolicLinkKey, .contentModificationDateKey])
      guard info.isSymbolicLink == false, (info.fileSize ?? .max) < 16384,
            abs(info.contentModificationDate?.timeIntervalSinceNow ?? .infinity) < 120 else {
        throw CocoaError(.fileReadCorruptFile)
      }
      let fields = try PropertyListDecoder().decode([String].self, from: Data(contentsOf: ticket))
      guard fields.count == 7, let pid = Int32(fields[5]),
            let running = NSRunningApplication(processIdentifier: pid),
            let host = running.bundleURL, host.path == fields[0],
            Bundle.main.bundleURL.path == host.appendingPathComponent("Contents/Helpers/GinkgoUpdater.app").path,
            ticket.lastPathComponent == fields[4] + ".ginkgoupdate",
            fields[4].range(of: "^[0-9a-f]{32}$", options: .regularExpression) != nil,
            ticket.deletingLastPathComponent().lastPathComponent == "updates",
            ticket.deletingLastPathComponent().appendingPathComponent(fields[2]+".dmg").path == fields[1],
            validSignature(fields) else { throw CocoaError(.fileReadCorruptFile) }
      try FileManager.default.removeItem(at: ticket)
      let installer = Process()
      installer.executableURL = Bundle.main.bundleURL.appendingPathComponent("Contents/MacOS/replace")
      installer.arguments = Array(fields.prefix(6))
      try installer.run()
      sender.reply(toOpenOrPrint: .success)
    } catch {
      sender.reply(toOpenOrPrint: .failure)
    }
    sender.terminate(nil)
  }

  private func validSignature(_ fields: [String]) -> Bool {
    guard let url = Bundle.main.url(forResource: "update", withExtension: "der"),
          let der = try? Data(contentsOf: url),
          let key = SecKeyCreateWithData(der as CFData, [
            kSecAttrKeyClass: kSecAttrKeyClassPublic, kSecAttrKeyType: kSecAttrKeyTypeRSA
          ] as CFDictionary, nil),
          let signature = Data(base64Encoded: fields[6]),
          let size = try? URL(fileURLWithPath: fields[1]).resourceValues(forKeys: [.fileSizeKey]).fileSize else {
      return false
    }
    let message = "Ginkgo-Update-v1\nGinkgo-\(fields[3])-macos-universal.dmg\n\(size)\n\(fields[2])\n"
    return SecKeyVerifySignature(key, .rsaSignatureMessagePKCS1v15SHA256,
      Data(message.utf8) as CFData, signature as CFData, nil)
  }
}

let delegate = Launcher()
let application = NSApplication.shared
application.delegate = delegate
application.run()
