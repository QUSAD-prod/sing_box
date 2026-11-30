package com.qusadprod.sing_box.core

import android.app.Application
import android.os.Looper
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import java.util.concurrent.CopyOnWriteArrayList
import kotlin.test.assertEquals
import kotlin.test.assertNull

@RunWith(RobolectricTestRunner::class)
class ServiceStateTest {
    @Test
    fun updatesRunThroughTheStateMachineAndDispatchOnTheMainThread() {
        val seen = CopyOnWriteArrayList<ServiceSnapshot>()
        ServiceState.addListener { seen.add(it) }
        try {
            ServiceState.update { it.copy(status = ServiceStatus.Starting) }
            ServiceState.update { it.copy(status = ServiceStatus.Started, startedAt = 42L) }
            shadowOf(Looper.getMainLooper()).idle()

            assertEquals(ServiceStatus.Started, ServiceState.status)
            assertEquals(42L, ServiceState.current.startedAt)
            assertEquals(
                listOf(ServiceStatus.Starting, ServiceStatus.Started),
                seen.map { it.status },
            )
        } finally {
            ServiceState.update { it.copy(status = ServiceStatus.Stopped, startedAt = null) }
            shadowOf(Looper.getMainLooper()).idle()
        }
    }

    @Test
    fun aFailedUpdateCarriesTheErrorAndTheNextStartClearsIt() {
        ServiceState.update { it.copy(status = ServiceStatus.Starting) }
        ServiceState.update {
            it.copy(status = ServiceStatus.Stopped, startedAt = null, error = "boom")
        }
        assertEquals("boom", ServiceState.current.error)

        ServiceState.update {
            it.copy(status = ServiceStatus.Started, startedAt = 7L, error = null)
        }
        assertNull(ServiceState.current.error)
        assertEquals(7L, ServiceState.current.startedAt)

        ServiceState.update { it.copy(status = ServiceStatus.Stopped, startedAt = null) }
        shadowOf(Looper.getMainLooper()).idle()
    }

    @Test
    fun anUpdateThatChangesNothingIsNotDispatched() {
        var dispatched = 0
        val listener = ServiceState.Listener { dispatched++ }
        ServiceState.addListener(listener)
        try {
            val snapshot = ServiceState.current
            ServiceState.update { it.copy(status = snapshot.status) }
            shadowOf(Looper.getMainLooper()).idle()
            assertEquals(0, dispatched)
        } finally {
            ServiceState.removeListener(listener)
        }
    }
}

@RunWith(RobolectricTestRunner::class)
class SettingsTest {
    private fun application(): Application = RuntimeEnvironment.getApplication()

    @Test
    fun theLastConfigRoundTripsThroughTheWorkingDirectory() {
        val context = application()
        assertNull(Paths.readLastConfig(context))
        Paths.writeLastConfig(context, "{\"outbounds\":[]}")
        assertEquals("{\"outbounds\":[]}", Paths.readLastConfig(context))
        // An empty file reads as absent.
        Paths.writeLastConfig(context, " ")
        assertNull(Paths.readLastConfig(context))
    }

    @Test
    fun keyValueStorageRoundTrips() {
        val context = application()
        val storage = KeyValueStorage(context)
        assertNull(storage.read("k"))
        storage.write("k", "v")
        assertEquals("v", storage.read("k"))
        storage.write("k", null)
        assertNull(storage.read("k"))
    }
}

class NotificationOptionsTest {
    @org.junit.jupiter.api.Test
    fun parsesTheAndroidMapTolerantly() {
        val defaults = NotificationOptions.fromMap(null)
        assertEquals(NotificationOptions(), defaults)

        val parsed = NotificationOptions.fromMap(
            mapOf(
                "notificationTitle" to "My VPN",
                "notificationIcon" to "ic_vpn",
                "showTrafficInNotification" to false,
                "stopActionTitle" to "Turn off",
                "unknownKey" to 42,
                "notificationChannelId" to " ",
            ),
        )
        assertEquals("My VPN", parsed.title)
        assertEquals("ic_vpn", parsed.icon)
        assertEquals(false, parsed.showTraffic)
        assertEquals("Turn off", parsed.stopActionTitle)
        assertEquals(NotificationOptions.DEFAULT_CHANNEL_ID, parsed.channelId)
    }
}
