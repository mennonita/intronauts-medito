import Flutter
import UIKit
import Firebase
import app_links
import Intents
import IntentsUI
import AppTrackingTransparency
import AdServices
import FBSDKCoreKit
import WatchConnectivity
import Speech
import AVFoundation

@main
class AppDelegate: FlutterAppDelegate {
    
    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // Configura Firebase solo si existe el plist específico de esta marca en el bundle
        // y su BUNDLE_ID coincide exactamente con el bundle de la app compilada.
        if let plistName = Bundle.main.object(forInfoDictionaryKey: "FIREBASE_PLIST_NAME") as? String,
           !plistName.isEmpty,
           !plistName.contains("$("),
           let plistPath = Bundle.main.path(forResource: plistName, ofType: "plist"),
           let options = FirebaseOptions(contentsOfFile: plistPath) {
            let expectedBundleId = Bundle.main.bundleIdentifier
            if expectedBundleId == nil || options.bundleID == expectedBundleId {
                FirebaseApp.configure(options: options)
            } else {
                #if DEBUG
                print("[FIREBASE] Ignored mismatched plist \(plistName): \(options.bundleID) != \(expectedBundleId ?? "")")
                #endif
            }
        }
        
        // Initialize Facebook SDK
        ApplicationDelegate.shared.application(
            application,
            didFinishLaunchingWithOptions: launchOptions
        )

        // Register Flutter plugins
        GeneratedPluginRegistrant.register(with: self)
        
        // Set background fetch interval
        UIApplication.shared.setMinimumBackgroundFetchInterval(TimeInterval(60 * 15)) // 15 minutes
        
        // Set notification delegate for iOS 10+
        if #available(iOS 10.0, *) {
            UNUserNotificationCenter.current().delegate = self
        }

        // Handle app links if present
        if let url = AppLinks.shared.getLink(launchOptions: launchOptions) {
            #if DEBUG
            print("[DEEPLINK] Got initial link: \(url)")
            #endif
            AppLinks.shared.handleLink(url: url)
            return true
        }
                
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }
    
    override func application(
        _ application: UIApplication,
        continue userActivity: NSUserActivity,
        restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void
    ) -> Bool {
        #if DEBUG
        print("[DEEPLINK] Handling user activity: \(userActivity.activityType)")
        print("[DEEPLINK] User info: \(String(describing: userActivity.userInfo))")
        #endif
        
        if let url = userActivity.userInfo?["url"] as? String,
           let uri = URL(string: url) {
            #if DEBUG
            print("[DEEPLINK] Converting Siri shortcut to deep link: \(url)")
            #endif
            AppLinks.shared.handleLink(url: uri)
        }
        
        return super.application(application, continue: userActivity, restorationHandler: restorationHandler)
    }
    
    /// Registers method channels against a FlutterViewController's binary messenger.
    /// Called from SceneDelegate once the scene (and its FlutterViewController) is attached,
    /// because `self.window` is nil on the AppDelegate when using a UIScene lifecycle.
    func registerMethodChannels(with controller: FlutterViewController) {
        // Siri channel
        let siriChannel = FlutterMethodChannel(
            name: "com.medito.app/siri",
            binaryMessenger: controller.binaryMessenger
        )

        siriChannel.setMethodCallHandler { [weak self] call, result in
            guard call.method == "donateShortcut" else {
                result(FlutterMethodNotImplemented)
                return
            }

            guard let args = call.arguments as? [String: Any],
                  let title = args["title"] as? String,
                  let id = args["id"] as? String,
                  let url = args["url"] as? String else {
                result(false)
                return
            }

            self?.presentAddVoiceShortcutUI(title: title, id: id, url: url)
            result(true)
        }

        // Facebook SDK channel for iOS 14+ advertiser tracking
        let facebookChannel = FlutterMethodChannel(
            name: "com.medito.app/facebook",
            binaryMessenger: controller.binaryMessenger
        )

        facebookChannel.setMethodCallHandler { call, result in
            if call.method == "setAdvertiserTrackingEnabled" {
                if let enabled = call.arguments as? Bool {
                    Settings.shared.isAdvertiserTrackingEnabled = enabled
                    result(true)
                } else {
                    result(FlutterError(code: "INVALID_ARGUMENT", message: "Expected Bool argument", details: nil))
                }
            } else {
                result(FlutterMethodNotImplemented)
            }
        }

        // Apple Ads attribution token; Dart exchanges it with Apple's
        // AdServices API (see AppleAdsAttributionService). Needs no ATT consent.
        let adServicesChannel = FlutterMethodChannel(
            name: "com.medito.app/adservices",
            binaryMessenger: controller.binaryMessenger
        )

        adServicesChannel.setMethodCallHandler { call, result in
            guard call.method == "attributionToken" else {
                result(FlutterMethodNotImplemented)
                return
            }
            // attributionToken() can block, so keep it off the main thread.
            DispatchQueue.global(qos: .utility).async {
                do {
                    let token = try AAAttribution.attributionToken()
                    DispatchQueue.main.async { result(token) }
                } catch {
                    DispatchQueue.main.async {
                        result(FlutterError(code: "token_failed", message: error.localizedDescription, details: nil))
                    }
                }
            }
        }

        WatchPresence.shared.register(with: controller.binaryMessenger)
        DreamYogaNativeBridge.shared.register(with: controller.binaryMessenger)
    }

    private func presentAddVoiceShortcutUI(title: String, id: String, url: String) {
        let activityType = Bundle.main.bundleIdentifier ?? "app.intronauts.mobile"
        let activity = NSUserActivity(activityType: activityType)
        activity.title = title
        activity.userInfo = ["url": url]
        activity.isEligibleForSearch = true
        activity.isEligibleForPrediction = true
        
        if #available(iOS 12.0, *) {
            activity.isEligibleForHandoff = true
            activity.suggestedInvocationPhrase = title
            
            let shortcut = INShortcut(userActivity: activity)
            let viewController = INUIAddVoiceShortcutViewController(shortcut: shortcut)
            viewController.delegate = self

            if let controller = keyWindow()?.rootViewController {
                controller.present(viewController, animated: true, completion: nil)
            }
        }
    }

    private func keyWindow() -> UIWindow? {
        if let window = window { return window }
        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: { $0.isKeyWindow })
    }
}

