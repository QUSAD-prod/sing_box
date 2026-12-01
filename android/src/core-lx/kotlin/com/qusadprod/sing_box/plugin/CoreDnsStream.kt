package com.qusadprod.sing_box.plugin

import com.qusadprod.sing_box.core.CommandSession
import com.qusadprod.sing_box.core.DnsQuerySession
import io.flutter.plugin.common.EventChannel
import kotlinx.coroutines.CoroutineScope

/**
 * The `sing_box/dns_queries` stream handler: DNS resolutions of the running
 * core through the `CommandDNS` subscription (sing-box-lx).
 */
internal fun createDnsQueryStreamHandler(scope: CoroutineScope): EventChannel.StreamHandler =
    object : CommandStreamHandler(scope) {
        override fun createSession(): CommandSession = DnsQuerySession { sink.success(it) }
    }
