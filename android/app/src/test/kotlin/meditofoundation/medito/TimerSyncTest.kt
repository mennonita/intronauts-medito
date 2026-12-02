package meditofoundation.medito

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class TimerSyncTest {
    private val prep = 30_000L
    private val planned = 20 * 60_000L

    private class FakeClock(var now: Long = 0L)

    private fun run(clock: FakeClock, anchor: Long, plannedMs: Long = planned) =
        TimerSyncRun(anchor, prep, plannedMs) { clock.now }

    // ---- Cuentas ----

    @Test fun positionCountsBackFromTheAnchor() {
        assertEquals(20_000L, TimerSync.position(prep, anchorElapsedMs = 110_000, nowElapsedMs = 100_000))
        assertEquals(prep, TimerSync.position(prep, 100_000, 100_000))
        // Llegar tarde: el audio entra ya avanzado.
        assertEquals(prep + 45_000, TimerSync.position(prep, 100_000, 145_000))
        // Ancla más lejos que la preparación: se empieza desde cero.
        assertEquals(0L, TimerSync.position(prep, 200_000, 100_000))
    }

    @Test fun theStartDelayDoesNotChangeWhereTheBellFalls() {
        // Con 0, 2 y 8 s de retraso en llegar al arranque, la campana de inicio
        // (posición == prep) siempre cae en el ancla.
        val anchor = 500_000L
        for (delay in listOf(0L, 2_000L, 8_000L)) {
            val startAt = anchor - 10_000 + delay
            val position = TimerSync.position(prep, anchor, startAt)
            assertEquals("retraso $delay", anchor, startAt + (prep - position))
        }
    }

    @Test fun aLateJoinerEndsWithTheGroup() {
        val anchor = 500_000L
        val startAt = anchor + 7 * 60_000L
        val position = TimerSync.position(prep, anchor, startAt)
        assertEquals(anchor + planned, startAt + (prep + planned - position))
        assertFalse(TimerSync.expired(position, prep, planned))
    }

    @Test fun expiresOnlyWithLessThanSixtySecondsLeft() {
        // Faltan 61 s: empieza. Faltan 59 s: ya no.
        assertFalse(TimerSync.expired(prep + planned - 61_000, prep, planned))
        assertFalse(TimerSync.expired(prep + planned - 60_000, prep, planned))
        assertTrue(TimerSync.expired(prep + planned - 59_000, prep, planned))
    }

    @Test fun correctionOnlyInsidePrepOver250msAndUpToThreeTimes() {
        assertNull(TimerSync.correction(20_000, 20_250, prep, 0))
        assertEquals(20_251L, TimerSync.correction(20_000, 20_251, prep, 0))
        assertEquals(19_000L, TimerSync.correction(20_000, 19_000, prep, 2))
        assertNull(TimerSync.correction(20_000, 21_000, prep, 3))
        // Desde prep − 1500 no se toca nada, ni la posición ni el destino.
        assertNull(TimerSync.correction(prep - 1_500, prep - 500, prep, 0))
        assertNull(TimerSync.correction(prep - 2_000, prep - 1_500, prep, 0))
        assertNull(TimerSync.correction(prep + 5_000, prep + 9_000, prep, 0))
    }

    // ---- Una corrida ----

    @Test fun theFirstPlaySeeksOnceAndAResumeNeverSeeksAgain() {
        val clock = FakeClock(100_000)
        val sync = run(clock, anchor = 108_000)
        assertEquals(22_000L, (sync.onPlay(1) as TimerSyncRun.Start.Seek).positionMs)
        assertEquals(TimerSyncRun.Start.Play, sync.onSeekDone())
        clock.now = 150_000
        assertEquals(TimerSyncRun.Start.Resume, sync.onPlay(1))
        assertEquals(TimerSyncRun.Start.Resume, sync.onPlay(1))
    }

    @Test fun theSameAnchorGivesTheSameBellInstantWhateverTheCallDelay() {
        // El ancla es un instante fijo: que `playAudio` llegue 1 s después no la mueve.
        for (delay in listOf(0L, 1_000L, 5_000L)) {
            val clock = FakeClock(100_000 + delay)
            val start = run(clock, anchor = 110_000).onPlay(1) as TimerSyncRun.Start.Seek
            assertEquals(110_000L, clock.now + (prep - start.positionMs))
        }
    }

    @Test fun aStartWith59SecondsLeftExpiresAndWith61Plays() {
        val anchor = 100_000L
        val late = FakeClock(anchor + planned - 59_000)
        val expired = run(late, anchor)
        assertEquals(TimerSyncRun.Start.Expired, expired.onPlay(1))
        assertNull(expired.correction(0, playing = true))

        val inTime = FakeClock(anchor + planned - 61_000)
        val playing = run(inTime, anchor)
        assertEquals(prep + planned - 61_000, (playing.onPlay(1) as TimerSyncRun.Start.Seek).positionMs)
        assertEquals(TimerSyncRun.Start.Play, playing.onSeekDone())
        // El reloj sigue avanzando: después del arranque nada lo cancela.
        inTime.now += 30_000
        assertNull(playing.correction(prep + planned - 31_000, playing = true))
        assertEquals(TimerSyncRun.Start.Resume, playing.onPlay(1))
    }

    @Test fun aSlowStartSeekWith61SecondsLeftExpiresBeforePlaying() {
        // CM-2C-03: el vencimiento se revisa al terminar el salto, no antes.
        val anchor = 100_000L
        val clock = FakeClock(anchor + planned - 61_000)
        val sync = run(clock, anchor)
        assertEquals(prep + planned - 61_000, (sync.onPlay(1) as TimerSyncRun.Start.Seek).positionMs)
        clock.now += 2_000
        assertEquals(TimerSyncRun.Start.Expired, sync.onSeekDone())
        assertNull(sync.onSeekDone())
    }

    @Test fun aSlowStartSeekIsRedoneWithTheTimeAfterTheSeek() {
        val clock = FakeClock(100_000)
        val sync = run(clock, anchor = 120_000)
        assertEquals(10_000L, (sync.onPlay(1) as TimerSyncRun.Start.Seek).positionMs)
        // Otra orden de reproducir durante el salto espera; no arranca sola.
        assertEquals(TimerSyncRun.Start.Wait, sync.onPlay(1))
        clock.now = 101_000
        assertEquals(11_000L, (sync.onSeekDone() as TimerSyncRun.Start.Seek).positionMs)
        clock.now = 101_100
        assertEquals(TimerSyncRun.Start.Play, sync.onSeekDone())
        assertEquals(TimerSyncRun.Start.Resume, sync.onPlay(1))
    }

    @Test fun startSeeksStopAfterThreeAndThenPlay() {
        val clock = FakeClock(100_000)
        val sync = run(clock, anchor = 120_000)
        sync.onPlay(1)
        clock.now += 1_000
        assertTrue(sync.onSeekDone() is TimerSyncRun.Start.Seek)
        clock.now += 1_000
        assertTrue(sync.onSeekDone() is TimerSyncRun.Start.Seek)
        clock.now += 1_000
        assertEquals(TimerSyncRun.Start.Play, sync.onSeekDone())
    }

    @Test fun aPauseDuringTheStartSeekCancelsItAndThePlayAfterRealigns() {
        val clock = FakeClock(100_000)
        val sync = run(clock, anchor = 120_000)
        assertEquals(10_000L, (sync.onPlay(1) as TimerSyncRun.Start.Seek).positionMs)
        sync.onPause()
        assertNull(sync.onSeekDone())
        clock.now = 104_000
        assertEquals(14_000L, (sync.onPlay(1) as TimerSyncRun.Start.Seek).positionMs)
        assertEquals(TimerSyncRun.Start.Play, sync.onSeekDone())
    }

    @Test fun onlyTheReadyOfThisSeekAndAttemptCounts() {
        // CM-2C-13: el aviso de listo de la carga inicial no da por hecho el salto.
        val clock = FakeClock(100_000)
        val sync = run(clock, anchor = 120_000)
        assertNull(sync.pendingToken)
        val seek = sync.onPlay(1) as TimerSyncRun.Start.Seek
        assertEquals(seek.token, sync.pendingToken)
        assertFalse(sync.isSeekDone(seek.token, attempt = 1, ready = false))
        assertFalse(sync.isSeekDone(seek.token - 1, attempt = 1, ready = true))
        assertFalse(sync.isSeekDone(seek.token, attempt = 2, ready = true))
        assertTrue(sync.isSeekDone(seek.token, attempt = 1, ready = true))
        // Otro intento (por ejemplo, tras cancelar) vuelve a acomodar, con otro token.
        val again = sync.onPlay(2) as TimerSyncRun.Start.Seek
        assertTrue(again.token != seek.token)
        assertFalse(sync.isSeekDone(seek.token, attempt = 1, ready = true))
        assertTrue(sync.isSeekDone(again.token, attempt = 2, ready = true))
    }

    @Test fun aPolicyPauseDuringTheStartSeekCancelsItUntilTheResume() {
        // CM-2C-14: con una llamada durante el salto no se arranca.
        val clock = FakeClock(100_000)
        val sync = run(clock, anchor = 120_000)
        val seek = sync.onPlay(1) as TimerSyncRun.Start.Seek
        sync.onPause()
        assertNull(sync.pendingToken)
        assertFalse(sync.isSeekDone(seek.token, attempt = 1, ready = true))
        clock.now = 103_000
        assertEquals(13_000L, (sync.onPlay(1) as TimerSyncRun.Start.Seek).positionMs)
    }

    @Test fun driftIsCorrectedDuringPrepAtMostThreeTimes() {
        val clock = FakeClock(100_000)
        val sync = run(clock, anchor = 120_000)
        assertNull(sync.correction(10_000, playing = true)) // antes del arranque
        assertEquals(10_000L, (sync.onPlay(1) as TimerSyncRun.Start.Seek).positionMs)
        assertEquals(TimerSyncRun.Start.Play, sync.onSeekDone())
        clock.now = 101_000
        assertNull(sync.correction(11_000, playing = false))
        assertNull(sync.correction(10_900, playing = true)) // 100 ms: se deja
        assertEquals(11_000L, sync.correction(10_500, playing = true))
        clock.now = 102_000
        assertEquals(12_000L, sync.correction(11_600, playing = true))
        clock.now = 103_000
        assertEquals(13_000L, sync.correction(12_600, playing = true))
        clock.now = 104_000
        assertNull(sync.correction(13_000, playing = true)) // ya van tres
    }

    @Test fun noCorrectionAfterAPauseOrOnceThePrepIsAlmostOver() {
        val clock = FakeClock(100_000)
        val paused = run(clock, anchor = 120_000)
        paused.onPlay(1)
        paused.onSeekDone()
        paused.onPause()
        clock.now = 105_000
        assertNull(paused.correction(11_000, playing = true))

        val late = run(FakeClock(100_000), anchor = 120_000)
        late.onPlay(1)
        late.onSeekDone()
        assertNull(late.correction(prep - 1_500, playing = true))
        // Aunque después se vea una posición anterior, ya no se corrige.
        assertNull(late.correction(12_000, playing = true))
    }

    // ---- Vencimiento ----

    private class MemoryStorage : TimerRunStorage {
        var value: String? = null
        var failNext = false
        override fun read() = value
        override fun commit(value: String?): Boolean {
            this.value = value
            if (failNext) {
                failNext = false
                return false
            }
            return true
        }
    }

    private class OpenGate : TimerRunGate {
        override fun currentGeneration() = 1L
        override fun <T> ifCurrent(generation: Long, block: () -> T): T? =
            if (generation == 1L) block() else null
    }

    private class RecordingNative : TimerSyncExpiry.Native {
        val steps = mutableListOf<String>()
        override fun cancelStart() { steps += "cancelStart" }
        override fun stopPlayers() { steps += "stopPlayers" }
        override fun endRun(runId: String) { steps += "endRun:$runId" }
        override fun finishStop() { steps += "finishStop" }
        override fun notifyExpired(seed: Long, runId: String) { steps += "notify:$seed:$runId" }
    }

    private fun activeRun(id: String) = TimerActiveRun(
        runId = id, ownerId = "user-1", fileId = "timer-countdown-$planned", trackId = "timer-${planned / 1000}",
        guideId = null, startEpochMs = 1_000, prepMs = prep, plannedMs = planned, extraTime = false,
        isStopwatch = false, lastPositionMs = 10 * 60_000L, updatedAtMs = 5_000, endPassed = false
    )

    private val allSteps = listOf("cancelStart", "stopPlayers", "endRun:a", "finishStop", "notify:7:a")

    @Test fun expiryDiscardsTheRunStopsEverythingAndNotifiesOnce() {
        val storage = MemoryStorage()
        val store = TimerRunStore(storage, OpenGate())
        store.start(activeRun("a"), 1L)
        val native = RecordingNative()
        assertTrue(TimerSyncExpiry(store, native).expire(seed = 7, runId = "a", generation = 1L))
        assertEquals(allSteps, native.steps)
        assertNull(store.active())
        assertTrue(store.pending().isEmpty())
    }

    @Test fun aFailingDiscardStillStopsRestoresAndNotifiesAndTheRunIsNeverRecovered() {
        val storage = MemoryStorage()
        val store = TimerRunStore(storage, OpenGate())
        store.start(activeRun("a"), 1L)
        storage.failNext = true
        val native = RecordingNative()
        assertFalse(TimerSyncExpiry(store, native).expire(seed = 7, runId = "a", generation = 1L))
        // Reproductores detenidos, «No molestar» restaurado (endRun) y un solo aviso.
        assertEquals(allSteps, native.steps)
        assertEquals(1, native.steps.count { it.startsWith("notify") })
        // Marcada como descartada: la recuperación no la guarda.
        assertFalse(store.recoverStale(null, 1L))
        assertTrue(store.pending().isEmpty())
        assertNull(store.active())
    }
}