extension AppDelegate: INUIAddVoiceShortcutViewControllerDelegate {
    @available(iOS 12.0, *)
    func addVoiceShortcutViewController(_ controller: INUIAddVoiceShortcutViewController, didFinishWith voiceShortcut: INVoiceShortcut?, error: Error?) {
        controller.dismiss(animated: true, completion: nil)
    }
    
    @available(iOS 12.0, *)
    func addVoiceShortcutViewControllerDidCancel(_ controller: INUIAddVoiceShortcutViewController) {
        controller.dismiss(animated: true, completion: nil)
    }
}

/// Tells Dart whether an Apple Watch is paired (and whether the Medito watch
/// app is on it) so analytics can size the audience for a watch app.
///
/// Both flags are only valid once WCSession has activated. If nothing else
/// has claimed the session it activates it itself; if another delegate owns
/// it (the watch app's WatchSessionManager), it just waits for that
/// activation and reads the state.
final class WatchPresence: NSObject, WatchPresenceApi, WCSessionDelegate {
    static let shared = WatchPresence()
    private typealias Completion = (Result<WatchStatus, Error>) -> Void
    private var waiting: [Completion] = []

    func register(with messenger: FlutterBinaryMessenger) {
        WatchPresenceApiSetup.setUp(binaryMessenger: messenger, api: self)
    }

    func getStatus(completion: @escaping (Result<WatchStatus, Error>) -> Void) {
        guard WCSession.isSupported() else {
            return completion(.success(WatchStatus(paired: false, appInstalled: false)))
        }
        let session = WCSession.default
        if session.activationState == .activated { return completion(.success(snapshot(session))) }
        waiting.append(completion)
        if session.delegate == nil {
            session.delegate = self
            session.activate()
        } else {
            // Someone else activates it; read once they have.
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { self.flush() }
        }
    }

    private func snapshot(_ session: WCSession) -> WatchStatus {
        WatchStatus(paired: session.isPaired, appInstalled: session.isWatchAppInstalled)
    }

    private func flush() {
        let session = WCSession.default
        // If activation didn't succeed, report an error (Dart skips the update)
        // rather than a false "no watch" that would skew the audience count.
        let pending = waiting
        waiting.removeAll()
        let result: Result<WatchStatus, Error> = session.activationState == .activated
            ? .success(snapshot(session))
            : .failure(WatchPresencePigeonError(code: "activation_failed", message: "WCSession not activated", details: nil))
        pending.forEach { $0(result) }
    }

