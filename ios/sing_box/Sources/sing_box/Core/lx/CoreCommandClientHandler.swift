import Foundation
import Libbox

/// The `LibboxCommandClientHandlerProtocol` members that only the
/// sing-box-lx libbox has (see `Core/standard` for the standard core).
///
/// The core calls the Objective-C selector `writeDNSQuery:`; Swift renames
/// the protocol requirement to `write(_:)`, so subclasses cannot override it
/// by name. Instead the DNS query stream sets [onDnsQuery] and this class
/// forwards every event.
class CoreCommandClientHandler: NSObject {
    /// Set by the `sing_box/dns_queries` stream to receive the payloads;
    /// other handlers leave it `nil`.
    var onDnsQuery: ((LibboxDnsQuery?) -> Void)?

    @objc func writeDNSQuery(_ query: LibboxDnsQuery?) {
        onDnsQuery?(query)
    }
}
