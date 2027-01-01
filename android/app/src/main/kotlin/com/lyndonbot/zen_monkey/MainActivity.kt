package com.lyndonbot.zen_monkey

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Hosts the local-only T6 interaction-sound channel.
 *
 * All nine WAVs are bundled Flutter assets and loaded into SoundPool; there is
 * no network, no audio permission, and no autoplay. Silent mode and a zero
 * media volume suppress playback, and playback uses the media stream so the
 * device's media volume and app gain both apply.
 */
class MainActivity : FlutterActivity() {
    private lateinit var soundPool: SoundPool
    private lateinit var audioManager: AudioManager
    private lateinit var channel: MethodChannel
    private val mainHandler = Handler(Looper.getMainLooper())
    private val sampleIds = mutableMapOf<String, Int>()
    private val loadedSamples = mutableSetOf<Int>()
    private val pendingOneShots = ArrayDeque<SoundRequest>()
    private var pendingLoop: SoundRequest? = null
    private var loopStreamId = 0
    private var disposed = false

    private data class SoundRequest(
        val name: String,
        val gain: Float,
        val loop: Boolean = false,
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        soundPool = SoundPool.Builder()
            .setMaxStreams(8)
            .setAudioAttributes(attributes)
            .build()
        soundPool.setOnLoadCompleteListener { _, sampleId, status ->
            // SoundPool callbacks arrive off the UI thread; marshal all state
            // changes and playback back onto the main thread.
            mainHandler.post {
                if (status == 0) {
                    loadedSamples.add(sampleId)
                    drainPending()
                }
            }
        }
        loadKnownSounds()

        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "zen_monkey/interaction_sound",
        )
        channel.setMethodCallHandler { call, result ->
            if (disposed) {
                result.success(false)
                return@setMethodCallHandler
            }
            when (call.method) {
                "canPlay" -> result.success(canPlayNow())
                "play" -> {
                    val name = call.argument<String>("name")
                    val gain = call.argument<Double>("gain")?.toFloat()
                        ?: 0f
                    if (name.isNullOrBlank()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val accepted = requestOneShot(name, gain.coerceIn(0f, 1f))
                    result.success(accepted)
                }
                "startLoop" -> {
                    val name = call.argument<String>("name")
                    val gain = call.argument<Double>("gain")?.toFloat()
                        ?: 0f
                    if (name.isNullOrBlank()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val accepted = requestLoop(name, gain.coerceIn(0f, 1f))
                    result.success(accepted)
                }
                "stopLoop" -> {
                    stopLoopNow()
                    result.success(true)
                }
                "dispose" -> {
                    releaseResources()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun loadKnownSounds() {
        for (name in SOUND_NAMES) {
            ensureLoaded(name)
        }
    }

    private fun ensureLoaded(name: String): Int? {
        sampleIds[name]?.let { return it }
        return try {
            assets.openFd("flutter_assets/assets/sound/$name").use { descriptor ->
                val id = soundPool.load(descriptor, 1)
                sampleIds[name] = id
                id
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun isLoaded(name: String): Boolean {
        val id = sampleIds[name] ?: return false
        return loadedSamples.contains(id)
    }

    private fun canPlayNow(): Boolean {
        if (disposed) return false
        if (audioManager.ringerMode == AudioManager.RINGER_MODE_SILENT) {
            return false
        }
        return audioManager.getStreamVolume(AudioManager.STREAM_MUSIC) > 0
    }

    private fun requestOneShot(name: String, gain: Float): Boolean {
        if (!canPlayNow()) return false
        if (isLoaded(name)) {
            playOneShotNow(SoundRequest(name, gain))
            return true
        }
        ensureLoaded(name)
        // Keep only a small backlog so a burst of presses cannot grow
        // unbounded before the SoundPool load callback arrives.
        if (pendingOneShots.size >= MAX_PENDING) {
            pendingOneShots.removeFirst()
        }
        pendingOneShots.addLast(SoundRequest(name, gain))
        return true
    }

    private fun requestLoop(name: String, gain: Float): Boolean {
        stopLoopNow()
        if (!canPlayNow()) return false
        val request = SoundRequest(name, gain, loop = true)
        if (isLoaded(name)) {
            playLoopNow(request)
        } else {
            ensureLoaded(name)
            pendingLoop = request
        }
        return true
    }

    private fun playOneShotNow(request: SoundRequest) {
        if (!canPlayNow()) return
        val id = sampleIds[request.name] ?: return
        soundPool.play(id, request.gain, request.gain, 1, 0, 1f)
    }

    private fun playLoopNow(request: SoundRequest) {
        if (!canPlayNow()) return
        val id = sampleIds[request.name] ?: return
        stopLoopNow()
        loopStreamId = soundPool.play(id, request.gain, request.gain, 1, -1, 1f)
    }

    private fun stopLoopNow() {
        pendingLoop = null
        if (loopStreamId != 0) {
            soundPool.stop(loopStreamId)
            loopStreamId = 0
        }
    }

    private fun drainPending() {
        if (pendingOneShots.isNotEmpty()) {
            val queued = pendingOneShots.toList()
            pendingOneShots.clear()
            for (request in queued) {
                if (isLoaded(request.name)) {
                    playOneShotNow(request)
                } else {
                    pendingOneShots.addLast(request)
                }
            }
        }
        val loop = pendingLoop
        if (loop != null && isLoaded(loop.name)) {
            pendingLoop = null
            playLoopNow(loop)
        }
    }

    private fun releaseResources() {
        disposed = true
        pendingOneShots.clear()
        stopLoopNow()
        soundPool.release()
        sampleIds.clear()
        loadedSamples.clear()
        channel.setMethodCallHandler(null)
    }

    override fun onDestroy() {
        if (!disposed) {
            releaseResources()
        }
        super.onDestroy()
    }

    private companion object {
        const val MAX_PENDING = 8

        val SOUND_NAMES = listOf(
            "tap_soft.wav",
            "toggle_on.wav",
            "toggle_off.wav",
            "tab_swipe.wav",
            "card_open.wav",
            "data_add.wav",
            "chakra_reward.wav",
            "loading_pad.wav",
            "error_soft.wav",
        )
    }
}
