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
    // Also in windows/runner/win32_window.cpp and linux/runner/my_application.cc.
    self.contentMinSize = NSSize(width: 400, height: 300)

    RegisterGeneratedPlugins(registry: flutterViewController)

    // The lines of the menu bar for macOS itself, such as "hide:". They come from
    // lib/window/menu_bar.dart.
    FlutterMethodChannel(
      name: "typstwriter/mac",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    ).setMethodCallHandler { call, result in
      NSApp.sendAction(Selector(call.method), to: nil, from: nil)
      result(nil)
    }

    super.awakeFromNib()
  }
}
