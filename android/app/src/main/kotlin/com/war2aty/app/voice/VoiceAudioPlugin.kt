package com.war2aty.app.voice

import android.content.Context
import android.media.AudioManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.nio.ByteBuffer

/**
 * Bridges [PcmPlayer] to Dart over two channels (F37-T13).
 *
 * A control [MethodChannel] (`com.war2aty.app/voice_audio`) carries open /
 * pause / resume / setSpeed / stop / getPosition.
 * A binary channel (`com.war2aty.app/voice_audio_pcm`) carries the raw PCM on a
 * background task queue so that [PcmPlayer.write]'s blocking call does not
 * stall the UI thread.
 */
class VoiceAudioPlugin(engine: FlutterEngine, context: Context) {

    companion object {
        const val CONTROL_CHANNEL = "com.war2aty.app/voice_audio"
        const val PCM_CHANNEL = "com.war2aty.app/voice_audio_pcm"
    }

    private val audioManager =
        context.getSystemService(Context.AUDIO_SERVICE) as AudioManager

    private val player = PcmPlayer(audioManager) {
        // Audio focus lost **permanently** — `PcmPlayer` has already paused
        // the track and will not resume it, by design: a read does not start
        // speaking again by itself once something else has taken the speaker
        // for good.
        //
        // Nothing is forwarded to Dart. There is no focus handling on that
        // side at all, and the position stream simply stops advancing, which
        // is what the ladder's drain already treats as the end of the audio.
        // Transient losses and ducks never reach here — the player handles
        // both itself (F37-T21's device pass).
    }

    private val messenger = engine.dartExecutor.binaryMessenger
    private val controlChannel = MethodChannel(messenger, CONTROL_CHANNEL)

    init {
        controlChannel.setMethodCallHandler(::handleMethod)

        val taskQueue = messenger.makeBackgroundTaskQueue()
        messenger.setMessageHandler(PCM_CHANNEL, { message, reply ->
            if (message != null) {
                val bytes = ByteArray(message.remaining())
                message.get(bytes)
                if (player.isActive) player.write(bytes)
            }
            reply.reply(null)
        }, taskQueue)
    }

    private fun handleMethod(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "open" -> {
                val sr = call.argument<Int>("sampleRate")!!
                val ch = call.argument<Int>("channels")!!
                val bits = call.argument<Int>("bitsPerSample")!!
                result.success(player.open(sr, ch, bits))
            }

            "pause" -> {
                player.pause()
                result.success(null)
            }

            "resume" -> {
                player.resume()
                result.success(null)
            }

            "setSpeed" -> {
                player.setSpeed(call.argument<Double>("speed")!!.toFloat())
                result.success(null)
            }

            "stop" -> result.success(player.stop())

            "getPosition" -> result.success(player.playedPositionUs())

            else -> result.notImplemented()
        }
    }
}
