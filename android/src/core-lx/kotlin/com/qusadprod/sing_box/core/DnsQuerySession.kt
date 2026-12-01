package com.qusadprod.sing_box.core

import io.nekohasekai.libbox.CommandClientOptions
import io.nekohasekai.libbox.Libbox

/**
 * The `CommandDNS` subscription: DNS resolutions of the running core. Only
 * the sing-box-lx libbox has the command (this file lives in `src/core-lx`);
 * include the answer resource records in every event.
 */
internal class DnsQuerySession(
    private val sink: (Map<String, Any?>) -> Unit,
) : CommandSession(Libbox.CommandDNS) {
    override fun configureOptions(options: CommandClientOptions) {
        options.dnsIncludeAnswers = true
    }

    override fun onDnsQuery(query: Map<String, Any?>?) {
        if (query != null) sink(query)
    }
}
