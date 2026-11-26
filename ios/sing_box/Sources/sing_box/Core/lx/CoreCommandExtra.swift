import Foundation
import Libbox

/// `getPool` / `getRules` of the sing-box-lx command client (see
/// `Core/standard` for the standard core, which has none).
enum CoreCommandExtra {
    static func getPool(client: LibboxCommandClient, groupTag: String) throws -> [[String: Any]] {
        guard let iterator = try client.getPool(groupTag) else { return [] }
        var result: [[String: Any]] = []
        while iterator.hasNext() {
            if let slot = iterator.next() {
                result.append([
                    "slot": slot.slot,
                    "tag": slot.tag,
                    "delay": slot.delay,
                ])
            }
        }
        return result
    }

    static func getRules(client: LibboxCommandClient) throws -> [[String: Any]] {
        guard let iterator = try client.getRules() else { return [] }
        var result: [[String: Any]] = []
        while iterator.hasNext() {
            if let rule = iterator.next() {
                result.append([
                    "type": rule.type,
                    "payload": rule.payload,
                    "action": rule.action,
                    "isDNS": rule.isDNS,
                ])
            }
        }
        return result
    }
}
