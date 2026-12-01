import Flutter
import Foundation
import Libbox

/// `sing_box/dns_queries`: DNS resolutions of the running core through the
/// `CommandDNS` subscription. Only the sing-box-lx libbox has the command
/// (this file lives in `Core/lx`; the standard core has a stub).
final class DnsQueryStreamHandler: NSObject, FlutterStreamHandler {
    private let isServiceActive: () -> Bool
    private let connectQueue: DispatchQueue
    private var sink: FlutterEventSink?
    private var client: LibboxCommandClient?
    private var generation: UInt64 = 0
    private var connecting = false
    private var connected = false
    private var retryWork: DispatchWorkItem?

    init(isServiceActive: @escaping () -> Bool) {
        self.isServiceActive = isServiceActive
        connectQueue = DispatchQueue(label: "sing_box.command.dns_queries")
    }

    // MARK: FlutterStreamHandler

    func onListen(withArguments _: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        sink = events
        teardown()
        attemptConnect()
        return nil
    }

    func onCancel(withArguments _: Any?) -> FlutterError? {
        sink = nil
        teardown()
        return nil
    }

    // MARK: Service state

    /// The tunnel status changed: connect right away instead of waiting for
    /// the next retry.
    func serviceStateChanged() {
        guard sink != nil, !connected, !connecting else { return }
        attemptConnect()
    }

    /// The service (re)started: renew the subscription.
    func serviceRestarted() {
        guard sink != nil else { return }
        teardown()
        attemptConnect()
    }

    // MARK: Connection

    private func teardown() {
        generation &+= 1
        retryWork?.cancel()
        retryWork = nil
        connecting = false
        connected = false
        if let client {
            self.client = nil
            connectQueue.async {
                try? client.disconnect()
            }
        }
    }

    private func scheduleRetry() {
        retryWork?.cancel()
        guard sink != nil else { return }
        let work = DispatchWorkItem { [weak self] in
            self?.retryWork = nil
            self?.attemptConnect()
        }
        retryWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    private func attemptConnect() {
        guard sink != nil, !connecting, !connected else { return }
        retryWork?.cancel()
        retryWork = nil
        guard isServiceActive() else {
            scheduleRetry()
            return
        }
        connecting = true
        let token = generation
        let options = LibboxCommandClientOptions()
        options.addCommand(LibboxCommandDNS)
        options.dnsIncludeAnswers = true
        options.statusInterval = Int64(NSEC_PER_SEC)
        guard let client = LibboxNewCommandClient(Handler(self, token: token), options) else {
            connecting = false
            scheduleRetry()
            return
        }
        self.client = client
        connectQueue.async { [weak self] in
            var failure: Error?
            do {
                try client.connect()
            } catch {
                failure = error
            }
            DispatchQueue.main.async {
                guard let self, token == self.generation else {
                    if failure == nil {
                        try? client.disconnect()
                    }
                    return
                }
                self.connecting = false
                if failure != nil {
                    self.connected = false
                    try? client.disconnect()
                    self.client = nil
                    self.scheduleRetry()
                }
            }
        }
    }

    fileprivate func handle(token: UInt64, _ block: @escaping (DnsQueryStreamHandler) -> Void) {
        DispatchQueue.main.async { [weak self] in
            guard let self, token == self.generation, self.sink != nil else { return }
            block(self)
        }
    }

    fileprivate func onConnected() {
        connected = true
    }

    fileprivate func onDisconnected() {
        connected = false
        connecting = false
        let client = client
        self.client = nil
        generation &+= 1
        if let client {
            connectQueue.async {
                try? client.disconnect()
            }
        }
        scheduleRetry()
    }

    fileprivate func send(_ query: [String: Any]) {
        sink?(query)
    }
}

/// Receives libbox callbacks on Go threads and forwards them to the main
/// thread. The query is converted before hopping threads because libbox
/// iterators must not be shared.
private final class Handler: CoreCommandClientHandler, LibboxCommandClientHandlerProtocol {
    private weak var owner: DnsQueryStreamHandler?
    private let token: UInt64

    init(_ owner: DnsQueryStreamHandler, token: UInt64) {
        self.owner = owner
        self.token = token
        super.init()
        onDnsQuery = { [weak self] query in
            guard let self, let query else { return }
            let payload = query.toMap()
            self.dispatch { $0.send(payload) }
        }
    }

    private func dispatch(_ block: @escaping (DnsQueryStreamHandler) -> Void) {
        owner?.handle(token: token, block)
    }

    func connected() {
        dispatch { $0.onConnected() }
    }

    func disconnected(_: String?) {
        dispatch { $0.onDisconnected() }
    }

    // The other command client callbacks are not used by this stream.
    func clearLogs() {}

    func setDefaultLogLevel(_ level: Int32) {}

    func writeLogs(_ messageList: LibboxLogIteratorProtocol?) {}

    func writeStatus(_ message: LibboxStatusMessage?) {}

    func writeGroups(_ message: LibboxOutboundGroupIteratorProtocol?) {}

    func writeOutbounds(_ message: LibboxOutboundGroupItemIteratorProtocol?) {}

    func initializeClashMode(_ modeList: LibboxStringIteratorProtocol?, currentMode: String?) {}

    func updateClashMode(_ newMode: String?) {}

    func write(_ events: LibboxConnectionEvents?) {}
}

private extension LibboxDnsQuery {
    /// The `SingBoxDnsQuery` map of `doc/platform_channel.md`.
    func toMap() -> [String: Any] {
        var answerList: [[String: Any]] = []
        if let iterator = answers() {
            while iterator.hasNext() {
                if let answer = iterator.next() {
                    answerList.append([
                        "name": answer.name,
                        "type": answer.type,
                        "rData": answer.rData,
                        "ttl": answer.ttl,
                    ])
                }
            }
        }
        var process: [String: Any]?
        if let info = processInfo {
            process = [
                "processId": info.processID,
                "userId": info.userID,
                "userName": info.userName,
                "processPath": info.processPath,
            ]
        }
        return [
            "domain": domain,
            "queryType": queryType,
            "rcode": rcode,
            "ttl": ttl,
            "source": source,
            "failed": failed,
            "error": error,
            "dnsServer": dnsServer,
            "dnsServerType": dnsServerType,
            "fanned": fanned,
            "survival": survival,
            "process": process as Any,
            "answers": answerList,
        ]
    }
}
