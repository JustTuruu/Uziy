import Flutter
import UIKit

/// The system tab bar (`UITabBar`) as a Flutter platform view, so iOS 26 draws the real Liquid Glass — the floating
/// capsule, the refraction of what scrolls under it and the lens that follows the finger. Flutter side:
/// `lib/widgets/liquid_tab_bar.dart`.
final class LiquidTabBarFactory: NSObject, FlutterPlatformViewFactory {
  static let viewType = "uziy/liquid_tab_bar"

  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    let channel = FlutterMethodChannel(name: "\(Self.viewType)/\(viewId)", binaryMessenger: messenger)
    return LiquidTabBarView(frame: frame, channel: channel, arguments: args as? [String: Any] ?? [:])
  }
}

final class LiquidTabBarView: NSObject, FlutterPlatformView, UITabBarDelegate {
  private let container: UIView
  private let bar: UITabBar
  private let channel: FlutterMethodChannel

  init(frame: CGRect, channel: FlutterMethodChannel, arguments: [String: Any]) {
    // The view is taller than the bar, so the glass's shadow and swelling lens stay inside it and Flutter can draw
    // sheets over them.
    let headroom = arguments["headroom"] as? Double ?? 0
    container = UIView(frame: frame)
    bar = UITabBar()
    self.channel = channel
    super.init()
    container.addSubview(bar)
    bar.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      bar.topAnchor.constraint(equalTo: container.topAnchor, constant: headroom),
      bar.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      bar.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      bar.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])
    bar.delegate = self
    bar.items = Self.items(from: arguments)
    apply(arguments)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update" else { return result(FlutterMethodNotImplemented) }
      self?.apply(call.arguments as? [String: Any] ?? [:])
      result(nil)
    }
  }

  func view() -> UIView { container }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    channel.invokeMethod("select", arguments: item.tag)
  }

  /// The glyphs are drawn by Flutter (the app's own artwork) and tinted by the system, so they arrive as templates.
  private static func items(from arguments: [String: Any]) -> [UITabBarItem] {
    let labels = arguments["labels"] as? [String] ?? []
    let icons = arguments["icons"] as? [FlutterStandardTypedData] ?? []
    let scale = arguments["scale"] as? Double ?? 1
    return zip(labels, icons).enumerated().map { index, tab in
      let image = UIImage(data: tab.1.data, scale: scale)?.withRenderingMode(.alwaysTemplate)
      return UITabBarItem(title: tab.0, image: image, tag: index)
    }
  }

  private func apply(_ arguments: [String: Any]) {
    if let dark = arguments["dark"] as? Bool {
      bar.overrideUserInterfaceStyle = dark ? .dark : .light
    }
    if let tint = arguments["tint"] as? Int {
      bar.tintColor = UIColor(argb: tint)
    }
    if let selected = arguments["selected"] as? Int, let items = bar.items, items.indices.contains(selected),
       bar.selectedItem !== items[selected] {
      bar.selectedItem = items[selected]
    }
  }
}

private extension UIColor {
  convenience init(argb: Int) {
    func channel(_ shift: Int) -> CGFloat { CGFloat((argb >> shift) & 0xFF) / 255 }
    self.init(red: channel(16), green: channel(8), blue: channel(0), alpha: channel(24))
  }
}
