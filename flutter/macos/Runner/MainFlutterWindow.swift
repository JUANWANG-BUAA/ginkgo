import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let targetSize = NSSize(width: 1280, height: 800)
    self.contentViewController = flutterViewController
    self.setContentSize(targetSize)
    self.minSize = NSSize(width: 480, height: 600)
    self.title = "Ginkgo"
    self.styleMask.insert(.fullSizeContentView)
    self.titlebarAppearsTransparent = true
    self.titleVisibility = .hidden
    self.isMovableByWindowBackground = true
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)

    FlutterMethodChannel(
      name: "cn.edu.buaa.ginkgo/update", binaryMessenger: flutterViewController.engine.binaryMessenger
    ).setMethodCallHandler { call, result in
      guard call.method == "launchUpdater", let fields = call.arguments as? [String],
            fields.count == 7, fields[0] == Bundle.main.bundlePath,
            fields[4].range(of: "^[0-9a-f]{32}$", options: .regularExpression) != nil else {
        result(FlutterMethodNotImplemented)
        return
      }
      let helper = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/GinkgoUpdater.app")
      let ticket = URL(fileURLWithPath: fields[1]).deletingLastPathComponent()
        .appendingPathComponent(fields[4] + ".ginkgoupdate")
      do {
        try PropertyListEncoder().encode(fields).write(to: ticket, options: .withoutOverwriting)
        let options = NSWorkspace.OpenConfiguration()
        options.createsNewApplicationInstance = true
        NSWorkspace.shared.open([ticket], withApplicationAt: helper, configuration: options) { app, error in
          DispatchQueue.main.async { result(app != nil && error == nil) }
        }
      } catch {
        result(false)
      }
    }

    super.awakeFromNib()
  }
}