    func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async { self.flush() }
    }
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}

/// Native bridge for Casa Tíbet / Intronauts Dream Yoga:
/// 1) `com.intronauts/dream_yoga_storage`: no-backup local audio storage excluded from iCloud/iTunes backup.
/// 2) `com.intronauts/dream_yoga_voice`: strictly on-device speech recognition (NEVER cloud fallback).
final class DreamYogaNativeBridge: NSObject {
    static let shared = DreamYogaNativeBridge()

    private static let storageChannelName = "com.intronauts/dream_yoga_storage"
    private static let voiceChannelName = "com.intronauts/dream_yoga_voice"

    private var voiceChannel: FlutterMethodChannel?
    private var audioEngine: AVAudioEngine?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var isStopping = false
    private var dictationRequestToken: UInt64 = 0

    func register(with messenger: FlutterBinaryMessenger) {
        let storageChannel = FlutterMethodChannel(
            name: Self.storageChannelName,
            binaryMessenger: messenger
        )
        storageChannel.setMethodCallHandler { [weak self] call, result in
            self?.handleStorageCall(call, result: result)
        }

        let voice = FlutterMethodChannel(
            name: Self.voiceChannelName,
            binaryMessenger: messenger
        )
        voiceChannel = voice
        voice.setMethodCallHandler { [weak self] call, result in
            self?.handleVoiceCall(call, result: result)
        }
    }

    private func handleStorageCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "getNoBackupAudioDir":
            do {
                let appSupport = try FileManager.default.url(
                    for: .applicationSupportDirectory,
                    in: .userDomainMask,
                    appropriateFor: nil,
                    create: true
                )
                var dirUrl = appSupport.appendingPathComponent("dream_yoga_audio", isDirectory: true)
                try FileManager.default.createDirectory(
                    at: dirUrl,
                    withIntermediateDirectories: true,
                    attributes: nil
                )
                var values = URLResourceValues()
                values.isExcludedFromBackup = true
                try dirUrl.setResourceValues(values)
                result(dirUrl.path)
            } catch {
                result(
                    FlutterError(
                        code: "storage_error",
                        message: "No se pudo preparar el directorio local sin respaldo.",
                        details: error.localizedDescription
                    )
                )
            }

