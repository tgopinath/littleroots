package com.baniantree.littleroots

import android.content.Context
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.speech.tts.Voice
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/**
 * The device's own voice. `speak` answers once: "done", "stopped", or "missing" when no voice for the language is installed.
 * Voices that need the network are never chosen, so what a child hears is not sent anywhere.
 */
class Speech(private val context: Context, messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "littleroots/speech").also { it.setMethodCallHandler(this) }
    private val main = Handler(Looper.getMainLooper())
    private var tts: TextToSpeech? = null
    private var ready = false
    private var afterStart: (() -> Unit)? = null
    private var open: Pair<String, MethodChannel.Result>? = null
    private var count = 0

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "speak" -> speak(call, result)
            "stop" -> {
                afterStart = null
                tts?.stop()
                finish("stopped")
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun speak(call: MethodCall, result: MethodChannel.Result) {
        finish("stopped")
        val id = "u${++count}"
        open = id to result
        val work = { start(id, call) }
        if (ready) return work()
        afterStart = work
        if (tts == null) {
            tts = TextToSpeech(context) { status ->
                main.post {
                    val next = afterStart
                    afterStart = null
                    if (status == TextToSpeech.SUCCESS) {
                        ready = true
                        tts?.setOnUtteranceProgressListener(listener)
                        next?.invoke()
                    } else {
                        tts?.shutdown()
                        tts = null
                        finish("missing")
                    }
                }
            }
        }
    }

    private fun start(id: String, call: MethodCall) {
        val engine = tts ?: return finish("missing", id)
        val voice = voiceFor(engine, Locale.forLanguageTag(call.argument<String>("lang") ?: "en-IN")) ?: return finish("missing", id)
        engine.voice = voice
        engine.setSpeechRate((call.argument<Double>("rate") ?: 1.0).toFloat())
        val extra = Bundle().apply { putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, (call.argument<Double>("volume") ?: 1.0).toFloat()) }
        if (engine.speak(call.argument<String>("text") ?: "", TextToSpeech.QUEUE_FLUSH, extra, id) != TextToSpeech.SUCCESS) finish("missing", id)
    }

    private fun voiceFor(engine: TextToSpeech, want: Locale): Voice? {
        val here = runCatching { engine.voices }.getOrNull().orEmpty().filter {
            it.locale.language == want.language && !it.isNetworkConnectionRequired && TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED !in it.features.orEmpty()
        }
        return here.sortedWith(compareByDescending<Voice> { it.locale.country == want.country }.thenByDescending { it.quality }.thenBy { it.name }).firstOrNull()
    }

    private val listener = object : UtteranceProgressListener() {
        override fun onStart(id: String?) = Unit
        override fun onDone(id: String?) { main.post { finish("done", id) } }
        override fun onStop(id: String?, interrupted: Boolean) { main.post { finish("stopped", id) } }

        @Deprecated("Deprecated in Java")
        override fun onError(id: String?) { main.post { finish("stopped", id) } }
        override fun onError(id: String?, code: Int) { main.post { finish("stopped", id) } }
    }

    /** Answers the open call, once. A late event for an earlier sentence is ignored. */
    private fun finish(how: String, id: String? = open?.first) {
        val (current, result) = open ?: return
        if (current != id) return
        open = null
        result.success(how)
    }

    fun close() {
        channel.setMethodCallHandler(null)
        afterStart = null
        tts?.shutdown()
        tts = null
    }
}
