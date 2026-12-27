package com.war2aty.app.share

import android.app.Activity
import android.content.Intent
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Callable
import java.util.concurrent.Executors
import java.util.concurrent.Future

class SharedImagePlugin(engine: FlutterEngine, private val activity: Activity) {

    private val channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
    private val images = SharedImageFile(activity.applicationContext)
    private val disk = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var waiting: Future<File>? = null

    init {
        disk.execute(images::deleteAll)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "isWaiting" -> result.success(waiting != null)
                "take" -> take(result)
                "returnToSender" -> result.success(activity.moveTaskToBack(true))
                else -> result.notImplemented()
            }
        }
    }

    fun receiveAtLaunch(intent: Intent) {
        if (isNewShare(intent)) copy(intent)
    }

    fun receiveWhileOpen(intent: Intent) {
        if (!isNewShare(intent)) return
        copy(intent)
        channel.invokeMethod("arrived", null)
    }

    private fun copy(intent: Intent) {
        waiting?.let(::discard)
        val uri = intent.clipData?.getItemAt(0)?.uri
        waiting = disk.submit(Callable { images.copyFrom(uri) })
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        disk.shutdown()
    }

    private fun isNewShare(intent: Intent): Boolean =
        intent.getBooleanExtra(ShareReceiverActivity.EXTRA_IS_SHARED_IMAGE, false) &&
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0

    private fun discard(image: Future<File>) {
        disk.execute { runCatching { image.get().delete() } }
    }

    private fun take(result: MethodChannel.Result) {
        val image = waiting ?: return result.success(null)
        waiting = null
        disk.execute {
            val copied = runCatching { image.get().path }
            main.post {
                copied.fold(
                    { path -> result.success(path) },
                    { result.error("UNREADABLE_IMAGE", null, null) }
                )
            }
        }
    }

    private companion object {
        const val CHANNEL = "com.war2aty.app/shared_image"
    }
}
