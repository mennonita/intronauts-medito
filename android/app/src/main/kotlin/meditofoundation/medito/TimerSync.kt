package meditofoundation.medito

/**
 * Cuentas del inicio sincronizado de «Meditar juntos». El ancla es el instante de
 * `SystemClock.elapsedRealtime()` en el que debe sonar la campana de inicio; la
 * hora del teléfono nunca participa. Las mismas cuentas viven en Dart
 * (`lib/models/social/live/timer_sync.dart`) para iOS.
 */
internal object TimerSync {
    /** Con menos tiempo de práctica que esto por delante, la sesión ya no empieza. */
    const val MIN_PLANNED_MS = 60_000L

    /** Las correcciones sólo se permiten antes de `prepMs − 1500`. */
    const val DRIFT_WINDOW_MS = 1_500L

    /** Desfase que amerita corregir. */
    const val DRIFT_TOLERANCE_MS = 250L

    /** Tope de correcciones por sesión. */
    const val MAX_CORRECTIONS = 3

    /** Posición del audio que toca en [nowElapsedMs]; nunca negativa. */
    fun position(prepMs: Long, anchorElapsedMs: Long, nowElapsedMs: Long): Long =
        (prepMs - (anchorElapsedMs - nowElapsedMs)).coerceAtLeast(0L)

    /** Quedan menos de 60 s de práctica: no se empieza. */
    fun expired(positionMs: Long, prepMs: Long, plannedMs: Long): Boolean =
        positionMs > prepMs + plannedMs - MIN_PLANNED_MS

    /** A dónde saltar para corregir un desfase, o null si no toca. */
    fun correction(positionMs: Long, targetMs: Long, prepMs: Long, corrections: Int): Long? {
        if (corrections >= MAX_CORRECTIONS) return null
        val limit = prepMs - DRIFT_WINDOW_MS
        if (positionMs >= limit || targetMs >= limit) return null
        if (kotlin.math.abs(positionMs - targetMs) <= DRIFT_TOLERANCE_MS) return null
        return targetMs
    }
}

/**
 * Sincronización de UNA corrida. [clock] es `SystemClock.elapsedRealtime()`.
 * Todo corre en el hilo principal.
 */
internal class TimerSyncRun(
    private val anchorElapsedMs: Long,
    private val prepMs: Long,
    private val plannedMs: Long,
    private val clock: () -> Long
) {
    sealed interface Start {
        /** El reloj salta a [positionMs] y arranca. */
        data class Seek(val positionMs: Long) : Start

        /** Ya no alcanza: no se toca el reloj. */
        object Expired : Start

        /** Reanudación: se sigue donde estaba, sin acomodar. */
        object Resume : Start
    }

    private var aligned = false
    private var settled = false
    private var corrections = 0

    /**
     * Se llama justo antes de `play()`. Sólo la primera vez de la corrida acomoda
     * el audio; después (pausa, interrupción, foco) ya no se vuelve a sincronizar.
     */
    fun onPlay(): Start {
        if (aligned) {
            settled = true
            return Start.Resume
        }
        aligned = true
        val position = TimerSync.position(prepMs, anchorElapsedMs, clock())
        if (TimerSync.expired(position, prepMs, plannedMs)) {
            settled = true
            return Start.Expired
        }
        return Start.Seek(position)
    }

    /** Una pausa después del inicio termina las correcciones. */
    fun onPause() {
        if (aligned) settled = true
    }

    /**
     * Revisión de cada vuelta del reloj. Devuelve a dónde saltar, o null. Sólo
     * corrige durante la preparación, hasta 3 veces y con más de 250 ms de error.
     */
    fun correction(positionMs: Long, playing: Boolean): Long? {
        if (!aligned || settled || !playing) return null
        if (positionMs >= prepMs - TimerSync.DRIFT_WINDOW_MS) {
            settled = true
            return null
        }
        val target = TimerSync.position(prepMs, anchorElapsedMs, clock())
        val to = TimerSync.correction(positionMs, target, prepMs, corrections) ?: return null
        corrections++
        return to
    }
}

/**
 * Vencimiento de un inicio sincronizado: la sesión nunca sonó. Los pasos van en
 * este orden y todos corren aunque el descarte del registro falle; en ese caso
 * la sesión queda marcada y la recuperación la ignora.
 */
internal class TimerSyncExpiry(private val store: TimerRunStore, private val native: Native) {
    interface Native {
        /** Invalida el intento, cancela el arranque pendiente y apaga las campanas. */
        fun cancelStart()
        fun stopPlayers()

        /** Respaldo, estado y «No molestar» de la sesión. */
        fun endRun(runId: String)
        fun finishStop()

        /** Avisa a Flutter, una sola vez. */
        fun notifyExpired(seed: Long, runId: String)
    }

    /** Devuelve si el descarte quedó confirmado en disco. */
    fun expire(seed: Long, runId: String, generation: Long): Boolean {
        val discarded = store.discard(runId, generation, rememberOnFailure = true)
        native.cancelStart()
        native.stopPlayers()
        native.endRun(runId)
        native.finishStop()
        native.notifyExpired(seed, runId)
        return discarded
    }
}
