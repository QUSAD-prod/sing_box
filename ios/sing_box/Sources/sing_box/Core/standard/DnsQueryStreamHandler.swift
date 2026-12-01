import Flutter
import Foundation

/// Stub of the `sing_box/dns_queries` stream handler for the standard core:
/// the `CommandDNS` subscription exists only in the sing-box-lx libbox (see
/// `Core/lx`). The Dart layer refuses the stream earlier anyway.
final class DnsQueryStreamHandler: NSObject, FlutterStreamHandler {
    init(isServiceActive _: @escaping () -> Bool) {}

    func onListen(withArguments _: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        events(
            FlutterError(
                code: "UNSUPPORTED",
                message: "requires the sing-box-lx core",
                details: nil
            )
        )
        return nil
    }

    func onCancel(withArguments _: Any?) -> FlutterError? {
        nil
    }

    func serviceStateChanged() {}

    func serviceRestarted() {}
}
