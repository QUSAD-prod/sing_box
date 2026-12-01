import Foundation
import Libbox

/// `getPool` / `getRules` need the sing-box-lx command client (see
/// `Core/lx`). The Dart layer refuses them earlier anyway.
enum CoreCommandExtra {
    static func getPool(client _: LibboxCommandClient, groupTag _: String) throws -> [[String: Any]] {
        throw PluginError.unsupported("requires the sing-box-lx core")
    }

    static func getRules(client _: LibboxCommandClient) throws -> [[String: Any]] {
        throw PluginError.unsupported("requires the sing-box-lx core")
    }
}
