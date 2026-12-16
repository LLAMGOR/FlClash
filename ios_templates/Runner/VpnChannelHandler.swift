import Flutter
import Foundation
import NetworkExtension

final class VpnChannelHandler: NSObject {
    private static let appGroupId = "group.com.follow.clash"
    private static let tunnelBundleId = "com.follow.clash.PacketTunnel"
    private static let packageName = "com.follow.clash"

    private let serviceChannel: FlutterMethodChannel
    private let appChannel: FlutterMethodChannel
    private var manager: NETunnelProviderManager?

    init(messenger: FlutterBinaryMessenger) {
        self.serviceChannel = FlutterMethodChannel(
            name: "\(Self.packageName)/service",
            binaryMessenger: messenger
        )
        self.appChannel = FlutterMethodChannel(
            name: "\(Self.packageName)/app",
            binaryMessenger: messenger
        )
        super.init()

        serviceChannel.setMethodCallHandler(handleServiceCall)
        appChannel.setMethodCallHandler(handleAppCall)
        loadOrCreateManager()
    }

    private func loadOrCreateManager(completion: ((NETunnelProviderManager?) -> Void)? = nil) {
        NETunnelProviderManager.loadAllFromPreferences { [weak self] managers, error in
            if let existing = managers?.first(where: {
                ($0.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == Self.tunnelBundleId
            }) {
                self?.manager = existing
                completion?(existing)
                return
            }

            let newManager = NETunnelProviderManager()
            let proto = NETunnelProviderProtocol()
            proto.providerBundleIdentifier = Self.tunnelBundleId
            proto.serverAddress = "FlClash"
            newManager.protocolConfiguration = proto
            newManager.localizedDescription = "FlClash"
            newManager.isEnabled = true

            newManager.saveToPreferences { saveError in
                if saveError == nil {
                    newManager.loadFromPreferences { _ in
                        self?.manager = newManager
                        completion?(newManager)
                    }
                } else {
                    completion?(nil)
                }
            }
        }
    }

    private func handleServiceCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "init":
            loadOrCreateManager { mgr in
                result(mgr == nil ? "Failed to initialize NETunnelProviderManager" : "")
            }
        case "start":
            loadOrCreateManager { mgr in
                guard let mgr = mgr else {
                    result(FlutterError(code: "VPN_INIT", message: "No VPN manager", details: nil))
                    return
                }
                do {
                    try mgr.connection.startVPNTunnel()
                    result(nil)
                } catch {
                    result(FlutterError(code: "VPN_START", message: error.localizedDescription, details: nil))
                }
            }
        case "stop", "cancel":
            manager?.connection.stopVPNTunnel()
            result(0)
        case "syncState":
            if let stateJson = call.arguments as? String,
               let groupUrl = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupId) {
                let stateFile = groupUrl.appendingPathComponent("shared_state.json")
                try? stateJson.write(to: stateFile, atomically: true, encoding: .utf8)
            }
            result("")
        case "restore":
            let isConnected = manager?.connection.status == .connected
            result(isConnected ? Int(Date().timeIntervalSince1970 * 1000) : nil)
        case "take", "claim", "rollback", "pause", "resume", "restart":
            result(0)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func handleAppCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "watchNetwork":
            result(true)
        case "extractAsset":
            result(nil)
        default:
            result(nil)
        }
    }
}
