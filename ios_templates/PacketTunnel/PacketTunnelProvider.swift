import Foundation
import NetworkExtension

class PacketTunnelProvider: NEPacketTunnelProvider {
    private static let appGroupId = "group.com.follow.clash"
    private var session: UInt64 = 0

    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
        settings.mtu = 1500

        let ipv4 = NEIPv4Settings(addresses: ["172.19.0.1"], subnetMasks: ["255.255.255.252"])
        ipv4.includedRoutes = [NEIPv4Route.default()]
        settings.ipv4Settings = ipv4

        let dns = NEDNSSettings(servers: ["172.19.0.2"])
        dns.matchDomains = [""]
        settings.dnsSettings = dns

        setTunnelNetworkSettings(settings) { [weak self] error in
            if let error = error {
                completionHandler(error)
                return
            }
            self?.bootConcordCore()
            completionHandler(nil)
        }
    }

    private func bootConcordCore() {
        let startCode = concord_start(nil, nil)
        if startCode != 0 {
            NSLog("[FlClash] concord_start returned %d", startCode)
        }
        // Obtain the UTUN file descriptor from NEPacketTunnelFlow (KVC fallback for Darwin TUN)
        if let tunFd = packetFlow.value(forKeyPath: "socket.fileDescriptor") as? Int32, tunFd > 0 {
            session = concord_adopt_fd(tunFd)
            NSLog("[FlClash] concord_adopt_fd(%d) -> session %llu", tunFd, session)
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        if session != 0 {
            concord_close(session)
            session = 0
        }
        completionHandler()
    }

    override func handleAppMessage(_ messageData: Data, completionHandler: ((Data?) -> Void)?) {
        if session != 0 {
            messageData.withUnsafeBytes { rawBuffer in
                if let ptr = rawBuffer.bindMemory(to: UInt8.self).baseAddress {
                    _ = concord_send(session, ptr, messageData.count)
                }
            }
        }
        completionHandler?(nil)
    }
}
