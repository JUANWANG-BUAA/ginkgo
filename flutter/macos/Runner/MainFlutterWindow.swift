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

    super.awakeFromNib()
  }
}