        case "excludePathFromBackup":
            let path: String?
            if let direct = call.arguments as? String {
                path = direct
            } else if let args = call.arguments as? [String: Any] {
                path = args["path"] as? String
            } else {
                path = nil
            }
            guard let targetPath = path, !targetPath.isEmpty else {
                result(
                    FlutterError(
                        code: "invalid_argument",
                        message: "Se requiere una ruta válida.",
                        details: nil
                    )
                )
                return
            }
            do {
                var url = URL(fileURLWithPath: targetPath)
                var values = URLResourceValues()
                values.isExcludedFromBackup = true
                try url.setResourceValues(values)
                result(true)
            } catch {
                result(
                    FlutterError(
                        code: "exclude_backup_failed",
                        message: "No se pudo excluir el archivo del respaldo.",
                        details: error.localizedDescription
                    )
                )
            }

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func handleVoiceCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        let localeId = extractLocale(from: call.arguments)
        switch call.method {
        case "isOnDeviceSttAvailable":
            guard let recognizer = makeRecognizer(localeId: localeId) else {
                result(false)
                return
            }
            result(recognizer.supportsOnDeviceRecognition)

        case "startOnDeviceDictation":
            startOnDeviceDictation(localeId: localeId, result: result)

        case "stopOnDeviceDictation":
            stopOnDeviceDictation(emitDone: true)
            result(true)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func extractLocale(from arguments: Any?) -> String? {
        if let direct = arguments as? String, !direct.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return direct.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let map = arguments as? [String: Any],
           let raw = map["locale"] as? String,
           !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return raw.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return nil
    }

    private func makeRecognizer(localeId: String?) -> SFSpeechRecognizer? {
        if let localeId = localeId, !localeId.isEmpty {
            return SFSpeechRecognizer(locale: Locale(identifier: localeId))
        }
        return SFSpeechRecognizer()
    }

    private func startOnDeviceDictation(localeId: String?, result: @escaping FlutterResult) {
        dictationRequestToken &+= 1
        let requestToken = dictationRequestToken

        guard let recognizer = makeRecognizer(localeId: localeId),
              recognizer.supportsOnDeviceRecognition else {
            result(
                FlutterError(
                    code: "on_device_unavailable",
                    message: "El dictado sin conexión no está disponible en este dispositivo.",
                    details: nil
                )
            )
            return
        }

        SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
            DispatchQueue.main.async {
                guard let self = self else { return }
                guard self.dictationRequestToken == requestToken else {
                    result(
                        FlutterError(
                            code: "cancelled",
                            message: "La solicitud de dictado fue cancelada.",
                            details: nil
                        )
                    )
                    return
                }
                guard authStatus == .authorized else {
                    result(
                        FlutterError(
                            code: "permission_denied",
                            message: "Se requiere permiso de reconocimiento de voz local.",
                            details: nil
                        )
                    )
                    return
                }

                AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
                    DispatchQueue.main.async {
                        guard let self = self else { return }
                        guard self.dictationRequestToken == requestToken else {
                            result(
                                FlutterError(
                                    code: "cancelled",
                                    message: "La solicitud de dictado fue cancelada.",
                                    details: nil
                                )
                            )
                            return
                        }
                        guard granted else {
                            result(
                                FlutterError(
                                    code: "permission_denied",
                                    message: "Se requiere permiso de micrófono para dictar.",
                                    details: nil
                                )
                            )
                            return
                        }
                        self.beginOnDeviceSession(
                            recognizer: recognizer,
                            requestToken: requestToken,
                            result: result
                        )
                    }
                }
            }
        }
    }

    private func beginOnDeviceSession(
        recognizer: SFSpeechRecognizer,
        requestToken: UInt64,
        result: @escaping FlutterResult
    ) {
        guard dictationRequestToken == requestToken else {
            result(
                FlutterError(
                    code: "cancelled",
                    message: "La solicitud de dictado fue cancelada.",
                    details: nil
                )
            )
            return
        }
        guard recognizer.supportsOnDeviceRecognition else {
            result(
                FlutterError(
                    code: "on_device_unavailable",
                    message: "El dictado sin conexión no está disponible en este dispositivo.",
                    details: nil
                )
            )
            return
        }

        stopOnDeviceDictation(emitDone: false, invalidatePending: false)
        isStopping = false

        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.record, mode: .measurement, options: [.duckOthers])
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            result(
                FlutterError(
                    code: "audio_session_failed",
                    message: "No se pudo iniciar la sesión de audio local.",
                    details: error.localizedDescription
                )
            )
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        // Enforce strict on-device recognition only — never fall back to cloud.
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        recognitionRequest = request

        let engine = AVAudioEngine()
        audioEngine = engine
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }

        engine.prepare()
        do {
            try engine.start()
        } catch {
            stopOnDeviceDictation(emitDone: false)
            result(
                FlutterError(
                    code: "audio_engine_failed",
                    message: "No se pudo iniciar el micrófono.",
                    details: error.localizedDescription
                )
            )
            return
        }

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] speechResult, error in
            guard let self = self else { return }
            if let speechResult = speechResult {
                let text = speechResult.bestTranscription.formattedString
                let isFinal = speechResult.isFinal
                DispatchQueue.main.async {
                    self.voiceChannel?.invokeMethod(
                        "onTranscript",
                        arguments: [
                            "text": text,
                            "isFinal": isFinal
                        ]
                    )
                    if isFinal {
                        self.stopOnDeviceDictation(emitDone: true)
                    }
                }
            }
            if let error = error {
                DispatchQueue.main.async {
                    if !self.isStopping {
                        self.voiceChannel?.invokeMethod(
                            "onError",
                            arguments: [
                                "code": "recognition_error",
                                "message": error.localizedDescription
                            ]
                        )
                    }
                    self.stopOnDeviceDictation(emitDone: true)
                }
            }
        }

        result(true)
    }

    private func stopOnDeviceDictation(emitDone: Bool, invalidatePending: Bool = true) {
        if invalidatePending {
            dictationRequestToken &+= 1
        }
        let hadActiveSession = audioEngine != nil || recognitionRequest != nil || recognitionTask != nil
        isStopping = true

        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine = nil

        recognitionRequest?.endAudio()
        recognitionRequest = nil

        recognitionTask?.cancel()
        recognitionTask = nil

        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)

        if emitDone && hadActiveSession {
            DispatchQueue.main.async { [weak self] in
                self?.voiceChannel?.invokeMethod("onDone", arguments: nil)
            }
        }
    }
}
