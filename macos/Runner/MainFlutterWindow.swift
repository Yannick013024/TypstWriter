import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController

    // As large as on Windows and Linux, in the middle of the screen. A small
    // screen makes it smaller. visibleFrame is without the menu bar and the Dock.
    var windowFrame = self.frameRect(
      forContentRect: NSRect(x: 0, y: 0, width: 1280, height: 720))
    if let screen = NSScreen.main?.visibleFrame {
      windowFrame.size.width = min(windowFrame.width, screen.width)
      windowFrame.size.height = min(windowFrame.height, screen.height)
      windowFrame.origin.x = screen.midX - windowFrame.width / 2
      windowFrame.origin.y = screen.midY - windowFrame.height / 2
    }
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
