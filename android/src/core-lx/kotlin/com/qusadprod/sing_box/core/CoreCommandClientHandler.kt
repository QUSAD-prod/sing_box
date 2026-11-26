package com.qusadprod.sing_box.core

import io.nekohasekai.libbox.CommandClientHandler
import io.nekohasekai.libbox.DnsQuery

/**
 * The [CommandClientHandler] members that only the sing-box-lx libbox has
 * (see `src/core-standard` for the standard core). DNS-query events of the
 * multiplexed CommandDNS subscription are converted to maps and handed to
 * the [CommandSession] `onDnsQuery` hook.
 */
internal abstract class CoreCommandClientHandler(
    private val onDnsQuery: (Map<String, Any?>?) -> Unit,
) : CommandClientHandler {
    override fun writeDNSQuery(query: DnsQuery?) {
        if (query == null) return
        onDnsQuery(
            mapOf(
                "domain" to query.domain,
                "queryType" to query.queryType,
                "rcode" to query.rcode,
                "ttl" to query.ttl,
                "source" to query.source,
                "failed" to query.failed,
                "error" to query.error,
                "dnsServer" to query.dnsServer,
                "dnsServerType" to query.dnsServerType,
                "fanned" to query.fanned,
                "survival" to query.survival,
                "process" to query.processInfo?.let {
                    mapOf(
                        "processId" to it.processID,
                        "userId" to it.userID,
                        "userName" to it.userName,
                        "processPath" to it.processPath,
                    )
                },
                "answers" to buildList {
                    val iterator = query.answers()
                    while (iterator.hasNext()) {
                        iterator.next()?.let { answer ->
                            add(
                                mapOf(
                                    "name" to answer.name,
                                    "type" to answer.type,
                                    "rData" to answer.rData,
                                    "ttl" to answer.ttl,
                                ),
                            )
                        }
                    }
                },
            ),
        )
    }
}
