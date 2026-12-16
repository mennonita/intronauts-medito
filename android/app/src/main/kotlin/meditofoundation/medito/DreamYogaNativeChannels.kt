package meditofoundation.medito

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.lang.ref.WeakReference

/**
 * Native MethodChannels for Dream Yoga:
 * 1) `com.intronauts/dream_yoga_storage`: stores local-only voice memos under `noBackupFilesDir`.
 * 2) `com.intronauts/dream_yoga_voice`: strictly on-device-only speech recognition on Android API 31+
 *    via `SpeechRecognizer.createOnDeviceSpeechRecognizer` (NEVER `createSpeechRecognizer` or
 *    `EXTRA_PREFER_OFFLINE`).
 */
internal object DreamYogaNativeChannels {
    private const val STORAGE_CHANNEL = "com.intronauts/dream_yoga_storage"
    private const val VOICE_CHANNEL = "com.intronauts/dream_yoga_voice"
    const val RECORD_AUDIO_REQUEST_CODE = 7401

    private data class PendingDictationRequest(
        val token: Long,
        val locale: String?,
        val result: MethodChannel.Result,
    )

    private var voiceChannel: MethodChannel? = null
    private var activityRef: WeakReference<Activity>? = null
    private var appContextRef: Context? = null
    private var recognizer: SpeechRecognizer? = null
    private var isStopping: Boolean = false
    private var requestToken: Long = 0
    private var pendingRequest: PendingDictationRequest? = null

    fun register(messenger: BinaryMessenger, activity: Activity) {
        val appContext = activity.applicationContext
        activityRef = WeakReference(activity)
        appContextRef = appContext

        MethodChannel(messenger, STORAGE_CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "getNoBackupAudioDir" -> {
                        val dir = File(appContext.noBackupFilesDir, "dream_yoga_audio")
                        if (!dir.exists() && !dir.mkdirs()) {
                            result.error(
                                "storage_error",
                                "No se pudo crear el directorio local sin respaldo.",
                                null,
                            )
                            return@setMethodCallHandler
                        }
                        result.success(dir.absolutePath)
                    }
                    "excludePathFromBackup" -> {
                        // Files under `noBackupFilesDir` are excluded from Android Auto Backup by OS contract.
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.error("storage_error", error.message, null)
            }
        }

        val voice = MethodChannel(messenger, VOICE_CHANNEL)
        voiceChannel = voice
        voice.setMethodCallHandler { call, result ->
            activity.runOnUiThread {
                handleVoiceCall(appContext, call, result)
            }
        }
    }

