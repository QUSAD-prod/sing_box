package com.qusadprod.sing_box.plugin

import io.flutter.plugin.common.EventChannel
import kotlinx.coroutines.CoroutineScope

/**
 * The `sing_box/dns_queries` stream handler. Only the sing-box-lx core has
 * the `CommandDNS` subscription; the standard core reports it as
 * unsupported (the Dart layer refuses earlier anyway).
 */
internal fun createDnsQueryStreamHandler(scope: CoroutineScope): EventChannel.StreamHandler =
    object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
            events.error("UNSUPPORTED", "requires the sing-box-lx core", null)
        }

        override fun onCancel(arguments: Any?) {}
    }
