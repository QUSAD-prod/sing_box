package com.qusadprod.sing_box.plugin

import io.nekohasekai.libbox.CommandClient

/**
 * `getPool` / `getRules` of the sing-box-lx command client (see
 * `src/core-standard` for the standard core, which has none).
 */
internal object CoreCommandExtra {
    fun getPool(client: CommandClient, groupTag: String): List<Map<String, Any?>> {
        val iterator = client.getPool(groupTag)
        return buildList {
            while (iterator.hasNext()) {
                iterator.next()?.let { slot ->
                    add(
                        mapOf(
                            "slot" to slot.slot,
                            "tag" to slot.tag,
                            "delay" to slot.delay,
                        ),
                    )
                }
            }
        }
    }

    fun getRules(client: CommandClient): List<Map<String, Any?>> {
        val iterator = client.getRules()
        return buildList {
            while (iterator.hasNext()) {
                iterator.next()?.let { rule ->
                    add(
                        mapOf(
                            "type" to rule.type,
                            "payload" to rule.payload,
                            "action" to rule.action,
                            "isDNS" to rule.isDNS,
                        ),
                    )
                }
            }
        }
    }
}