    fun dispose(activity: Activity? = null) {
        val cleanup = {
            cancelPendingRequest()
            stopRecognizer(emitDone = false, invalidatePending = true)
            voiceChannel = null
            activityRef = null
            appContextRef = null
        }
        if (activity != null) {
            activity.runOnUiThread(cleanup)
        } else {
            cleanup()
        }
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != RECORD_AUDIO_REQUEST_CODE) {
            return false
        }
        val pending = pendingRequest ?: return true
        pendingRequest = null
        if (pending.token != requestToken) {
            pending.result.error(
                "cancelled",
                "La solicitud de dictado fue cancelada.",
                null,
            )
            return true
        }
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        if (!granted) {
            pending.result.error(
                "permission_denied",
                "Se requiere permiso de micrófono para dictar.",
                null,
            )
            return true
        }
        val context = appContextRef
        if (context == null) {
            pending.result.error(
                "on_device_unavailable",
                "El dictado sin conexión no está disponible en este dispositivo.",
                null,
            )
            return true
        }
        beginOnDeviceRecognizer(context, pending.locale, pending.token, pending.result)
        return true
    }

    private fun cancelPendingRequest() {
        val pending = pendingRequest
        pendingRequest = null
        if (pending != null) {
            try {
                pending.result.error(
                    "cancelled",
                    "La solicitud de dictado fue cancelada.",
                    null,
                )
            } catch (_: Exception) {}
        }
    }

    private fun isOnDeviceAvailable(context: Context): Boolean {
        return Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            SpeechRecognizer.isOnDeviceRecognitionAvailable(context)
    }

    private fun extractLocale(call: MethodCall): String? {
        val args = call.arguments
        if (args is String && args.trim().isNotEmpty()) {
            return args.trim()
        }
        val fromMap = call.argument<String>("locale")?.trim()
        return if (!fromMap.isNullOrEmpty()) fromMap else null
    }

    private fun handleVoiceCall(
        context: Context,
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        when (call.method) {
            "isOnDeviceSttAvailable" -> {
                result.success(isOnDeviceAvailable(context))
            }
            "startOnDeviceDictation" -> {
                startOnDeviceDictation(context, extractLocale(call), result)
            }
            "stopOnDeviceDictation" -> {
                stopRecognizer(emitDone = true, invalidatePending = true)
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    private fun startOnDeviceDictation(
        context: Context,
        locale: String?,
        result: MethodChannel.Result,
    ) {
        cancelPendingRequest()
        requestToken += 1
        val currentToken = requestToken

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            !SpeechRecognizer.isOnDeviceRecognitionAvailable(context)
        ) {
            result.error(
                "on_device_unavailable",
                "El dictado sin conexión no está disponible en este dispositivo.",
                null,
            )
            return
        }

        val hasMicPermission = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.RECORD_AUDIO,
        ) == PackageManager.PERMISSION_GRANTED
        if (!hasMicPermission) {
            val activity = activityRef?.get()
            if (activity == null || activity.isFinishing || activity.isDestroyed) {
                result.error(
                    "permission_denied",
                    "Se requiere permiso de micrófono para dictar.",
                    null,
                )
                return
            }
            pendingRequest = PendingDictationRequest(
                token = currentToken,
                locale = locale,
                result = result,
            )
            ActivityCompat.requestPermissions(
                activity,
                arrayOf(Manifest.permission.RECORD_AUDIO),
                RECORD_AUDIO_REQUEST_CODE,
            )
            return
        }

        beginOnDeviceRecognizer(context, locale, currentToken, result)
    }

    private fun beginOnDeviceRecognizer(
        context: Context,
        locale: String?,
        token: Long,
        result: MethodChannel.Result,
    ) {
        if (token != requestToken) {
            result.error(
                "cancelled",
                "La solicitud de dictado fue cancelada.",
                null,
            )
            return
        }

        stopRecognizer(emitDone = false, invalidatePending = false)
        isStopping = false

        try {
            // Strictly on-device recognizer only (Android 12+ API 31). Never use createSpeechRecognizer().
            val onDeviceRecognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(context)
            recognizer = onDeviceRecognizer
            onDeviceRecognizer.setRecognitionListener(
                object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) {}
                    override fun onBeginningOfSpeech() {}
                    override fun onRmsChanged(rmsdB: Float) {}
                    override fun onBufferReceived(buffer: ByteArray?) {}
                    override fun onEndOfSpeech() {}
                    override fun onEvent(eventType: Int, params: Bundle?) {}

                    override fun onPartialResults(partialResults: Bundle?) {
                        val matches = partialResults
                            ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val text = matches?.firstOrNull() ?: return
                        voiceChannel?.invokeMethod(
                            "onTranscript",
                            mapOf("text" to text, "isFinal" to false),
                        )
                    }

                    override fun onResults(results: Bundle?) {
                        val matches = results
                            ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val text = matches?.firstOrNull()
                        if (text != null) {
                            voiceChannel?.invokeMethod(
                                "onTranscript",
                                mapOf("text" to text, "isFinal" to true),
                            )
                        }
                        stopRecognizer(emitDone = true)
                    }

                    override fun onError(error: Int) {
                        if (!isStopping) {
                            val code = when (error) {
                                SpeechRecognizer.ERROR_LANGUAGE_NOT_SUPPORTED,
                                SpeechRecognizer.ERROR_LANGUAGE_UNAVAILABLE,
                                SpeechRecognizer.ERROR_CANNOT_CHECK_SUPPORT,
                                -> "on_device_unavailable"
                                SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "permission_denied"
                                else -> "recognition_error"
                            }
                            voiceChannel?.invokeMethod(
                                "onError",
                                mapOf("code" to code, "message" to "speech_error_$error"),
                            )
                        }
                        stopRecognizer(emitDone = true)
                    }
                },
            )

            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(
                    RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                    RecognizerIntent.LANGUAGE_MODEL_FREE_FORM,
                )
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                if (!locale.isNullOrEmpty()) {
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale)
                }
            }
            onDeviceRecognizer.startListening(intent)
            result.success(true)
        } catch (error: Exception) {
            stopRecognizer(emitDone = false)
            result.error(
                "on_device_unavailable",
                error.message ?: "El dictado sin conexión no está disponible en este dispositivo.",
                null,
            )
        }
    }

    private fun stopRecognizer(emitDone: Boolean, invalidatePending: Boolean = false) {
        if (invalidatePending) {
            requestToken += 1
            cancelPendingRequest()
        }
        val active = recognizer
        isStopping = true
        recognizer = null
        if (active != null) {
            try {
                active.stopListening()
            } catch (_: Exception) {}
            try {
                active.cancel()
            } catch (_: Exception) {}
            try {
                active.destroy()
            } catch (_: Exception) {}
            if (emitDone) {
                voiceChannel?.invokeMethod("onDone", null)
            }
        }
    }
}
