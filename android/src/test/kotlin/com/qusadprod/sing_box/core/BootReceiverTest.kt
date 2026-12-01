package com.qusadprod.sing_box.core

import android.app.Application
import android.content.Intent
import android.os.Looper
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import com.qusadprod.sing_box.service.BootReceiver

@RunWith(RobolectricTestRunner::class)
class BootReceiverTest {
    private fun application(): Application = RuntimeEnvironment.getApplication()

    private fun startedServiceOrNull(): Intent? =
        shadowOf(application()).nextStartedService

    @Test
    fun withoutTheSettingNothingStarts() {
        val app = application()
        ServiceSettings(app).startOnBoot = false
        Paths.writeLastConfig(app, "{}")
        app.sendBroadcast(Intent(Intent.ACTION_BOOT_COMPLETED))
        shadowOf(Looper.getMainLooper()).idle()
        assertNull(startedServiceOrNull())
    }

    @Test
    fun withoutALastConfigNothingStarts() {
        val app = application()
        ServiceSettings(app).startOnBoot = true
        val file = Paths.lastConfigFile(app)
        if (file.exists()) file.delete()
        app.sendBroadcast(Intent(Intent.ACTION_BOOT_COMPLETED))
        shadowOf(Looper.getMainLooper()).idle()
        assertNull(startedServiceOrNull())
    }

    @Test
    fun anAppUpdateWithoutARunningVpnDoesNotStart() {
        val app = application()
        val settings = ServiceSettings(app)
        settings.startOnBoot = true
        settings.wasRunning = false
        Paths.writeLastConfig(app, "{}")
        app.sendBroadcast(Intent(Intent.ACTION_MY_PACKAGE_REPLACED))
        shadowOf(Looper.getMainLooper()).idle()
        assertNull(startedServiceOrNull())
    }

    @Test
    fun withoutTheVpnPermissionNothingStarts() {
        // Robolectric cannot grant the VPN consent, so `VpnService.prepare`
        // does not return null: the receiver must skip.
        val app = application()
        ServiceSettings(app).startOnBoot = true
        Paths.writeLastConfig(app, "{}")
        app.sendBroadcast(Intent(Intent.ACTION_BOOT_COMPLETED))
        shadowOf(Looper.getMainLooper()).idle()
        assertNull(startedServiceOrNull())
    }
}
