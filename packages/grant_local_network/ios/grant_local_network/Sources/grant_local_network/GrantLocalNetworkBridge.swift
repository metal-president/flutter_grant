import Foundation
import Network

/// Local network permission, called from Dart through FFIgen bindings.
///
/// iOS has no API for this permission. The request advertises and browses
/// for a Bonjour service of the app (the first entry of NSBonjourServices):
/// finding its own service means the permission is granted, and a "policy
/// denied" error means it is not. iOS shows the dialog the first time. The
/// result is remembered, since the status cannot be read without asking.
///
/// Status codes: 0 not determined (not asked yet in this installation),
/// 1 granted, 2 denied; -1 when Info.plist lacks
/// NSLocalNetworkUsageDescription or NSBonjourServices.
@objc(GrantLocalNetworkBridge)
public final class GrantLocalNetworkBridge: NSObject {
  private static let statusKey = "com.ttechapp.grant.localNetwork.status"
  private static let policyDenied: Int32 = -65570  // kDNSServiceErr_PolicyDenied
  private static var active: [GrantLocalNetworkBridge] = []
  private let type: String
  private let name = UUID().uuidString
  private var listener: NWListener?
  private var browser: NWBrowser?
  private var done: (@convention(c) (Int) -> Void)?

  private init(type: String) {
    self.type = type
  }

  @objc public static func status() -> Int {
    UserDefaults.standard.integer(forKey: statusKey)
  }

  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    let info = Bundle.main
    guard info.object(forInfoDictionaryKey: "NSLocalNetworkUsageDescription") != nil,
      let type = (info.object(forInfoDictionaryKey: "NSBonjourServices") as? [String])?.first
    else {
      done(-1)
      return
    }
    DispatchQueue.main.async {
      let bridge = GrantLocalNetworkBridge(type: type)
      bridge.done = done
      active.append(bridge)
      bridge.start()
    }
  }

  private func start() {
    do {
      let listener = try NWListener(using: .tcp)
      listener.service = NWListener.Service(name: name, type: type)
      listener.newConnectionHandler = { $0.cancel() }
      listener.start(queue: .main)
      self.listener = listener
    } catch {
      return finish(2)
    }
    let browser = NWBrowser(for: .bonjour(type: type, domain: "local."), using: .tcp)
    browser.browseResultsChangedHandler = { [weak self] results, _ in
      guard let self else { return }
      let found = results.contains {
        if case .service(let name, _, _, _) = $0.endpoint { return name == self.name }
        return false
      }
      if found { self.finish(1) }
    }
    browser.stateUpdateHandler = { [weak self] state in
      if case .waiting(let error) = state, case .dns(let code) = error,
        code == Self.policyDenied
      {
        self?.finish(2)
      }
    }
    browser.start(queue: .main)
    self.browser = browser
    // The user may leave the dialog open; give up after a minute.
    DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in
      self?.finish(Self.status())
    }
  }

  private func finish(_ code: Int) {
    guard let done else { return }
    self.done = nil
    listener?.cancel()
    browser?.cancel()
    if code != 0 { UserDefaults.standard.set(code, forKey: Self.statusKey) }
    done(code)
    Self.active.removeAll { $0 === self }
  }
}
