package com.qusadprod.sing_box.plugin

import com.qusadprod.sing_box.core.SingBoxError
import io.nekohasekai.libbox.CommandClient

/**
 * `getPool` / `getRules` of the command client. The standard core has none
 * of these queries (see `src/core-lx` for the sing-box-lx implementation);
 * the Dart layer refuses them earlier.
 */
internal object CoreCommandExtra {
    fun getPool(client: CommandClient, groupTag: String): List<Map<String, Any?>> =
        throw SingBoxError(SingBoxError.UNSUPPORTED, "requires the sing-box-lx core")

    fun getRules(client: CommandClient): List<Map<String, Any?>> =
        throw SingBoxError(SingBoxError.UNSUPPORTED, "requires the sing-box-lx core")
}
