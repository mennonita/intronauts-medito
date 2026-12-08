// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get trackConfiguratorTitle => 'Set up your practice';

  @override
  String get trackConfiguratorTotalDuration => 'Total duration';

  @override
  String get trackConfiguratorPauses => 'Pauses between guidance';

  @override
  String trackConfiguratorAfter(String title) {
    return 'After \"$title\"';
  }

  @override
  String get trackConfiguratorReset => 'Reset';

  @override
  String get trackConfiguratorDecreasePause => 'Decrease pause';

  @override
  String get trackConfiguratorIncreasePause => 'Increase pause';

  @override
  String get trackConfiguratorStart => 'Start';

  @override
  String get trackConfiguratorError =>
      'Couldn\'t prepare the audio. Try again.';

  @override
  String get trackConfiguratorConflict =>
      'The meditation changed. Open it again.';

  @override
  String get trackAudioUnavailable => 'This meditation is not available yet.';

  @override
  String get appName => 'Intronauts';

  @override
  String get licenses => 'Lizenzen';

  @override
  String get basedOnMeditoCredit =>
      'Basiert auf Medito, freier Software (AGPL v3)';

  @override
  String get privacyPolicyTitle => 'Datenschutzerklärung';

  @override
  String get unableToOpenPrivacyPolicy =>
      'Datenschutzerklärung konnte nicht geöffnet werden';

  @override
  String get meditoUrl => 'https://meditofoundation.org/';

  @override
  String get downloads => 'Downloads';

  @override
  String get volume => 'Lautstärke';

  @override
  String get home => 'Startseite';

  @override
  String get backgroundSoundDownloadFailed =>
      'Download fehlgeschlagen. Tippe, um es erneut zu versuchen.';

  @override
  String get none => 'Keine';

  @override
  String get removed => 'Entfernt';

  @override
  String get undo => 'Rückgängig';

  @override
  String get reorder => 'Neu anordnen';

  @override
  String get meditationProducts => 'Shop zur Unterstützung';

  @override
  String get blackFridayTitle => 'Unterstütze kostenlose Meditation';

  @override
  String get blackFridaySubtitle =>
      'Unterstütze diesen Black Friday kostenlose Meditation für alle. Dein Einkauf hilft dabei, Medito für Millionen Menschen weltweit kostenlos und zugänglich zu halten';

  @override
  String get blackFridaySeeAllButton => 'Shop besuchen';

  @override
  String get fromPrefix => 'Von ';

  @override
  String get emptyDownloadsMessage =>
      'Du hast noch nichts heruntergeladen. Downloads sparen mobile Daten und ermöglichen dir Sitzungen auch ohne Empfang.';

  @override
  String get meanWhileListen =>
      'In der Zwischenzeit kannst du hier weiterhören:';

  @override
  String get retrying => 'Wird erneut versucht...';

  @override
  String get tryAgain => 'Erneut versuchen';

  @override
  String get retry => 'Wiederholen';

  @override
  String get statsSuccess => 'Statistiken aktualisiert';

  @override
  String get shareStatsText =>
      'Ich meditiere mit Intronauts. Meditiere mit mir 💜';

  @override
  String get backgroundSounds => 'Hintergrundklang';

  @override
  String get x06 => 'x0.6';

  @override
  String get x07 => 'x0.7';

  @override
  String get x08 => 'x0.8';

  @override
  String get x09 => 'x0.9';

  @override
  String get x1 => 'x1';

  @override
  String get searchMeditations => 'Meditationen suchen';

  @override
  String get search => 'Suchen';

  @override
  String get searchEmptyHint =>
      'Finde ein Paket oder eine Sitzung. Probiere Schlaf, Angst oder Fokus.';

  @override
  String get share => 'Teilen';

  @override
  String get tapToShare => 'Zum Teilen tippen';

  @override
  String get id => 'id';

  @override
  String get env => 'env';

  @override
  String get email => 'email';

  @override
  String get appVersion => 'appVersion';

  @override
  String get deviceModel => 'deviceModel';

  @override
  String get deviceOs => 'deviceOs';

  @override
  String get devicePlatform => 'devicePlatform';

  @override
  String get buildNumber => 'buildNumber';

  @override
  String get debugInfo => 'Debug-Informationen';

  @override
  String get explore => 'Entdecken';

  @override
  String get welcome => '👋 Willkommen';

  @override
  String get thanksForSharing => 'Danke fürs Teilen 💜';

  @override
  String get thanksForSharingNeutral => 'Neutrales Gesicht';

  @override
  String get thanksForSharingHappy => 'Fröhliches Gesicht';

  @override
  String get thanksForSharingSad => 'Trauriges Gesicht';

  @override
  String get min => 'Min.';

  @override
  String get hey => '👋 Hallo';

  @override
  String get someThingWentWrong => 'Etwas ist schiefgelaufen';

  @override
  String get invalidEmail => 'Ungültige E-Mail-Adresse.';

  @override
  String get emailForReceipt => 'E-Mail für die Quittung';

  @override
  String get emailForReceiptDescription =>
      'Wir senden Ihnen die Spendenquittung an diese E-Mail-Adresse. Dies hilft uns, Ihre Zahlung zuzuordnen und zu dokumentieren.';

  @override
  String get fieldRequired => 'Dieses Feld ist erforderlich';

  @override
  String get invalidInput => 'Ungültige Eingabe';

  @override
  String get connectionTimeout => 'Zeitüberschreitung bei der Verbindung';

  @override
  String get noInternetConnection => 'Keine Internetverbindung';

  @override
  String get badRequest => 'Ungültige Anfrage';

  @override
  String get unauthorizedRequest =>
      'Sitzung abgelaufen – bitte melde dich erneut an';

  @override
  String get accessForbidden => 'Zugriff verweigert';

  @override
  String get apiNotFound => 'Api nicht gefunden';

  @override
  String get anErrorOccurred =>
      'Ein unbekannter Fehler ist aufgetreten. Entweder gibt es ein Problem oder du bist offline.';

  @override
  String get unableToLoadAudio =>
      'Audio konnte nicht geladen werden. Bitte gehe zurück und versuche es erneut.';

  @override
  String get loadingError =>
      'Es sieht so aus, als wärst du offline oder es gab eine kleine Störung auf unserer Seite.';

  @override
  String get timeout =>
      'Hoppla! Es scheint ein Fehler aufgetreten zu sein. Falls das Problem weiterhin besteht, schließe die App und versuche es erneut.';

  @override
  String get connectivityError =>
      'Stelle sicher, dass du mit dem Internet verbunden bist, um Intronauts zu nutzen';

  @override
  String get howDoYouFeel => 'Wie fühlst du dich nach dieser Sitzung?';

  @override
  String get yourFeedbackHelpsUs =>
      'Deine Rückmeldung hilft uns, unsere Inhalte zu verbessern, und gibt dir die Gelegenheit, über deine Erfahrung nachzudenken.';

  @override
  String get didYouKnow => 'Schon gewusst?';

  @override
  String get meditoReliesOnYourDonationsToSurvive =>
      'Medito finanziert sich ausschließlich durch deine Spenden. Wir erstellen kostenlose Inhalte, um Menschen zu helfen.';

  @override
  String get pickTimeHelpText =>
      'Wähle die Uhrzeit für deine tägliche Erinnerung';

  @override
  String get reminderNotificationScheduled => 'Erinnerung geplant für';

  @override
  String get dailyReminderTitle => 'Tägliche Erinnerung';

  @override
  String get setFor => 'Eingestellt auf';

  @override
  String get signInSignUp => 'Anmelden / Registrieren';

  @override
  String get settings => 'Einstellungen';

  @override
  String get stats => 'Statistiken';

  @override
  String get history => 'Verlauf';

  @override
  String get reminderNotificationCleared => 'Erinnerung aufgehoben';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get areYouSure => 'Bist du sicher?';

  @override
  String get requestPermission => 'Berechtigung anfordern';

  @override
  String get reminderPermissions => 'Berechtigungen für Erinnerungen';

  @override
  String get weNeedYourPermissionReminder =>
      'Wir benötigen deine Erlaubnis, um dich daran zu erinnern, deinen Meditationsfortschritt festzuhalten. Das hilft dir, regelmäßig zu meditieren.';

  @override
  String get syncWithHealth => 'Mit Apple Health synchronisieren';

  @override
  String get syncWithHealthConnect => 'Mit Health Connect synchronisieren';

  @override
  String get permissionExplanation =>
      'Berechtigungen eingerichtet. Du kannst sie unter Einstellungen > Datenschutz & Sicherheit > Health > Intronauts ändern';

  @override
  String get permissionExplanationAndroid =>
      'Berechtigungen eingerichtet. Öffne Health Connect in deinen Geräteeinstellungen, um sie zu ändern.';

  @override
  String get healthConnectNotInstalled =>
      'Für die Synchronisierung wird Health Connect benötigt. Möchtest du es aus dem Play Store installieren?';

  @override
  String get confirmDeletionTitle => 'Löschen bestätigen';

  @override
  String get confirmDeletionFromPlayerTitle => 'Bereits heruntergeladen';

  @override
  String get confirmDeletionFromPlayerMessage =>
      'Diese Meditation ist bereits in deinen Downloads. Möchtest du sie löschen?';

  @override
  String get confirmDeletionMessage =>
      'Möchtest du diesen Download wirklich löschen:';

  @override
  String get delete => 'Löschen';

  @override
  String get copy => 'Kopieren';

  @override
  String get debugInfoCopied =>
      'Debug-Informationen in die Zwischenablage kopiert';

  @override
  String get goToDownloads => 'Zu Downloads';

  @override
  String get signInSuccess => 'Erfolgreich angemeldet';

  @override
  String get signInError =>
      'Anmeldung fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get backgroundSoundsDisabled =>
      'Für diesen Titel ist der Hintergrundklang deaktiviert';

  @override
  String get neww => 'Neu';

  @override
  String get statsLoadError =>
      'Statistiken konnten nicht geladen werden. Bitte versuche es später erneut.';

  @override
  String get statsLoading => 'Statistiken werden geladen...';

  @override
  String get loading => 'Wird geladen...';

  @override
  String get statsErrorRetry => 'Wiederholen';

  @override
  String get consistencyScore => 'Beständigkeitswert';

  @override
  String get totalTracksCompleted => 'Abgeschlossene Titel';

  @override
  String get totalTimeListened => 'Gesamte Hörzeit';

  @override
  String get days => 'Tage';

  @override
  String get day => 'Tag';

  @override
  String get hours => 'Std.';

  @override
  String get hoursFull => 'Stunden';

  @override
  String get hourFull => 'Stunde';

  @override
  String get minute => 'Minute';

  @override
  String get showConsistencyScore => 'Beständigkeitswert anzeigen';

  @override
  String get gotIt => 'Verstanden';

  @override
  String get signUpLogInTitle => 'Bei Intronauts anmelden';

  @override
  String get createAccountTitle => 'Konto erstellen';

  @override
  String get signInAgain => 'Bei Intronauts anmelden';

  @override
  String get emailLabel => 'E-Mail-Adresse';

  @override
  String get createAccountButtonText => 'Konto erstellen';

  @override
  String get createAccountLogInButtonText => 'Anmelden / Registrieren';

  @override
  String get getStarted => 'Los geht\'s';

  @override
  String get splashSignInOrSignUp => 'Anmelden oder registrieren';

  @override
  String get sendMeMyPasswordText => 'Weiter';

  @override
  String get logInButtonText => 'Anmelden';

  @override
  String get authenticationFailed => 'Authentifizierung fehlgeschlagen';

  @override
  String get invalidVerificationCode =>
      'Ungültiger Bestätigungscode. Bitte versuche es erneut.';

  @override
  String get errorPrefix => 'Fehler: ';

  @override
  String retryInSeconds(Object seconds) {
    return 'Erneut versuchen in $seconds Sek.';
  }

  @override
  String resendCodeInSeconds(Object seconds) {
    return 'Code erneut senden in $seconds Sek.';
  }

  @override
  String get byContinuingAgreeTo =>
      'Wenn du fortfährst, stimmst du Folgendem zu: ';

  @override
  String get andText => ' und ';

  @override
  String get emailVerificationText =>
      'Wir senden Ihnen per E-Mail einen Code zur Bestätigung Ihres Kontos zu.';

  @override
  String get createAccountBenefits =>
      '• Verfolge deinen Weg zu mehr Achtsamkeit\n• Behalte deinen Meditationsfortschritt dauerhaft\n• Entwickle eine beständige Meditationsroutine 💜';

  @override
  String get loginBenefits =>
      '• Lade deine zuvor gespeicherten Daten herunter\n• Setze deinen Meditationsweg dort fort, wo du aufgehört hast';

  @override
  String get accountTransitionWarningTitle => 'Moment!';

  @override
  String get loginWarningQuestion =>
      'Möchtest du mit dieser E-Mail-Adresse fortfahren?';

  @override
  String get loginWarningExplanation =>
      'Wenn Sie bereits ein Intronauts-Konto haben:\n• Ihre bisherigen Meditationsdaten werden heruntergeladen\n• Ihr aktueller, noch nicht gespeicherter Fortschritt geht verloren\n\nWenn Sie neu bei Intronauts sind:\n• Es wird ein neues Konto erstellt\n• Ihr aktueller Fortschritt wird in diesem Konto gespeichert';

  @override
  String get createNewAccount => 'Neues Konto erstellen';

  @override
  String get continueLogin => 'Ja, weiter';

  @override
  String get cancelAction => 'Abbrechen';

  @override
  String get goBack => 'Zurück';

  @override
  String get userProfileTitle => 'Benutzerprofil';

  @override
  String get userProfileEmailLabel => 'E-Mail:';

  @override
  String get signOutButtonText => 'Abmelden';

  @override
  String get signOutSuccessMessage => 'Du wurdest erfolgreich abgemeldet';

  @override
  String get signOutErrorMessage =>
      'Abmeldung fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get deleteAccountTitle => 'Konto löschen';

  @override
  String get deleteAccountConfirmation =>
      'Dadurch wird dein Konto dauerhaft gelöscht, einschließlich deiner Statistiken und Favoriten. Dies kann nicht rückgängig gemacht werden.';

  @override
  String get deleteAccountButtonText => 'Konto löschen';

  @override
  String get accountMarkedForDeletion =>
      'Dein Konto wurde zur Löschung vorgemerkt.';

  @override
  String get deleteAccountError => 'Konto konnte nicht gelöscht werden.';

  @override
  String get deleteAccountDonationNotice =>
      'Wenn du dein Konto löschst, wird eine wiederkehrende (monatliche oder jährliche) Spende nicht gekündigt. Du kannst sie im Spendenportal mit der E-Mail-Adresse kündigen, mit der du gespendet hast.';

  @override
  String get deleteAccountManageDonations => 'Spenden verwalten';

  @override
  String get deleteAccountReasonTitle => 'Warum möchtest du gehen?';

  @override
  String get deleteAccountReasonSubtitle =>
      'Optional, aber es hilft uns, Intronauts zu verbessern.';

  @override
  String get deleteAccountReasonNotUsing => 'Ich nutze die App nicht mehr';

  @override
  String get deleteAccountReasonPrivacy => 'Bedenken beim Datenschutz';

  @override
  String get deleteAccountReasonSwitchingApp =>
      'Ich wechsle zu einer anderen App';

  @override
  String get deleteAccountReasonTechnicalIssues => 'Technische Probleme';

  @override
  String get deleteAccountReasonTooManyNotifications =>
      'Zu viele Benachrichtigungen';

  @override
  String get deleteAccountReasonOther => 'Etwas anderes';

  @override
  String get deleteAccountDetailsHint =>
      'Möchtest du uns noch etwas mitteilen? (optional)';

  @override
  String get deleteAccountFinalButton => 'Mein Konto löschen';

  @override
  String get deleteAccountFailed =>
      'Konto konnte nicht gelöscht werden. Bitte versuche es erneut.';

  @override
  String get deleteAccountUnconfirmed =>
      'Wir konnten nicht bestätigen, dass dein Konto gelöscht wurde. Prüfe deine Verbindung und versuche es erneut.';

  @override
  String get accountDeletedTitle => 'Dein Konto wurde gelöscht';

  @override
  String get accountDeletedBody =>
      'Dein Profil, deine Statistiken und Favoriten wurden entfernt. Du kannst Intronauts weiterhin ohne Konto nutzen.';

  @override
  String get accountMarkedForDeletionError =>
      'Dieses Konto wurde zur Löschung vorgemerkt. Der Zugriff ist nicht mehr möglich.';

  @override
  String get faqTitle => 'Häufige Fragen';

  @override
  String get editStatsTitle => 'Statistiken bearbeiten';

  @override
  String get telegramTitle => 'Tritt unserer Telegram-Gruppe bei';

  @override
  String get whatsappTitle => 'Folge uns auf WhatsApp';

  @override
  String get donateTitle => 'Spenden';

  @override
  String get contactUsTitle => 'Kontaktiere uns';

  @override
  String get accountTitle => 'Konto';

  @override
  String get path => 'Pfad';

  @override
  String get stepTitle => 'Schritt';

  @override
  String get completed => 'Abgeschlossen';

  @override
  String get locked => 'Gesperrt';

  @override
  String get pathLoadError =>
      'Pfad konnte nicht geladen werden. Bitte versuche es erneut.';

  @override
  String get stepCompleted => 'Schritt abgeschlossen!';

  @override
  String get stepCompletionError =>
      'Schritt konnte nicht abgeschlossen werden. Bitte versuche es erneut.';

  @override
  String get meditatedOutsideApp =>
      'Du hast außerhalb der App meditiert? Höre dir die letzte freigeschaltete Sitzung an, um den nächsten Schritt auf deinem Pfad freizuschalten';

  @override
  String get enterMeditationDuration =>
      'Bitte gib die Dauer deiner Meditation außerhalb der App ein';

  @override
  String get meditationMarkingError =>
      'Meditation konnte nicht als abgeschlossen markiert werden. Bitte versuche es erneut.';

  @override
  String get listenToUnlockNextStep =>
      'Höre dir die letzte freigeschaltete Sitzung an, um den nächsten Schritt in der App freizuschalten';

  @override
  String get unknownTaskType => 'Unbekannter Aufgabentyp';

  @override
  String get invalidDuration =>
      'Ungültige Dauer. Bitte gib eine positive Zahl ein.';

  @override
  String get submit => 'Absenden';

  @override
  String get journalEntry => 'Tagebucheintrag';

  @override
  String get writeYourJournalEntryHere =>
      'Schreibe hier deinen Tagebucheintrag...';

  @override
  String get journalEntrySaved => 'Tagebucheintrag gespeichert';

  @override
  String get sessionCompleted => 'Sitzung erfolgreich abgeschlossen!';

  @override
  String get taskUpdateError =>
      'Aufgabe konnte nicht aktualisiert werden. Bitte versuche es erneut.';

  @override
  String get syncingPath => 'Dein Fortschritt wird synchronisiert...';

  @override
  String get stepLocked =>
      'Schließe die vorherigen Schritte ab, um diesen freizuschalten';

  @override
  String get duration => 'Dauer';

  @override
  String get tapToReadArticle => 'Tippe, um den Artikel zu lesen';

  @override
  String get monday => 'Mo';

  @override
  String get tuesday => 'Di';

  @override
  String get wednesday => 'Mi';

  @override
  String get thursday => 'Do';

  @override
  String get friday => 'Fr';

  @override
  String get saturday => 'Sa';

  @override
  String get sunday => 'So';

  @override
  String get dailyPracticeMessage => 'Coming back is the practice.';

  @override
  String get dailyQuote => 'Zitat des Tages';

  @override
  String get termsOfService => 'Nutzungsbedingungen';

  @override
  String get privacyPolicy => 'Datenschutzerklärung';

  @override
  String get offlineMode =>
      'Aufgrund eines Fehlers bist du jetzt im Offline-Modus.';

  @override
  String get addToSiri => 'Zu Siri hinzufügen';

  @override
  String get shareTrack => 'Track teilen';

  @override
  String get open => 'Öffnen';

  @override
  String shareTrackText(Object link, Object trackName) {
    return 'Nimm dir einen Moment zum Durchatmen. Probiere diese Meditationssitzung auf Intronauts aus: \"$trackName\". $link';
  }

  @override
  String sharePackText(Object link, Object packName) {
    return 'Entdecke $packName auf Intronauts! $link #Meditation #Achtsamkeit';
  }

  @override
  String get followingDeepLink => 'Link wird geöffnet...';

  @override
  String get invalidDeepLink => 'Ungültiger Link';

  @override
  String get deepLinkError => 'Link konnte nicht geöffnet werden';

  @override
  String get statsInitError =>
      'Die Synchronisierung der Statistiken ist möglicherweise fehlgeschlagen. Bitte prüfe deine Verbindung.';

  @override
  String get appInitError =>
      'Die App konnte nicht initialisiert werden. Der Offline-Modus wird aktiviert.';

  @override
  String get noConnection => 'Keine Verbindung';

  @override
  String get continueAsGuest => 'Weiter';

  @override
  String get isMonthlyDonor => 'd';

  @override
  String get otpLabel => 'Bestätigungscode eingeben';

  @override
  String get invalidOtpError =>
      'Bitte gib einen gültigen sechsstelligen Code ein';

  @override
  String get otpSentSuccess =>
      'Den Bestätigungscode findest du in deinen E-Mails';

  @override
  String get otpInstructions =>
      'Gib den Code ein, den wir gerade an diese Adresse gesendet haben:';

  @override
  String get resendCode => 'Hast du den Code nicht erhalten? Erneut senden';

  @override
  String get verifyOtpButtonText => 'Weiter';

  @override
  String get warningTitle => 'Warnung';

  @override
  String get localStatsWarning =>
      'Wenn du dich bei einem neuen Konto anmeldest, gehen deine aktuellen lokalen Statistiken verloren. Möchtest du fortfahren?';

  @override
  String get proceed => 'Fortfahren';

  @override
  String get errorNotFound => 'Ressource nicht gefunden';

  @override
  String get requestOtpBeforeDeepLink =>
      'Bitte fordere zuerst einen Einmalcode an, bevor du den Direktlink verwendest';

  @override
  String get shortcutsTitle => 'Kurzbefehle';

  @override
  String get carouselTitle => 'Empfehlungen';

  @override
  String get quoteTitle => 'Zitat des Tages';

  @override
  String get customization => 'Anpassung';

  @override
  String get customiseHomeLayout => 'Startseite anordnen';

  @override
  String get featuresIntegrations => 'Funktionen & Integrationen';

  @override
  String get account => 'Konto';

  @override
  String get supportCommunity => 'Unterstützung & Gemeinschaft';

  @override
  String get helpLegal => 'Hilfe & Rechtliches';

  @override
  String get advanced => 'Erweitert';

  @override
  String get restorePreviousStats => 'Frühere Statistiken wiederherstellen';

  @override
  String get restorePreviousStatsExplainer =>
      'Wählen Sie eine Sicherung aus, den Sie wiederherstellen möchten. Sicherungen werden automatisch gespeichert, wenn Ihre Statistiken synchronisiert werden, und die letzten 20 werden auf diesem Gerät aufbewahrt – einschließlich der Sicherungen aus anderen Konten, bei denen Sie sich hier angemeldet haben.';

  @override
  String get noBackupsAvailable =>
      'Auf diesem Gerät sind noch keine Sicherungen deiner Statistiken gespeichert.';

  @override
  String backupSummary(int sessions, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sessions',
      one: '1 session',
    );
    return '$_temp0 · $minutes min';
  }

  @override
  String get restoreStatsConfirmTitle => 'Diese Statistiken wiederherstellen?';

  @override
  String get restoreStatsConfirmBody =>
      'Ihre aktuellen Statistiken auf diesem Gerät werden durch die ausgewählte Sicherung ersetzt, und die Sicherung wird für das derzeit angemeldete Konto hochgeladen. Dieser Vorgang kann nicht rückgängig gemacht werden.';

  @override
  String get restore => 'Wiederherstellen';

  @override
  String get restoreStatsSuccess => 'Statistiken wiederhergestellt';

  @override
  String get restoreStatsFailed =>
      'Die Statistiken konnten nicht wiederhergestellt werden. Bitte versuche es erneut.';

  @override
  String daysSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage ausgewählt',
      one: '1 Tag ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get newSessions => 'Neue Sitzungen';

  @override
  String get addSessionsToSelectedDays =>
      'Sitzungen an ausgewählten Tagen hinzufügen';

  @override
  String addSessionsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sitzungen hinzufügen',
      one: '1 Sitzung hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String daysAlreadyHaveSession(int filled, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      filled,
      locale: localeName,
      other:
          'An $filled von $total Tagen ist bereits eine Sitzung eingetragen. Diese Tage werden übersprungen.',
      one:
          'An 1 von $total Tagen ist bereits eine Sitzung eingetragen. Dieser Tag wird übersprungen.',
    );
    return '$_temp0';
  }

  @override
  String get minutesPerDayOptional => 'Minuten pro Tag (optional)';

  @override
  String get onboarding => 'Einführung';

  @override
  String get enableNotificationsTitle =>
      'Bleib mit Meditationserinnerungen dabei';

  @override
  String get enableNotificationsBody =>
      'Aktiviere Benachrichtigungen, damit du keine Sitzung verpasst.';

  @override
  String get enableNotificationsTitleLearn => 'Lerne weiter';

  @override
  String get enableNotificationsBodyLearn =>
      'Eine tägliche Erinnerung hilft gerade am Anfang am meisten dabei, dranzubleiben.';

  @override
  String get enableNotificationsTitleHabit =>
      'Entwickle die Gewohnheit, die du dir wünschst';

  @override
  String get enableNotificationsBodyHabit =>
      'Menschen, die eine Erinnerung einrichten, meditieren deutlich häufiger regelmäßig.';

  @override
  String get enableNotificationsTitleStress =>
      'Mach Meditation zu einem Teil deines Tages';

  @override
  String get enableNotificationsBodyStress =>
      'Schon wenige Minuten täglich reichen aus, um einen Unterschied zu spüren.';

  @override
  String get enableNotificationsCta => 'Benachrichtigungen aktivieren';

  @override
  String get notificationPreviewTimestamp => 'jetzt';

  @override
  String get notificationPreviewTitleB => 'Dein Kissen ist noch da';

  @override
  String get notificationPreviewBodyB =>
      'Eine Minute reicht, wann immer du magst.';

  @override
  String onboardingStepIndicator(int current, int total) {
    return 'Schritt $current von $total';
  }

  @override
  String onboardingReminderCurrentlySet(String time) {
    return 'Tägliche Erinnerung für $time eingestellt';
  }

  @override
  String get reminderChipsQuestion => 'Wann möchtest du meditieren?';

  @override
  String get reminderSlotMorning => 'Morgens';

  @override
  String get reminderSlotAfternoon => 'Nachmittags';

  @override
  String get reminderSlotEvening => 'Abends';

  @override
  String get reminderSlotNight => 'Nachts';

  @override
  String get reminderSlotCustom => 'Eigene Uhrzeit wählen';

  @override
  String get notificationsBlockedTitle => 'Benachrichtigungen sind deaktiviert';

  @override
  String get notificationsBlockedBody =>
      'Intronauts kann keine Erinnerungen versenden, da die Benachrichtigungen für die App in den Einstellungen Ihres Smartphones deaktiviert sind. Dort können Sie sie wieder aktivieren.';

  @override
  String get openSettings => 'Einstellungen öffnen';

  @override
  String get turnOnInSettings => 'In den Einstellungen aktivieren';

  @override
  String get notificationsBlockedSubtitle =>
      'In den Smartphone-Einstellungen deaktiviert';

  @override
  String get reminderPrimerTitle => 'Noch eine Kleinigkeit';

  @override
  String get reminderPrimerBody =>
      'Dein Smartphone fragt dich gleich, ob du Benachrichtigungen erlauben möchtest. Stimme zu, damit wir dich täglich ans Meditieren erinnern können.';

  @override
  String get reminderPrimerContinue => 'Weiter';

  @override
  String get reminderCustomCancelled =>
      'Noch keine Uhrzeit ausgewählt – wähle oben eine aus oder überspringe diesen Schritt vorerst.';

  @override
  String get reminderTitle => 'Tägliche Erinnerung';

  @override
  String get reminderOff => 'Aus';

  @override
  String get reminderTurnOff => 'Erinnerungen deaktivieren';

  @override
  String get onboardingBatteryTitle =>
      'Eine Einstellung für ungestörte Meditationen';

  @override
  String get onboardingBatteryBody =>
      'Dein Smartphone kann Intronauts während einer Sitzung anhalten. Eine kleine Änderung an den Einstellungen verhindert das.';

  @override
  String get onboardingBatteryOptimize => 'Einstellung ändern';

  @override
  String get skipForNow => 'Vorerst überspringen';

  @override
  String get skip => 'Überspringen';

  @override
  String get donationTitle =>
      'Millionen Menschen finden hier kostenlos Ruhe. Hilf mit, dass es so bleibt.';

  @override
  String get donationBody =>
      'Hinter Medito steht ein kleines gemeinnütziges Team – ohne Werbung, Investoren oder Bezahlschranken. Medito bleibt kostenlos, weil Menschen wie du uns unterstützen.';

  @override
  String get donationPrimerCta => 'So kannst du helfen';

  @override
  String get donateNow => 'Unterstütze uns';

  @override
  String get noThanks => 'Nein, danke';

  @override
  String get next => 'Weiter';

  @override
  String get remindLater => 'Später erinnern';

  @override
  String get allSetTitle => 'Das war\'s schon!';

  @override
  String get startMeditating => 'Meditation starten';

  @override
  String get trackingPermissionTitle => 'Hilf uns, Intronauts zu verbessern';

  @override
  String get trackingPermissionBody =>
      'Deine Privatsphäre ist uns wichtig. Mithilfe anonymer Daten verstehen wir, wie Menschen Intronauts nutzen, und können die App für alle verbessern. Wir erfassen niemals persönliche Informationen und verkaufen deine Daten nicht.';

  @override
  String get trackingPermissionPrivacyNote =>
      'Deine Daten bleiben anonym und werden niemals an Dritte weitergegeben.';

  @override
  String get trackingPermissionAllow => 'Weiter';

  @override
  String get onboardingFirstMeditationTitle => 'Deine erste Meditation';

  @override
  String get onboardingFirstMeditationHook => 'Dein erster Moment der Ruhe.';

  @override
  String get onboardingFirstMeditationDuration => 'Etwas mehr als 2 Minuten';

  @override
  String get onboardingFirstMeditationSubtitle =>
      'Du musst nichts richtig machen. Lehn dich einfach zurück und höre zu.';

  @override
  String get onboardingFirstMeditationBegin => 'Starten';

  @override
  String get onboardingFirstMeditationSkip => 'Vielleicht später';

  @override
  String get onboardingFirstMeditationSkipShort => 'Überspringen';

  @override
  String get onboardingFirstMeditationDone =>
      'Das war\'s. Du hast gerade meditiert.';

  @override
  String get onboardingFirstMeditationContinue => 'Weiter';

  @override
  String get splashHeadline => 'Meditation leicht gemacht';

  @override
  String get splashSubtitle =>
      'Für immer kostenlos. Keine Werbung. Gemeinnützig.';

  @override
  String get splashBenefit1Subtitle =>
      'Entdecke stundenlange geführte Meditationen, Kurse für Fortgeschrittene und vieles mehr. Ohne Bezahlschranke.';

  @override
  String get splashBenefit2Subtitle =>
      'Bleib täglich motiviert, verfolge deinen Fortschritt und entwickle dauerhafte Gewohnheiten.';

  @override
  String get splashBenefit3Subtitle =>
      'Spenden machen unsere Arbeit möglich, damit alle Zugang zu Achtsamkeit haben – ganz ohne Werbung.';

  @override
  String get continueText => 'Weiter';

  @override
  String get setReminderB => 'Täglich erinnern';

  @override
  String get donationContinueToPayment => 'Weiter zur Zahlung';

  @override
  String get donationEmailLabel => 'E-Mail-Adresse';

  @override
  String get donationEmailHelper =>
      'Für deine Quittung und die Verwaltung deiner Spende.';

  @override
  String get donationEmailRequired =>
      'Gib deine E-Mail-Adresse ein, damit wir dir eine Quittung senden können.';

  @override
  String get donationEmailInvalid =>
      'Diese E-Mail-Adresse scheint nicht korrekt zu sein.';

  @override
  String emailTypoSuggestion(String email) {
    return 'Meintest du $email?';
  }

  @override
  String get emailTypoDialogTitle => 'Überprüfe deine E-Mail-Adresse';

  @override
  String emailTypoDialogTyped(String email) {
    return 'Du hast $email eingegeben.';
  }

  @override
  String get emailTypoUseSuggestion => 'Diese verwenden';

  @override
  String get emailTypoKeepTyped => 'Meine behalten';

  @override
  String get donationThankYouTitle => 'Danke für deine Unterstützung!';

  @override
  String get donationThankYouBody =>
      'Ihre Großzügigkeit trägt dazu bei, dass Medito kostenlos und für alle zugänglich bleibt. Wir sind Ihnen zutiefst dankbar für Ihren Beitrag zur weltweiten Verbreitung der Achtsamkeit.';

  @override
  String get donationVisitFoundation => 'Medito Foundation besuchen';

  @override
  String get donationContinue => 'Weiter';

  @override
  String get notNow => 'Jetzt nicht';

  @override
  String get helpTitle => 'Hilfe';

  @override
  String get meditationInterruptionTitle =>
      'Meditationen brechen unerwartet ab';

  @override
  String get meditationInterruptionContent =>
      'Dies liegt wahrscheinlich an den Einstellungen zur Akkuoptimierung Ihres Smartphones. Auf DontKillMyApp.com finden Sie genaue Anweisungen dazu, wie Sie sicherstellen können, dass Intronauts auf Ihrem Gerät ordnungsgemäß im Hintergrund läuft.';

  @override
  String get supportTitle => 'Ich möchte euch unterstützen';

  @override
  String get supportContent =>
      'Du kannst die Medito Foundation auf verschiedene Arten unterstützen';

  @override
  String get stopDonationTitle => 'Ich möchte meine monatliche Spende beenden';

  @override
  String get stopDonationContent =>
      'Öffne das Spendenportal. Du benötigst die E-Mail-Adresse, mit der du deine Spende eingerichtet hast';

  @override
  String get statsWrongTitle => 'Meine Statistiken stimmen nicht';

  @override
  String get statsWrongContent =>
      'Du kannst sie auf der Seite zum Bearbeiten deiner Statistiken anpassen.';

  @override
  String get contactUsContent =>
      'Wenn Sie Fragen haben, die auf dieser Seite nicht beantwortet werden, Feedback geben möchten oder Hilfe benötigen, versuchen Sie bitte, die App zu aktualisieren. Sollte das nicht helfen, wenden Sie sich bitte an uns. Wir helfen Ihnen gerne weiter!';

  @override
  String get contactUsActionText => 'Kontaktiere uns';

  @override
  String get downloadTracksTitle => 'So lädst du Titel herunter';

  @override
  String get downloadTracksContent =>
      'Um einen Titel herunterzuladen, starte die Wiedergabe und suche dann nach dem Download-Symbol (einem Abwärtspfeil) am unteren Rand des Player-Bildschirms – es ist das zweite Symbol.\\n\\nNach dem Herunterladen kannst du auf deine Titel zugreifen, indem du auf die Kachel „Downloads“ auf dem Startbildschirm tippst.“';

  @override
  String get openBatterySettingsText => 'DontKillMyApp.com besuchen';

  @override
  String get dontKillMyAppUrl => 'https://dontkillmyapp.com';

  @override
  String get goToDonationPortalText => 'Zum Spendenportal';

  @override
  String get editStatsActionText => 'Statistiken bearbeiten';

  @override
  String get donateViaDonationFormText => 'Über das Spendenformular spenden';

  @override
  String get donateViaPayPalText => 'Mit PayPal spenden';

  @override
  String get donateViaBankTransferText => 'Per Banküberweisung spenden';

  @override
  String get donationFormUrl => 'https://donate.meditofoundation.org';

  @override
  String get payPalDonationUrl => 'https://paypal.me/meditofoundation';

  @override
  String get bankTransferDetailsUrl =>
      'https://meditofoundation.org/about/bank-details';

  @override
  String get donationPortalUrl => 'https://bit.ly/3yFqVbM';

  @override
  String get contactFormBaseUrl => 'https://tally.so/r/wLGBaO';

  @override
  String get batteryOptimizationTitle =>
      'Dein Gerät verwendet eine zusätzliche Akkuoptimierung';

  @override
  String get batteryOptimizationDescription =>
      'Folge den Schritten und deaktiviere die Optimierungen, damit diese App reibungslos funktioniert';

  @override
  String get autoStartTitle => 'Autostart aktivieren';

  @override
  String get autoStartDescription =>
      'Folge den Schritten und aktiviere den automatischen Start dieser App';

  @override
  String get batteryOptimizationAlreadyDisabled =>
      'Die Akkuoptimierung ist für Intronauts bereits deaktiviert';

  @override
  String get donationRetentionTitle => 'Bitte überlege es dir noch einmal';

  @override
  String get donationRetentionMainMessage =>
      'Millionen Menschen verlassen sich auf Medito. Wir finanzieren uns ausschließlich durch Spenden.';

  @override
  String get donationRetentionBenefitsHeading =>
      'Deine Unterstützung hilft uns dabei:';

  @override
  String get donationRetentionBenefit1 =>
      'Regelmäßig neue Meditationsinhalte hinzuzufügen';

  @override
  String get donationRetentionBenefit2 =>
      'Neue Funktionen für ein besseres Nutzungserlebnis zu entwickeln';

  @override
  String get donationRetentionBenefit3 =>
      'Medito für alle kostenlos und zugänglich zu halten';

  @override
  String get donationRetentionFinancialMessage =>
      'Wir haben Verständnis dafür, wenn Sie sich in einer finanziellen Notlage befinden. Wenn Sie uns jedoch weiterhin unterstützen könnten – und sei es auch nur mit einem geringeren Betrag –, würde das einen großen Unterschied machen.';

  @override
  String get stayAsDonorButtonText => 'Weiterhin spenden';

  @override
  String get continueToCancellationButtonText => 'Weiter zur Kündigung';

  @override
  String get donationRetentionThankYouMessage =>
      'Danke! Deine fortlaufende Unterstützung bedeutet uns sehr viel und ermöglicht Millionen Menschen den Zugang zu Meditation.';

  @override
  String get errorNetworkMessage =>
      'Verbindung zum Server konnte nicht hergestellt werden';

  @override
  String get errorNoInternetMessage => 'Keine Internetverbindung';

  @override
  String get errorTimeoutMessage => 'Zeitüberschreitung bei der Verbindung';

  @override
  String get errorHostLookupMessage =>
      'Die Server von Intronauts sind nicht erreichbar. Prüfe, ob ein VPN, Werbeblocker oder privates DNS aktiv ist.';

  @override
  String get errorConnectTimeoutMessage =>
      'Zeitüberschreitung bei der Verbindung zu den Servern von Intronauts. Bitte versuche es erneut.';

  @override
  String get errorServerUnreachableMessage =>
      'Keine Verbindung zu den Servern von Intronauts möglich. Bitte versuche es später erneut.';

  @override
  String get errorUnauthorizedMessage =>
      'Sitzung abgelaufen – bitte melde dich erneut an';

  @override
  String get errorNotFoundMessage => 'Inhalt nicht gefunden';

  @override
  String get errorServerMessage =>
      'Serverfehler. Bitte versuche es später erneut';

  @override
  String get errorUnknownMessage =>
      'Etwas ist schiefgelaufen. Bitte versuche es erneut';

  @override
  String get inactiveEmailError =>
      'Diese E-Mail-Adresse kann aufgrund von Einschränkungen des E-Mail-Anbieters oder Zustellproblemen derzeit keine Nachrichten empfangen. Bitte versuche es mit einer anderen E-Mail-Adresse.';

  @override
  String get enableDndDuringMeditation =>
      'Smartphone während der Meditation stummschalten';

  @override
  String get zenMode => 'Zen-Modus';

  @override
  String get zenModeEnabledMessage =>
      'Statistiken werden in der gesamten App ausgeblendet';

  @override
  String get zenModeOn => 'An';

  @override
  String get zenModeOff => 'Aus';

  @override
  String get zenModeOffDescription => 'Show your practice stats.';

  @override
  String get zenModeOnDescription =>
      'Hide your practice stats throughout the app.';

  @override
  String get zenModeFootnote =>
      'Dein Fortschritt wird in beiden Fällen aufgezeichnet.';

  @override
  String get dndOn => 'An';

  @override
  String get dndOff => 'Aus';

  @override
  String get dndOnDescription =>
      '„Nicht stören“ einschalten, während eine Sitzung läuft, und danach wieder ausschalten. Wecker klingeln weiterhin.';

  @override
  String get dndOffDescription =>
      'Benachrichtigungen deines Telefons während der Sitzungen unverändert lassen.';

  @override
  String get dndFootnote =>
      'Benötigt unter Android Zugriff auf „Nicht stören“. Intronauts ändert die Einstellung nur während einer Sitzung.';

  @override
  String get dndAccessTitle => 'Zugriff auf „Nicht stören“ erlauben';

  @override
  String get dndAccessBody =>
      'Damit dein Telefon während der Meditation stumm bleibt, muss Android Intronauts Zugriff auf „Nicht stören“ gewähren. Suche auf dem nächsten Bildschirm Intronauts in der Liste, aktiviere den Zugriff und kehre dann zur App zurück.';

  @override
  String get mindClear => 'Klarer Geist';

  @override
  String get donateToMedito => 'Jetzt spenden';

  @override
  String get currency => 'Währung';

  @override
  String get custom => 'Eigener Betrag';

  @override
  String get payWithPaypal => 'Mit PayPal spenden';

  @override
  String get bankTransfer => 'Banküberweisung';

  @override
  String get changeCurrency => 'Währung ändern';

  @override
  String get chooseAmount => 'Betrag auswählen';

  @override
  String get otherPaymentMethods => 'Weitere Spendenmöglichkeiten';

  @override
  String get donationSecurityMessage =>
      'Alle Spenden werden sicher abgewickelt. Wir sind eine eingetragene gemeinnützige Organisation, die Meditation für alle zugänglich machen möchte.';

  @override
  String get donationImpactTitle => 'Deine Spende hilft uns dabei:';

  @override
  String get donationImpactPoints =>
      '• Neue kostenlose Meditationsinhalte zu erstellen\n• Die App werbefrei zu betreiben\n• Psychisches Wohlbefinden für alle zugänglich zu machen\n• Meditation für alle kostenlos zu halten';

  @override
  String get donationSecurityInfo =>
      'Wir verkaufen deine Daten nicht und handeln auch nicht damit.';

  @override
  String get foundationRegistrationInfo =>
      'Die Medito Foundation, auf Niederländisch Stichting Medito, ist eine in den Niederlanden eingetragene gemeinnützige Organisation.';

  @override
  String get foundationContactInfo =>
      'KvK-Nummer: 75284251\nRSIN: 860222627\nE-Mail: hello@meditofoundation.org';

  @override
  String get redirectingToSecurePayment =>
      'Weiterleitung zu einer sicheren Zahlungsseite...';

  @override
  String get couldNotOpenDonationPage =>
      'Die Spendenseite konnte nicht geöffnet werden.';

  @override
  String get monthlyDonation => 'Monatlich';

  @override
  String get singleDonation => 'Einmalig';

  @override
  String get monthlyDonationImpact =>
      '10 € pro Monat können Hunderten Menschen Meditation näherbringen und helfen, Depressionen und Ängsten entgegenzuwirken.';

  @override
  String get oneTimeDonationImpact =>
      'Deine Spende unterstützt direkt kostenlose Achtsamkeitsangebote und schenkt Tausenden Menschen schon heute mehr Ruhe.';

  @override
  String get donationSuccessful => 'Spende erfolgreich!';

  @override
  String get completePaymentInForm =>
      'Schließe die Zahlung im Formular unten ab';

  @override
  String get pleaseCompletePayment =>
      'Bitte schließe deine Zahlung im sicheren Formular ab';

  @override
  String get processingDonation => 'Deine Spende wird verarbeitet...';

  @override
  String get thankYouForSupport => 'Danke für deine Unterstützung!';

  @override
  String get tapAmountToStart =>
      'Tippe oben auf einen Betrag, um deine Spende zu starten';

  @override
  String get impactCardHelpMessage =>
      'Ermögliche Millionen Menschen weltweit den Zugang zu kostenloser Meditation';

  @override
  String get impactCardTestimonial =>
      '\"Medito hat mir durch eine sehr schwere Zeit in meinem Leben geholfen\" – eine Person, die mit Medito meditiert';

  @override
  String get favorites => 'Favoriten';

  @override
  String get noFavoriteTracksYet => 'Noch keine favorisierten Titel';

  @override
  String get noFavoritePacksYet => 'Noch keine favorisierten Pakete';

  @override
  String get noFavoritesYet => 'Noch keine Favoriten';

  @override
  String get addItemsToFavoritesMessage =>
      'Füge Favoriten hinzu, damit sie hier angezeigt werden.';

  @override
  String get all => 'Alle';

  @override
  String get tracks => 'Titel';

  @override
  String get packs => 'Pakete';

  @override
  String get shopTitle => 'Shop';

  @override
  String get emailExistsDialogTitle => 'Bestehendes Konto gefunden';

  @override
  String get emailExistsDialogMessage =>
      'Du scheinst dich schon einmal mit einer E-Mail-Adresse angemeldet zu haben. Möchtest du dich erneut mit deiner E-Mail-Adresse anmelden?';

  @override
  String get emailExistsContinueNewAccount => 'Weiter';

  @override
  String get emailExistsSignInWithEmail => 'Mit E-Mail anmelden';

  @override
  String get emailMismatchDialogTitle => 'Andere E-Mail';

  @override
  String get emailMismatchDialogMessage =>
      'Dieses Smartphone war zuvor mit einer anderen E-Mail-Adresse angemeldet. Falls es sich dabei um Ihr Konto handelt, kehren Sie zurück und verwenden Sie diese E-Mail-Adresse. Andernfalls fahren Sie fort, um ein neues Konto zu erstellen. Ihr bisheriger Meditationsfortschritt bleibt mit der ursprünglichen E-Mail-Adresse erhalten.';

  @override
  String get emailMismatchStartNewAccount => 'Weiter';

  @override
  String get emailMismatchGoBack => 'Zurück';

  @override
  String get analyticsTrackingTitle => 'Datenerfassung';

  @override
  String get analyticsTrackingContent =>
      'Wir erfassen Nutzungsdaten und bestimmte Kennungen (etwa eine Benutzer-ID und, soweit erlaubt, Geräte- oder Werbekennungen), um die App zu verbessern und zu verstehen, wie ihre Funktionen genutzt werden. Du kannst die Nutzungsanalyse jederzeit deaktivieren. Weitere Informationen findest du in unserer Datenschutzerklärung.';

  @override
  String get turnOffAnalyticsText => 'Nutzungsanalyse deaktivieren';

  @override
  String get turnOnAnalyticsText => 'Nutzungsanalyse aktivieren';

  @override
  String get analyticsDisabledMessage => 'Nutzungsanalyse wurde deaktiviert';

  @override
  String get analyticsEnabledMessage => 'Nutzungsanalyse wurde aktiviert';

  @override
  String get iosTrackingDialogTitle => 'Datenerfassung';

  @override
  String get iosTrackingDialogContent =>
      'Dadurch wird die Nutzungsanalyse in der App deaktiviert. Wir erfassen möglicherweise bestimmte Kennungen (z. B. Benutzer-ID und, soweit erlaubt, Geräte- oder Werbe-IDs), um die Nutzung zu messen und Funktionen zu verbessern. Du kannst die Tracking-Berechtigungen auch in den iOS-Einstellungen unter Datenschutz & Sicherheit > Tracking verwalten.';

  @override
  String get androidTrackingDialogContent =>
      'Dadurch wird die Nutzungsanalyse in der App deaktiviert. Wir erfassen möglicherweise bestimmte Kennungen (z. B. Benutzer-ID und, soweit erlaubt, Geräte- oder Werbe-IDs), um die Nutzung zu messen und Funktionen zu verbessern.';

  @override
  String get iosTrackingDialogCancel => 'Abbrechen';

  @override
  String get iosTrackingDialogDisable => 'Tracking deaktivieren';

  @override
  String get newProductLabel => 'NEU';

  @override
  String get packsSectionHeader => 'Pakete';

  @override
  String get tracksSectionHeader => 'Titel';

  @override
  String get noResultsFound => 'Keine Ergebnisse für deine Suche gefunden';

  @override
  String get consistencyScoreInfoTitle => 'Beständigkeitswert';

  @override
  String get consistencyScoreInfoMessage =>
      'Your consistency score reflects how regularly you\'ve meditated since you started. Recent days carry more weight.';

  @override
  String get accountDeletionInitiated =>
      'Die Kontolöschung wurde eingeleitet. Bitte schließe die Schritte in deinem Browser ab.';

  @override
  String get reportError => 'Fehler melden';

  @override
  String get errorReportedMessage => 'Danke, deine Meldung wurde gesendet.';

  @override
  String get language => 'Sprache';

  @override
  String get languageSubtitle => 'App-Sprache ändern';

  @override
  String get selectLanguage => 'Sprache auswählen';

  @override
  String get systemLanguage => 'System';

  @override
  String get english => 'English';

  @override
  String get german => 'Deutsch';

  @override
  String get spanish => 'Español (beta)';

  @override
  String get reportTrack => 'Titel melden';

  @override
  String get reportForThisTrack => 'Meldung zu diesem Titel';

  @override
  String get reportAtCurrentPosition => 'Meldung bei';

  @override
  String reportTrackDescription(String trackTitle) {
    return 'Problem mit \"$trackTitle\" melden';
  }

  @override
  String get reportDialogQuestion => 'Was möchtest du melden?';

  @override
  String get reportDialogHelpLink =>
      'Bitte prüfe auf der Hilfeseite, ob dein Problem dort bereits behandelt wird';

  @override
  String get helpPage => 'Hilfe';

  @override
  String get storageReadError =>
      'Daten konnten nicht aus dem lokalen Speicher gelesen werden';

  @override
  String get accountInactiveError =>
      'Diese E-Mail-Adresse kann aufgrund von Einschränkungen des E-Mail-Anbieters oder Zustellproblemen derzeit keine Nachrichten empfangen. Bitte versuche es mit einer anderen E-Mail-Adresse.';

  @override
  String get rateLimitError => 'Etwas ist schiefgelaufen';

  @override
  String get backgroundSoundNone => 'Keine';

  @override
  String get customAmount => 'Eigener Betrag';

  @override
  String get debugInfoLabel => 'Debug-Informationen';

  @override
  String get writeBelowThisLine =>
      '--- Bitte unterhalb dieser Linie schreiben ---';

  @override
  String get fieldRequiredError => 'Dieses Feld ist erforderlich';

  @override
  String get invalidEmailError => 'Bitte gib eine gültige E-Mail-Adresse ein.';

  @override
  String get invalidInputError => 'Ungültige Eingabe';

  @override
  String get connectivityErrorMessage =>
      'Stelle sicher, dass du mit dem Internet verbunden bist, um Intronauts zu nutzen';

  @override
  String get timeoutErrorMessage =>
      'Hoppla! Es scheint ein Fehler aufgetreten zu sein. Falls das Problem weiterhin besteht, schließe die App und versuche es erneut.';

  @override
  String get anErrorOccurredMessage =>
      'Es ist ein unbekannter Fehler aufgetreten. Entweder liegen bei uns Probleme vor oder du bist offline.';

  @override
  String get reminderNotificationTitle => 'Ein Moment für deine Praxis';

  @override
  String get reminderNotificationBody =>
      'Atme einen Moment und spüre, wie es dir geht.';

  @override
  String get helpLegalSection => 'Hilfe';

  @override
  String get supportCommunitySection => 'Unterstützung & Gemeinschaft';

  @override
  String get customizationSection => 'Anpassung';

  @override
  String get addHomeScreenWidget => 'Widget zum Startbildschirm hinzufügen';

  @override
  String get themeTitle => 'Erscheinungsbild';

  @override
  String get appIconTitle => 'App-Symbol';

  @override
  String get appIconDefault => 'Standard';

  @override
  String get appIconNearBlack => 'Dunkel';

  @override
  String get appIconDusk => 'Abenddämmerung';

  @override
  String get appIconPurple => 'Violett';

  @override
  String get appIconClassic => 'Klassisch';

  @override
  String get appIconBlush => 'Rosé';

  @override
  String get appIconOcean => 'Ozean';

  @override
  String get appIconForest => 'Wald';

  @override
  String get appIconPink => 'Gold';

  @override
  String get appIconChanged => 'App-Symbol aktualisiert. Neustart...';

  @override
  String get systemTheme => 'System';

  @override
  String get systemThemeDescription => 'Folgt der Einstellung deines Geräts';

  @override
  String get lightTheme => 'Hell';

  @override
  String get darkTheme => 'Dunkel';

  @override
  String get selectTheme => 'Erscheinungsbild auswählen';

  @override
  String get processing => 'Wird verarbeitet...';

  @override
  String get thankYouForDonationMessage =>
      'Danke für deine Spende! Deine Unterstützung hilft uns, unsere Arbeit fortzusetzen.';

  @override
  String get paymentCancelled => 'Zahlung abgebrochen';

  @override
  String get processingPayment => 'Zahlung wird verarbeitet...';

  @override
  String get preparingDonation => 'Spende wird vorbereitet...';

  @override
  String get thisMayTakeAMoment => 'Das kann einen Moment dauern';

  @override
  String paymentSuccessMessage(String amount, String currency) {
    return 'Zahlung erfolgreich! Danke für deine Spende von $amount $currency.';
  }

  @override
  String paymentFailedMessage(String paymentIntentId) {
    return 'Zahlung fehlgeschlagen. Zahlungsauftrags-ID: $paymentIntentId';
  }

  @override
  String get paymentCancelledMessage => 'Die Zahlung wurde abgebrochen.';

  @override
  String get newMessageFallback => 'Neue Nachricht';

  @override
  String get viewAction => 'Anzeigen';

  @override
  String get thankYouForYourSupport => 'Danke für deine Unterstützung';

  @override
  String get donorSupportMessage =>
      'Dank Menschen wie dir können wir weiterhin allen Zugang zu Achtsamkeit ermöglichen.';

  @override
  String get donationInfoTitle => 'Warum du diesen Hinweis siehst';

  @override
  String get donationInfoMessage =>
      'Manchmal wissen wir nicht, wann jemand gespendet hat. Wir überlegen gerade, wie wir das verbessern können. Du kannst diese Meldung für eine Weile ausblenden, wenn du bereits gespendet hast.';

  @override
  String get hideForNow => 'Ich habe bereits gespendet';

  @override
  String get donationAskHiddenMessage =>
      'Spendenaufruf für 30 Tage ausgeblendet';

  @override
  String get dailyReminders => 'Tägliche Erinnerungen';

  @override
  String get turnOnReminders => 'Erinnerungen aktivieren';

  @override
  String get reminderPromptDismissedMessage =>
      'Du kannst Erinnerungen in den Einstellungen ein- oder ausschalten';

  @override
  String get reminderDay1TitleVar1 => 'Dein Kissen ist noch da';

  @override
  String get reminderDay1BodyVar1 => 'Eine Minute reicht, wann immer du magst.';

  @override
  String get reminderDay1TitleVar2 => 'Hol tief Luft';

  @override
  String get reminderDay1BodyVar2 => 'Atme langsam ein und wieder aus.';

  @override
  String get reminderDay1TitleVar3 => 'Ein Moment für dich';

  @override
  String get reminderDay1BodyVar3 =>
      'Spüre, wie es dir geht, ohne etwas zu ändern.';

  @override
  String get reminderDay1TitleVar4 => 'Mach Raum für Ruhe';

  @override
  String get reminderDay1BodyVar4 =>
      'Wenn du magst, sitz einen Moment in Stille.';

  @override
  String get reminderDay1TitleVar5 => 'Ein Atemzug nach dem anderen';

  @override
  String get reminderDay1BodyVar5 =>
      'Beginne mit einem Atemzug, ganz ohne Eile.';

  @override
  String get reminderDay2TitleVar1 => 'Deine Praxis ist für dich da';

  @override
  String get reminderDay2BodyVar1 => 'Zurückkommen ist die Praxis.';

  @override
  String get reminderDay2TitleVar2 => 'Ein Moment Pause';

  @override
  String get reminderDay2BodyVar2 =>
      'Eine kurze Übung ist da, wann immer dir danach ist.';

  @override
  String get reminderDay2TitleVar3 => 'Folge deinem Atem';

  @override
  String get reminderDay2BodyVar3 => 'Spüre, wie die Luft ein- und ausströmt.';

  @override
  String get reminderDay2TitleVar4 => 'Etwas Zeit mit dir';

  @override
  String get reminderDay2BodyVar4 =>
      'Ein paar stille Minuten, in deinem Tempo.';

  @override
  String get reminderDay2TitleVar5 => 'Komm, wie du bist';

  @override
  String get reminderDay2BodyVar5 =>
      'Du brauchst nichts Besonderes, um dich hinzusetzen.';

  @override
  String get reminderDay3TitleVar1 => 'Jeder Ort passt';

  @override
  String get reminderDay3BodyVar1 =>
      'Ein Stuhl, das Kissen oder die Bettkante: Du entscheidest.';

  @override
  String get reminderDay3TitleVar2 => 'Eine kleine Pause';

  @override
  String get reminderDay3BodyVar2 => 'Halte kurz inne und atme.';

  @override
  String get reminderDay3TitleVar3 => 'Ohne Eile';

  @override
  String get reminderDay3BodyVar3 =>
      'Fang mit einer Minute an und schau, wie es geht.';

  @override
  String get reminderDay3TitleVar4 => 'Lass die Schultern sinken';

  @override
  String get reminderDay3BodyVar4 =>
      'Spüre das Gewicht deines Körpers und atme ruhig.';

  @override
  String get reminderDay3TitleVar5 => 'Hier und jetzt';

  @override
  String get reminderDay3BodyVar5 =>
      'Nimm wahr, was gerade da ist, ohne zu urteilen.';

  @override
  String get reminderDay4Title => 'Kleine Schritte';

  @override
  String get reminderDay4Body => 'Eine kurze Übung ist auch Praxis.';

  @override
  String get reminderDay5Title => 'Ein Moment zum Zurückkommen';

  @override
  String get reminderDay5Body =>
      'Setz dich, wann du magst, und schau, was da ist.';

  @override
  String get reminderDay6Title => 'Die Tür steht offen';

  @override
  String get reminderDay6Body =>
      'Komm zurück, wann du magst. Nichts nachzuholen.';

  @override
  String get reminderDay7Title => 'Atme durch';

  @override
  String get reminderDay7Body => 'Ein stiller Moment ganz für dich allein.';

  @override
  String get reminderDay8Title => 'Fang dort an, wo du bist';

  @override
  String get reminderDay8Body => 'Ein achtsamer Atemzug ist ein guter Anfang.';

  @override
  String get reminderDay9Title => 'Finde deine Mitte';

  @override
  String get reminderDay9Body =>
      'Richte deine Aufmerksamkeit einen Moment auf den Atem.';

  @override
  String get reminderDay10Title => 'Lausche der Stille';

  @override
  String get reminderDay10Body =>
      'Schließ die Augen und nimm die Geräusche um dich wahr.';

  @override
  String get reminderDay11Title => 'Eine freundliche Pause';

  @override
  String get reminderDay11Body =>
      'Halte inne, atme und spüre, wie es dir geht.';

  @override
  String get reminderDay12Title => 'Ein ruhiger Moment';

  @override
  String get reminderDay12Body =>
      'Etwas stille Zeit wartet auf dich, wann immer du magst.';

  @override
  String get reminderDay13Title => 'Ganz sanft';

  @override
  String get reminderDay13Body =>
      'Sitz ein paar Minuten und lass deinen Körper ruhen.';

  @override
  String get reminderDay14Title => 'Dein Raum ist noch da';

  @override
  String get reminderDay14Body => 'Deine Praxis läuft dir nicht davon.';

  @override
  String get reminderDay15Title => 'Wir pausieren die Erinnerungen';

  @override
  String get reminderDay15Body =>
      'Vorerst kommen keine weiteren Erinnerungen. Deine Praxis bleibt da.';

  @override
  String get reminderDay30Title => 'Eine leise Einladung';

  @override
  String get reminderDay30Body =>
      'Wenn dir nach einem Moment Stille ist: Wir sind da.';

  @override
  String get repeatModeNormal => 'Normal';

  @override
  String get repeatModeOnce => 'Einmal wiederholen';

  @override
  String get repeatModeForever => 'Endlos wiederholen';

  @override
  String get repeatModeOff => 'Aus';

  @override
  String get repeatModeOffDescription => 'Einmal abspielen, dann beenden.';

  @override
  String get repeatModeOnceDescription => 'Zweimal abspielen, dann beenden.';

  @override
  String get repeatModeForeverDescription =>
      'Weiter abspielen, bis du stoppst.';

  @override
  String get addSession => 'Sitzung hinzufügen';

  @override
  String get deleteSessionTitle => 'Sitzung löschen';

  @override
  String get deleteSessionConfirmation =>
      'Delete this session from your practice history?';

  @override
  String get deleteSessionError => 'Sitzung konnte nicht gelöscht werden.';

  @override
  String get date => 'Datum';

  @override
  String get time => 'Uhrzeit';

  @override
  String get selectDate => 'Datum auswählen';

  @override
  String get singleDay => 'Einzelner Tag';

  @override
  String get dateRange => 'Zeitraum';

  @override
  String get startDate => 'Startdatum';

  @override
  String get endDate => 'Enddatum';

  @override
  String get endDateBeforeStartError =>
      'Das Enddatum darf nicht vor dem Startdatum liegen';

  @override
  String get selectTime => 'Uhrzeit auswählen';

  @override
  String get durationInMinutes => 'Dauer (Minuten)';

  @override
  String get minutes => 'Minuten';

  @override
  String get optional => 'Optional';

  @override
  String get morningMeditation => 'Morgenmeditation';

  @override
  String get afternoonMeditation => 'Nachmittagsmeditation';

  @override
  String get eveningMeditation => 'Abendmeditation';

  @override
  String get nightMeditation => 'Nachtmeditation';

  @override
  String get add => 'Hinzufügen';

  @override
  String get addedManually => 'Manuell hinzugefügt';

  @override
  String get manuallyAddedSession => 'Manuell hinzugefügte Sitzung';

  @override
  String get addSessionExplanation =>
      'Wenn du eine Meditationssitzung außerhalb der App absolviert hast, kannst du sie hier hinzufügen, um sie in deinen Statistiken zu erfassen.';

  @override
  String get cannotAddFutureSession =>
      'Sitzungen in der Zukunft können nicht hinzugefügt werden';

  @override
  String get completedAt => 'Abgeschlossen am';

  @override
  String get upNextTitle => 'Weitermachen';

  @override
  String upNextProgress(int completed, int total) {
    return '$completed von $total';
  }

  @override
  String upNextPackCompletedTitle(String packTitle) {
    return 'Du hast $packTitle abgeschlossen';
  }

  @override
  String upNextPackCompletedSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sitzungen abgeschlossen',
      one: '1 Sitzung abgeschlossen',
    );
    return '$_temp0';
  }

  @override
  String get upNextPackCompletedCta => 'Nächstes Paket starten';

  @override
  String upNextPackCompletedCtaNamed(String packTitle) {
    return '$packTitle starten';
  }

  @override
  String get upNextPathCompletedTitle =>
      'Du hast jedes Paket der Reihe abgeschlossen';

  @override
  String get upNextPathCompletedSubtitle =>
      'Stöbere in der Bibliothek, um zu finden, was als Nächstes kommt.';

  @override
  String upNextNextPackPinnedSnack(String packTitle) {
    return '$packTitle ist auf der Startseite bereit';
  }

  @override
  String upNextSessionCount(int current, int total) {
    return 'Sitzung $current von $total';
  }

  @override
  String get manageDefaults => 'Voreinstellungen verwalten';

  @override
  String get defaults => 'Voreinstellungen';

  @override
  String get defaultGuideName => 'Bevorzugte Stimme';

  @override
  String get defaultDuration => 'Bevorzugte Dauer';

  @override
  String get defaultGuideNameCleared => 'Bevorzugte Stimme zurückgesetzt';

  @override
  String get defaultDurationCleared => 'Bevorzugte Dauer zurückgesetzt';

  @override
  String get notSet => 'Nicht festgelegt';

  @override
  String get defaultsNote =>
      'Diese Voreinstellungen entsprechen deiner letzten Auswahl bei einem Titel. Die Startseite verwendet sie, um den Auswahlbildschirm zu überspringen, wenn du ein Paket fortsetzt.';

  @override
  String get session => 'Sitzung';

  @override
  String get sessions => 'Sitzungen';

  @override
  String get play => 'Abspielen';

  @override
  String get pause => 'Pause';

  @override
  String get skipBackward10Seconds => '10 Sekunden zurückspringen';

  @override
  String get skipForward10Seconds => '10 Sekunden vorspringen';

  @override
  String get repeat => 'Wiederholen';

  @override
  String get close => 'Schließen';

  @override
  String get downloadAudio => 'Audio herunterladen';

  @override
  String get deleteDownload => 'Download löschen';

  @override
  String get playbackSpeed => 'Wiedergabegeschwindigkeit';

  @override
  String get speedReset => 'Zurücksetzen';

  @override
  String get backgroundSoundsSection => 'Klänge';

  @override
  String get reportIssue => 'Problem melden';

  @override
  String get refresh => 'Aktualisieren';

  @override
  String get upNext => 'Weitermachen';

  @override
  String get dismiss => 'Schließen';

  @override
  String get donationInfo => 'Spendeninformationen';

  @override
  String get clearSearch => 'Suche leeren';

  @override
  String get saveJournalEntry => 'Tagebucheintrag speichern';

  @override
  String get clearDefault => 'Bevorzugte Stimme zurücksetzen';

  @override
  String get lockedContent => 'Gesperrt';

  @override
  String get yourPathExplainerText =>
      'Lerne Meditation Minute für Minute. Mit deiner Erfahrung werden die Sitzungen länger.';

  @override
  String get yourPathExplainerSwipeHint =>
      'Wische nach links, um zu überspringen oder das Paket zu öffnen.';

  @override
  String get onboardingExperienceQuestion => 'Hast du schon einmal meditiert?';

  @override
  String get onboardingExperienceSubtext =>
      'So können wir dir den passenden Einstieg zeigen.';

  @override
  String get onboardingExperienceNever => 'Noch nie ausprobiert';

  @override
  String get onboardingExperienceALittle => 'Ab und zu ein wenig';

  @override
  String get onboardingExperienceRegular => 'Ich meditiere regelmäßig';

  @override
  String get onboardingIntentQuestion => 'Was erhoffst du dir von Intronauts?';

  @override
  String get onboardingIntentSubtext =>
      'Wähle aus, was gerade am besten zu dir passt.';

  @override
  String get onboardingIntentLearn => 'Lernen, wie man richtig meditiert';

  @override
  String get onboardingIntentHabit => 'Eine regelmäßige Routine entwickeln';

  @override
  String get onboardingIntentStress =>
      'Besser mit Stress, Schlafproblemen oder Gefühlen umgehen';

  @override
  String get onboardingStep1of2 => '1 von 2';

  @override
  String get onboardingStep2of2 => '2 von 2';

  @override
  String get onboardingAttributionQuestion =>
      'Wie hast du von Intronauts erfahren?';

  @override
  String get onboardingAttributionSubtext =>
      'So können wir mehr Menschen erreichen, die Intronauts brauchen.';

  @override
  String get onboardingAttributionGoogleAd => 'Google-Anzeige';

  @override
  String get onboardingAttributionSocialAd =>
      'Werbung auf Instagram oder Facebook';

  @override
  String get onboardingAttributionFriend =>
      'Durch eine Empfehlung im Freundeskreis';

  @override
  String get onboardingAttributionTherapist =>
      'Durch eine therapeutische oder medizinische Fachkraft';

  @override
  String get onboardingAttributionAppStore => 'App Store';

  @override
  String get onboardingAttributionPlayStore => 'Play Store';

  @override
  String get onboardingAttributionOther => 'Sonstiges';

  @override
  String get onboardingAttributionOtherLabel => 'Auf einem anderen Weg?';

  @override
  String get onboardingAttributionOtherHint =>
      'Erzähle uns, wo du von uns gehört hast';

  @override
  String get onboardingResultLearnHeading => 'Du bist hier genau richtig.';

  @override
  String get onboardingResultLearnBody =>
      'Wir fangen mit nur einer Minute an und steigern uns dann langsam. Du brauchst keine Vorkenntnisse – komm einfach vorbei.';

  @override
  String get onboardingResultEaseInHeading => 'Schön, dass du da bist.';

  @override
  String get onboardingResultEaseInBody =>
      'Wir werden dich mit kurzen, aufeinander aufbauenden Einheiten wieder langsam heranführen. Mach in dem Tempo weiter, das dir am besten passt.';

  @override
  String get onboardingResultPracticeHeading => 'Willkommen bei Intronauts.';

  @override
  String get onboardingResultPracticeBody =>
      'Deine tägliche Meditation hilft dir, dranzubleiben. Jeden Tag wartet eine neue Sitzung auf dich.';

  @override
  String get onboardingResultCta => 'Loslegen';

  @override
  String get addToFavorites => 'Zu Favoriten hinzufügen';

  @override
  String get addedToFavorites => 'Zu Favoriten hinzugefügt';

  @override
  String get removedFromFavorites => 'Aus Favoriten entfernt';

  @override
  String get removeFromFavorites => 'Aus Favoriten entfernen';

  @override
  String get openPack => 'Paket öffnen';

  @override
  String get yourPathAllDone => 'Alle Sitzungen abgeschlossen';

  @override
  String get connectionErrorTitle =>
      'Die Bezahlschranke konnte nicht geladen werden';

  @override
  String get connectionErrorMessage =>
      'Bitte prüfe deine Verbindung und versuche es erneut.';

  @override
  String get tryAgainButton => 'Erneut versuchen';

  @override
  String get closeButton => 'Schließen';

  @override
  String get markAllComplete => 'Alle als abgeschlossen markieren';

  @override
  String get markAllIncomplete => 'Alle als nicht abgeschlossen markieren';

  @override
  String get markTrackComplete => 'Als abgeschlossen markieren';

  @override
  String get markTrackIncomplete => 'Als nicht abgeschlossen markieren';

  @override
  String get accountPromptTitle => 'Sichere deinen Fortschritt';

  @override
  String get accountPromptBody =>
      'Add your email to take your practice history to a new phone.';

  @override
  String get accountPromptCta => 'Fortschritt speichern';

  @override
  String donateAmountPerMonth(String amount) {
    return '$amount/Monat spenden';
  }

  @override
  String get donateWithApplePayPrefix => 'Spenden mit';

  @override
  String get donateOtherAmount => 'Anderer Betrag';

  @override
  String get donateMostPopular => 'Am beliebtesten';

  @override
  String get donateMonthlyDisclosure =>
      'Monatlich, jederzeit kündbar. Sichere Zahlung über Stripe.';

  @override
  String get tagSleep => 'Schlaf';

  @override
  String get tagStress => 'Stress';

  @override
  String get tagAnxiety => 'Angst';

  @override
  String get tagLowMood => 'Niedergeschlagenheit';

  @override
  String get tagFocus => 'Fokus';

  @override
  String get tagCalm => 'Ruhe';

  @override
  String get tagSelfCompassion => 'Selbstmitgefühl';

  @override
  String get tagGratitude => 'Dankbarkeit';

  @override
  String get tagEmotions => 'Schwierige Gefühle';

  @override
  String get tagPain => 'Schmerz';

  @override
  String get tagConfidence => 'Selbstvertrauen';

  @override
  String get tagRelationships => 'Beziehungen';

  @override
  String get tagGrief => 'Trauer';

  @override
  String get tagHabitBuilding => 'Gewohnheiten aufbauen';

  @override
  String get tagBreathing => 'Atmung';

  @override
  String get tagBodyScan => 'Bodyscan';

  @override
  String get tagLovingKindness => 'Liebende Güte';

  @override
  String get tagOpenAwareness => 'Offenes Gewahrsein';

  @override
  String get tagVisualization => 'Visualisierung';

  @override
  String get tagMantra => 'Mantra';

  @override
  String get tagWalking => 'Gehmeditation';

  @override
  String get tagReflection => 'Reflexion';

  @override
  String get tagSound => 'Klang';

  @override
  String get tagGuidedMeditation => 'Geführte Meditation';

  @override
  String get tagTalk => 'Vorträge';

  @override
  String get tagSleepStory => 'Einschlafgeschichten';

  @override
  String get tagMusic => 'Musik';

  @override
  String get tagNatureSounds => 'Naturklänge';

  @override
  String get tagCourseLesson => 'Kurslektionen';

  @override
  String get tagBeginners => 'Für Anfänger';

  @override
  String get tagExperienced => 'Erfahrene';

  @override
  String get tagTeensStudents => 'Jugendliche & Studierende';

  @override
  String get tagTeachers => 'Lehrkräfte';

  @override
  String get tagWorkplace => 'Arbeit';

  @override
  String get tagKids => 'Kinder';

  @override
  String get tagMorning => 'Morgen';

  @override
  String get tagEvening => 'Abend';

  @override
  String get tagSos => 'SOS';

  @override
  String get tagOnTheGo => 'Unterwegs';

  @override
  String get tagCrisis => 'Krisenzeiten';

  @override
  String get tagSpanish => 'Español';

  @override
  String get tagNoTracks => 'Noch keine Sitzungen mit diesem Tag';

  @override
  String get sessionBells => 'Sitzungsglocken';

  @override
  String get sessionBellsDescription =>
      'Eine Glocke am Anfang, in der Mitte und am Ende';

  @override
  String get upNextStartHere => 'Hier beginnen';

  @override
  String get removeFromHomeShort => 'Entfernen';

  @override
  String get removeFromHome => 'Von der Startseite entfernen';

  @override
  String get removedFromHome => 'Von der Startseite entfernt.';

  @override
  String get packStart => 'Starten';

  @override
  String get packContinue => 'Fortsetzen';

  @override
  String get packAddedToHome =>
      'Zur Startseite hinzugefügt, damit du dort weitermachen kannst, wo du aufgehört hast.';

  @override
  String get shopSubtitle =>
      'Jeder Kauf hilft, Medito für alle kostenlos zu halten.';

  @override
  String get shopAllCollection => 'Alle';

  @override
  String shopFromPrice(String price) {
    return 'Ab $price';
  }

  @override
  String get shopSoldOut => 'Ausverkauft';

  @override
  String get shopAddToBag => 'In den Warenkorb';

  @override
  String get shopAddedToBag => 'Zum Warenkorb hinzugefügt';

  @override
  String get shopSelectSize => 'Größe auswählen';

  @override
  String get shopColour => 'Farbe';

  @override
  String get shopSize => 'Größe';

  @override
  String get shopOption => 'Option';

  @override
  String get shopBagTitle => 'Dein Warenkorb';

  @override
  String get shopBagEmpty => 'Dein Warenkorb ist leer';

  @override
  String get shopBagEmptyBody =>
      'Alles, was du hinzufügst, wartet hier, bis du bereit bist.';

  @override
  String get shopBrowse => 'Shop durchstöbern';

  @override
  String get shopSubtotal => 'Zwischensumme';

  @override
  String get shopShippingNote =>
      'Versand und Steuern werden an der Kasse berechnet.';

  @override
  String get shopCheckout => 'Zur Kasse';

  @override
  String get shopCheckoutPrompt => 'Hast du deine Bestellung schon aufgegeben?';

  @override
  String get shopClearBag => 'Warenkorb leeren';

  @override
  String get shopSupportNote =>
      'Medito ist gemeinnützig. Jeder Kauf unterstützt kostenlose Meditation für alle.';

  @override
  String get shopLoadError => 'Wir konnten den Shop gerade nicht laden.';

  @override
  String get shopOpenInBrowser => 'Im Browser öffnen';

  @override
  String get shopRemoveItem => 'Entfernen';

  @override
  String get shopIncreaseQuantity => 'Menge erhöhen';

  @override
  String get shopDecreaseQuantity => 'Menge verringern';

  @override
  String get shopViewBag => 'Warenkorb ansehen';

  @override
  String get shopMoreDetails => 'Details';

  @override
  String shopBagItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Artikel',
      one: '1 Artikel',
    );
    return '$_temp0';
  }

  @override
  String get shopSeeAll => 'Alle ansehen';

  @override
  String get shopAddOnsTitle => 'Noch eine Kleinigkeit dazu';

  @override
  String get shopSizeGuide => 'Größentabelle';

  @override
  String get shopSizeChartNote =>
      'Flach gemessene Kleidungsmaße vom Lieferanten. Sie können um bis zu 5 cm (2 in) abweichen, vergleiche sie also mit einem T-Shirt, das du besitzt.';

  @override
  String get shopMeasureLength => 'Länge';

  @override
  String get shopMeasureWidth => 'Breite';

  @override
  String get shopMeasureSleeve => 'Ärmel';

  @override
  String get shopInches => 'in';

  @override
  String get shopCentimetres => 'cm';

  @override
  String get timerTitle => 'Timer';

  @override
  String get timerModeStopwatch => 'Stoppuhr';

  @override
  String get timerHoursLabel => 'Stunden';

  @override
  String get timerMinutesLabel => 'Minuten';

  @override
  String get timerStopwatchCaption =>
      'Die Uhr zählt von null aufwärts, bis zu 5 Stunden. Tippe auf „Sitzung beenden“, wenn du fertig bist, und deine Sitzung wird gespeichert.';

  @override
  String get timerStart => 'Starten';

  @override
  String get timerEndSession => 'Sitzung beenden';

  @override
  String get timerElapsed => 'vergangen';

  @override
  String get timerTooShort =>
      'Sitzungen unter einer Minute werden nicht gespeichert';

  @override
  String timerHistoryTitle(String duration) {
    return 'Timer · $duration';
  }

  @override
  String timerPresetSemantics(int minutes) {
    return '$minutes Minuten';
  }

  @override
  String get soundNeedsConnection =>
      'Nicht heruntergeladen. Zum Abspielen verbinden';

  @override
  String get timerStopwatchTitle => 'Sitze, so lange du möchtest';

  @override
  String get openTimer => 'Timer öffnen';

  @override
  String get returnsHomeLabel => 'You\'ve returned';

  @override
  String returnsHomeCaption(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'times to your practice',
      one: 'time to your practice',
    );
    return '$_temp0';
  }

  @override
  String get returnsLabel => 'Returns';

  @override
  String get projectedReturnsLabel => 'New returns total';

  @override
  String returnsCompletion(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      one: 'once',
    );
    return 'You\'ve returned $_temp0';
  }

  @override
  String get returnedHeadline => 'You came back.';

  @override
  String returnedAfterPause(int count) {
    return '$count days passed. That\'s okay: coming back is exactly what we\'re practicing.';
  }

  @override
  String practiceDaysThisWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return 'You showed up $_temp0 this week';
  }

  @override
  String get viewPracticeStats => 'View practice stats';

  @override
  String get dayBoundaryTitle => 'When does your day start?';

  @override
  String get dayBoundaryDescription =>
      'Choose when your practice day starts. If you meditate after midnight, you can count it toward the previous day.';

  @override
  String get dayBoundaryNote =>
      'Changing this setting groups past sessions into days using the new start time.';

  @override
  String get dayBoundaryMidnight => 'Midnight (default)';

  @override
  String dayBoundaryHour(int hour) {
    return '$hour:00 AM';
  }

  @override
  String get dayBoundarySave => 'Save';

  @override
  String get timerBells => 'Glocken';

  @override
  String get timerStartBell => 'Zu Beginn';

  @override
  String get timerEndBell => 'Am Ende';

  @override
  String get timerBellRepeats => 'Wie oft sie klingt';

  @override
  String timerBellRepeatCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mal',
      one: '1 Mal',
    );
    return '$_temp0';
  }

  @override
  String timerBellEvery(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Alle $minutes Minuten',
      one: 'Jede Minute',
    );
    return '$_temp0';
  }

  @override
  String get timerBellInterval => 'Glocke alle …';

  @override
  String get timerBellsOff => 'Keine';

  @override
  String get timerRandomBells => 'Zufällige Glocken';

  @override
  String timerRandomBellCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Glocken',
      one: '1 Glocke',
    );
    return '$_temp0';
  }

  @override
  String get timerExtraTime => 'Verlängerung';

  @override
  String get timerExtraTimeDescription =>
      'Wenn die Zeit um ist, zählt die Uhr weiter. Tippe auf „Sitzung beenden“, um aufzuhören.';

  @override
  String timerExtraTimeElapsed(String time) {
    return 'Verlängerung +$time';
  }

  @override
  String get timerBackgroundTitle => 'Bildschirm';

  @override
  String get timerBackgroundAnimation => 'Animation';

  @override
  String get timerBackgroundImage => 'Verläufe';

  @override
  String get timerBackgroundColor => 'Farben';

  @override
  String get timerBackgroundNone => 'Schwarz';

  @override
  String get timerBackgroundBreathing => 'Atmung';

  @override
  String get timerBackgroundWaves => 'Wellen';

  @override
  String get timerBackgroundParticles => 'Partikel';

  @override
  String get timerBackgroundSunrise => 'Sonnenaufgang';

  @override
  String get timerBackgroundMist => 'Nebel';

  @override
  String get timerBackgroundNight => 'Nacht';

  @override
  String get timerBackgroundSlate => 'Schiefer';

  @override
  String get timerBackgroundForest => 'Waldgrün';

  @override
  String get timerBackgroundPlum => 'Pflaume';

  @override
  String get timerBackgroundOcean => 'Ozeanblau';

  @override
  String get timerBackgroundCream => 'Creme';

  @override
  String get timerBackgroundIce => 'Eisblau';

  @override
  String get timerBackgroundRose => 'Rosa';

  @override
  String get timerBackgroundLavender => 'Lavendel';

  @override
  String timerExtraTimeCount(String time) {
    return '+$time';
  }

  @override
  String get timerSavedPresets => 'Deine gespeicherten Timer';

  @override
  String get timerSavePreset => 'Diese Einstellungen speichern';

  @override
  String get timerPresetName => 'Name';

  @override
  String get timerPresetSave => 'Speichern';

  @override
  String get timerPresetCancel => 'Abbrechen';

  @override
  String timerDeletePresetQuestion(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get timerPresetDelete => 'Löschen';

  @override
  String get timerPresetLimit =>
      'Du hast 20 Timer. Lösche einen, um einen weiteren zu speichern.';

  @override
  String get timerPresetWriteError =>
      'Die Änderung konnte nicht gespeichert werden. Versuche es erneut.';

  @override
  String get timerStopError =>
      'Der Timer konnte nicht gestoppt werden. Versuche es erneut.';

  @override
  String get bellSoundActual => 'Klassische Glocke';

  @override
  String get bellSoundTibetanBowl => 'Tibetische Klangschale';

  @override
  String get bellSoundWoodBlock => 'Holzblock';

  @override
  String get bellSoundSmallBell => 'Glöckchen';

  @override
  String get bellSoundSoftGong => 'Sanfter Gong';

  @override
  String get bellSoundCrystalBowl => 'Kristallklangschale';

  @override
  String get bellSoundTuningFork => 'Stimmgabel';

  @override
  String get bellSoundWindGong => 'Windgong';

  @override
  String get bellSoundFrameDrum => 'Rahmentrommel';

  @override
  String get bellSoundHandpan => 'Handpan';

  @override
  String get bellSoundRainstick => 'Regenmacher';

  @override
  String get bellSoundTempleBell => 'Tempelglocke';

  @override
  String get bellSoundLargeBowl => 'Große Klangschale';

  @override
  String get bellSoundTingsha => 'Tingsha-Zimbeln';

  @override
  String get bellSoundKalimba => 'Kalimba';

  @override
  String get bellSoundBambooFlute => 'Bambusflöte';

  @override
  String get bellSoundWindChimes => 'Windspiel';

  @override
  String bellSoundSelection(String name) {
    return 'Klang: $name';
  }

  @override
  String bellSoundPreview(String name) {
    return '$name anhören';
  }

  @override
  String get timerExit => 'Verlassen';

  @override
  String get timerEndConfirmTitle => 'Sitzung beenden?';

  @override
  String timerEndConfirmBody(int minutes) {
    return 'Du hast $minutes Min. meditiert.';
  }

  @override
  String get timerShortSessionWarning =>
      'Du hast weniger als eine Minute meditiert. Sitzungen unter einer Minute werden nicht gespeichert.';

  @override
  String get timerEndConfirmAction => 'Beenden';

  @override
  String get timerKeepMeditating => 'Weiter meditieren';

  @override
  String get timerExitConfirmTitle => 'Sitzung verlassen?';

  @override
  String timerExitConfirmBody(int minutes) {
    return 'Du hast $minutes Min. meditiert. Möchtest du sie speichern?';
  }

  @override
  String get timerSaveAndExit => 'Speichern und verlassen';

  @override
  String get timerExitWithoutSaving => 'Ohne Speichern verlassen';

  @override
  String get timerPaused => 'Pausiert';

  @override
  String get timerPrepLabel => 'Mach dich bereit';

  @override
  String timerTimeLeftSemantics(String form, String time) {
    String _temp0 = intl.Intl.selectLogic(form, {
      'one': 'Noch $time',
      'other': 'Noch $time',
    });
    return '$_temp0';
  }

  @override
  String timerTimeElapsedSemantics(String time) {
    return 'Bisher $time';
  }

  @override
  String timerSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours Stunden',
      one: '1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String timerSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes Minuten',
      one: '1 Minute',
    );
    return '$_temp0';
  }

  @override
  String timerSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds Sekunden',
      one: '1 Sekunde',
    );
    return '$_temp0';
  }

  @override
  String timerSpokenTimeLeft(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Noch $minutes Minuten',
      one: 'Noch 1 Minute',
    );
    return '$_temp0';
  }

  @override
  String timerStageLabel(String stage, int index, int total) {
    return '$stage · Teil $index von $total';
  }

  @override
  String get timerDone => 'Fertig';

  @override
  String get timerHeadphonesPaused =>
      'Sitzung pausiert: Die Kopfhörer wurden getrennt';

  @override
  String get timerOtherAudioPaused =>
      'Sitzung pausiert: Eine andere App spielt Audio ab';

  @override
  String get timerAlertsChannel => 'Timer-Hinweise';

  @override
  String get timerEndBackupChannel => 'Timer-Ende';

  @override
  String get timerEndBackupTitle => 'Deine Meditation ist zu Ende';

  @override
  String timerEndBackupBody(int minutes) {
    return 'Deine $minutes Min. sind um.';
  }

  @override
  String get timerEndBackupSilentChannel => 'Timer-Ende (nur Vibration)';

  @override
  String get timerLaunchBusy =>
      'Du hast bereits eine laufende Sitzung. Beende sie, um eine neue zu starten.';

  @override
  String get timerDndRuleName => 'Meditations-Timer';

  @override
  String timerRecoveredSession(int minutes) {
    return 'Wir haben deine $minutes-Min.-Sitzung gespeichert.';
  }

  @override
  String get timerPrepTitle => 'Vor dem Start';

  @override
  String get timerPrepDescription =>
      'Ein kurzer Countdown zum Ankommen. Er zählt nicht als Meditationszeit.';

  @override
  String get timerPrepOff => 'Ohne Wartezeit';

  @override
  String timerPrepSecondsOption(int seconds) {
    return '$seconds Sek.';
  }

  @override
  String timerPrepMinutesOption(int minutes) {
    return '$minutes Min.';
  }

  @override
  String get timerZeroHint => 'Wähle mindestens 1 Minute, um zu starten.';

  @override
  String get timerStartError =>
      'Der Timer konnte nicht gestartet werden. Bitte versuche es erneut.';

  @override
  String statsBeforeSignIn(int sessions, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions Sitzungen',
      one: '1 Sitzung',
    );
    return 'Auf diesem Telefon, bevor du dich angemeldet hast: $_temp0, $minutes Min.';
  }

  @override
  String get timerExitFailed =>
      'Die Sitzung konnte nicht beendet werden. Bitte versuche es erneut.';

  @override
  String get timerVolumeZeroTitle => 'Die Lautstärke ist auf null';

  @override
  String get timerVolumeZeroBody =>
      'Du wirst die Glocken nicht hören. Erhöhe die Medienlautstärke.';

  @override
  String get timerStartAnyway => 'Trotzdem starten';

  @override
  String get timerExtraTimeBellHint =>
      'Schalte die Schlussglocke ein, damit du merkst, wann die Zeit um ist.';

  @override
  String timerPresetAutoName(String duration, String bell) {
    return '$duration · $bell';
  }

  @override
  String get timerManagePresets => 'Gespeicherte Timer bearbeiten';

  @override
  String get timerPresetRename => 'Umbenennen';

  @override
  String get timerPresetUpdate => 'Aktuelle Einstellungen speichern';

  @override
  String get timerPresetUpdated => 'Änderungen gespeichert';

  @override
  String get timerPresetMoveUp => 'Nach oben';

  @override
  String get timerPresetMoveDown => 'Nach unten';

  @override
  String timerPresetLoaded(String name) {
    return '„$name“ geladen. Tippe auf Starten, wenn du bereit bist.';
  }

  @override
  String timerPresetOptions(String name) {
    return 'Optionen für „$name“';
  }

  @override
  String get timerBellsSummaryNone => 'Keine Glocken';

  @override
  String get timerSummaryStart => 'zu Beginn';

  @override
  String get timerSummaryEnd => 'am Ende';

  @override
  String timerSummaryInterval(int minutes) {
    return 'alle $minutes Min.';
  }

  @override
  String timerSummaryRandom(int count) {
    return '$count zufällig';
  }

  @override
  String get timerSummaryVibration => 'Vibration';

  @override
  String get timerBellOutputTitle => 'Wie sie dich hinweisen';

  @override
  String get timerBellOutputSound => 'Ton';

  @override
  String get timerBellOutputVibration => 'Nur Vibration';

  @override
  String get timerBellOutputBoth => 'Ton und Vibration';

  @override
  String get timerBellOutputVibrationHint =>
      'Praktisch, wenn du neben anderen meditierst. Manche Telefone vibrieren im gesperrten Zustand nicht.';

  @override
  String get timerSpokenCues => 'Verbleibende Zeit ansagen';

  @override
  String get timerSpokenCuesDescription =>
      'Eine Stimme sagt an, wenn noch 10, 5 und 1 Minute übrig sind.';

  @override
  String get timerStagesTitle => 'Sitzung in Teilen';

  @override
  String get timerStagesDescription =>
      'Zum Beispiel: sitzen, gehen, sitzen. Jeder Teil beginnt mit seiner eigenen Glocke.';

  @override
  String get timerStageSit => 'Sitzen';

  @override
  String get timerStageWalk => 'Gehen';

  @override
  String get timerStageRest => 'Pause';

  @override
  String get timerStageAdd => 'Teil hinzufügen';

  @override
  String get timerStageRemove => 'Teil entfernen';

  @override
  String timerStagesTotal(String duration) {
    return 'Gesamt: $duration';
  }

  @override
  String get timerStageLimit => 'Du kannst bis zu 6 Teile haben.';

  @override
  String get timerStageMinus => 'Eine Minute weniger';

  @override
  String get timerStagePlus => 'Eine Minute mehr';

  @override
  String timerHoursWheelLabel(int value) {
    return 'Stunden: $value';
  }

  @override
  String timerMinutesWheelLabel(int value) {
    return 'Minuten: $value';
  }

  @override
  String timerCompletedTitle(String duration) {
    return 'Du hast $duration meditiert';
  }

  @override
  String get timerSaveNote => 'Notiz speichern';

  @override
  String get timerRepeat => 'Wiederholen';

  @override
  String get timerNoteHint => 'Was ist dir in deiner Praxis aufgefallen?';

  @override
  String get timerNoteSaved => 'Notiz gespeichert';

  @override
  String get timerNoteError =>
      'Deine Notiz konnte nicht gespeichert werden. Bitte versuche es erneut.';

  @override
  String get timerClosingFallback =>
      'Danke, dass du dir diese Zeit genommen hast.';

  @override
  String get timerHealthCardTitle => 'Speichere deine Minuten in Health';

  @override
  String get timerHealthCardBody =>
      'Deine Sitzungen werden als Achtsamkeitsminuten gespeichert. Wir schreiben nur und lesen nie deine Daten.';

  @override
  String get timerHealthCardEnable => 'Aktivieren';

  @override
  String get timerHealthCardLater => 'Nicht jetzt';

  @override
  String get timerSettingsSection => 'Timer';

  @override
  String get timerMixWithOthersTitle => 'Musik aus anderen Apps';

  @override
  String get timerMixWithOthersSubtitle =>
      'Lass Musik aus anderen Apps weiterlaufen, während du den Timer nutzt.';

  @override
  String get timerKeepScreenOnTitle => 'Bildschirm anlassen';

  @override
  String get timerKeepScreenOnSubtitle =>
      'Der Bildschirm bleibt an, während du den Timer nutzt.';

  @override
  String get mindfulnessBellsTitle => 'Glocken über den Tag';

  @override
  String get mindfulnessBellsSubtitle =>
      'Eine sanfte Erinnerung, innezuhalten und zu atmen.';

  @override
  String mindfulnessBellsFrom(String time) {
    return 'Ab $time';
  }

  @override
  String mindfulnessBellsUntil(String time) {
    return 'Bis $time';
  }

  @override
  String mindfulnessBellsEvery(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Alle $hours Stunden',
      one: 'Jede Stunde',
    );
    return '$_temp0';
  }

  @override
  String get mindfulnessBellNotificationTitle => 'Achtsamkeitsglocke';

  @override
  String get mindfulnessBellNotificationBody => 'Halte inne und atme.';

  @override
  String get mindfulnessBellsPermissionNeeded =>
      'Aktiviere Benachrichtigungen, um die Glocken zu erhalten.';

  @override
  String timerShortcutMinutes(int minutes) {
    return '$minutes-Min.-Timer';
  }

  @override
  String get timerShortcutLast => 'Letzten Timer wiederholen';

  @override
  String get timerHousePracticesTitle => 'Praktiken des Hauses';

  @override
  String get mantraCounterTitle => 'Mantra-Zähler';

  @override
  String get mantraCounterHint =>
      'Tippe irgendwo auf den Bildschirm, um zu zählen.';

  @override
  String mantraCounterBeads(int count, int total) {
    return '$count von $total';
  }

  @override
  String mantraCounterRounds(int rounds) {
    String _temp0 = intl.Intl.pluralLogic(
      rounds,
      locale: localeName,
      other: '$rounds Runden',
      one: '1 Runde',
      zero: 'Noch keine Runde',
    );
    return '$_temp0';
  }

  @override
  String get mantraCounterTapAction => 'Zählen';

  @override
  String get mantraCounterMenu => 'Zähler-Optionen';

  @override
  String get mantraCounterReset => 'Neu beginnen';

  @override
  String get mantraCounterResetConfirm =>
      'Zählung neu beginnen? Deine Gesamtzahl bleibt gleich.';

  @override
  String get mantraTotalSwitch => 'Meine Gesamtzahl führen';

  @override
  String mantraTotalValue(int total) {
    return 'Gesamt: $total';
  }

  @override
  String get mantraTotalAdd => 'Zählungen hinzufügen';

  @override
  String get mantraTotalAddHint => 'Außerhalb der App gezählt';

  @override
  String get mantraTotalAddConfirm => 'Hinzufügen';

  @override
  String get mantraTotalClear => 'Meine Gesamtzahl löschen';

  @override
  String get mantraTotalClearConfirm =>
      'Gesamtzahl löschen? Das lässt sich nicht rückgängig machen.';

  @override
  String get mantraPrivacyNote =>
      'Deine Zählungen werden nur auf diesem Telefon gespeichert.';

  @override
  String get reminderActionSit3 => '3 Min. sitzen';

  @override
  String get reminderActionNotToday => 'Heute nicht';

  @override
  String get timerSessionNounDefault => 'Sitzung';

  @override
  String timerSavedSessionNoun(String noun, int minutes) {
    return 'Gespeichert: $noun, $minutes Min.';
  }

  @override
  String get settingsTimerOnlyTitle => 'Nur der Timer';

  @override
  String get settingsTimerOnlyOpen => 'App im Timer öffnen';

  @override
  String get settingsTimerOnlySkipEnd => 'Abschlussbildschirm überspringen';

  @override
  String get settingsExportPractice => 'Meine Praxis exportieren';

  @override
  String get settingsExportPracticeSubtitle =>
      'CSV-Datei mit den auf diesem Telefon gespeicherten Sitzungen.';

  @override
  String get exportCsvHeader => 'datum,uhrzeit,art,minuten,inhalt,herkunft';

  @override
  String get exportKindTimer => 'Timer';

  @override
  String get exportKindGuided => 'geführt';

  @override
  String get exportKindManual => 'manuell';

  @override
  String get exportSourceAccount => 'Konto';

  @override
  String get exportSourceDevice => 'dieses Telefon';

  @override
  String get exportEmpty => 'Noch keine Sitzungen zum Exportieren.';

  @override
  String get exportFailed =>
      'Die Datei konnte nicht erstellt werden. Bitte versuche es erneut.';

  @override
  String get exportShareSubject => 'Meine Praxis';

  @override
  String get timerNoteConflict =>
      'Du hast für diese Sitzung schon eine andere Notiz gespeichert. Dein Text bleibt hier, damit du ihn kopieren kannst.';

  @override
  String get timerNoteUnconfirmed =>
      'Wir konnten deine Notiz nicht bestätigen. Versuch es noch einmal.';

  @override
  String get shareStory => 'Story';

  @override
  String get shareSquare => 'Square';

  @override
  String get shareShowMeditationName => 'Show meditation name';

  @override
  String get shareUnavailable => 'The image could not be shared.';

  @override
  String get shareQuoteMidnight => 'Midnight';

  @override
  String get shareQuoteIndigo => 'Indigo';

  @override
  String get shareQuoteOcean => 'Ocean';

  @override
  String get shareQuoteForest => 'Forest';

  @override
  String get shareQuoteSunset => 'Sunset';

  @override
  String get shareQuoteRose => 'Rose';

  @override
  String get shareQuoteCream => 'Cream';

  @override
  String get shareQuoteSlate => 'Slate';

  @override
  String shareQuoteBackground(String palette) {
    return '$palette background';
  }

  @override
  String shareQuoteAttribution(String author) {
    return '— $author';
  }

  @override
  String get shareBrand => 'Intronauts';

  @override
  String get milestoneNotNow => 'Not now';

  @override
  String milestoneStreak(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'You’ve practiced $days days in a row!',
      one: 'You’ve practiced 1 day in a row!',
    );
    return '$_temp0';
  }

  @override
  String milestoneSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count practice sessions!',
      one: '1 practice session!',
    );
    return '$_temp0';
  }

  @override
  String milestoneJourney(String journey) {
    return 'You finished “$journey”';
  }

  @override
  String shareMeditatedMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'You meditated for $minutes minutes',
      one: 'You meditated for 1 minute',
    );
    return '$_temp0';
  }

  @override
  String shareStatsTotals(int minutes, int sessions, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sessions',
      one: '1 session',
    );
    String _temp2 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days in a row',
      one: '1 day in a row',
    );
    return '$_temp0 · $_temp1 · $_temp2';
  }

  @override
  String shareRecapYear(int year) {
    return 'Your year in Intronauts $year';
  }

  @override
  String shareApproximateMinutes(int minutes) {
    return '$minutes approx.';
  }

  @override
  String shareRecapMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'You meditated for $minutes minutes this year',
      one: 'You meditated for 1 minute this year',
    );
    return '$_temp0';
  }

  @override
  String shareRecapSessions(int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sessions',
      one: '1 session',
    );
    return '$_temp0';
  }

  @override
  String shareRecapActiveDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'You practiced $days days',
      one: 'You practiced 1 day',
    );
    return '$_temp0';
  }

  @override
  String shareRecapLongestStreak(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Your longest streak: $days days',
      one: 'Your longest streak: 1 day',
    );
    return '$_temp0';
  }

  @override
  String recapTitle(int year) {
    return 'Your year in Intronauts $year';
  }

  @override
  String recapStatsTitle(int year) {
    return 'Your year $year';
  }

  @override
  String get recapHide => 'Hide';

  @override
  String recapMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return 'You meditated $_temp0 this year';
  }

  @override
  String recapApproxMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes (approx.) minutes',
      one: '1 (approx.) minute',
    );
    return 'You meditated $_temp0 this year';
  }

  @override
  String recapActiveDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'You practiced $_temp0';
  }

  @override
  String recapLongestStreak(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Your longest streak: $_temp0';
  }

  @override
  String recapSessions(int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions practice sessions',
      one: '1 practice session',
    );
    return '$_temp0';
  }

  @override
  String get recapFavorite => 'Your favorite meditation';

  @override
  String get recapActiveMonth => 'Your most active month';

  @override
  String recapProportions(int guided, int timer, int other) {
    return 'Guided $guided% · Timer $timer% · Other $other%';
  }

  @override
  String recapProgress(int slide, int total) {
    return 'Slide $slide of $total';
  }

  @override
  String get recapPrevious => 'Previous';

  @override
  String get communitySectionTitle => 'Community';

  @override
  String get communityCalendarTitle => 'Teachings calendar';

  @override
  String get communityCalendarSubtitle => 'Events from every sangha';

  @override
  String get communityNewsTitle => 'Announcements';

  @override
  String get communityNewsSubtitle => 'News for the community';

  @override
  String get communityTextsTitle => 'Texts and prayers';

  @override
  String get communityTextsSubtitle => 'Read, practice and print';

  @override
  String get communityDonate => 'Donate';

  @override
  String get communityDonateThanks => 'Thank you for your donation.';

  @override
  String get communityFilterAll => 'All';

  @override
  String get communityGeneral => 'General';

  @override
  String get communityCancelled => 'Cancelled';

  @override
  String get communityJoinOnline => 'Join online';

  @override
  String get communityUpcoming => 'Upcoming events';

  @override
  String get communityNoEventsDay => 'No events on this day.';

  @override
  String get communityNoUpcoming => 'No upcoming events.';

  @override
  String get communityNoNews => 'No announcements yet.';

  @override
  String get communityLoadMore => 'Load more';

  @override
  String get communityLoadMoreFailed =>
      'Couldn\'t load more. Tap to try again.';

  @override
  String get communityNoTexts => 'No texts yet.';

  @override
  String get communityShowTibetan => 'Tibetan';

  @override
  String get communityShowPhonetics => 'Phonetics';

  @override
  String get communityShowTranslation => 'Translation';

  @override
  String get communityGuidedPractices => 'Guided practices';

  @override
  String get communityPrint => 'Print';

  @override
  String get communityPrintHint =>
      'It opens in your browser so you can print it or save it as a PDF.';

  @override
  String get communityIncludePhonetics => 'Include phonetics';

  @override
  String get communityIncludeTibetan => 'Include Tibetan';

  @override
  String get communityIncludeTranslation => 'Include translation';

  @override
  String get communityPrintOpen => 'Open to print';

  @override
  String get communityPrintError =>
      'Couldn\'t prepare the printable version. Try again.';

  @override
  String get communityLinkError => 'Couldn\'t open the link.';

  @override
  String get communityNewsExpired => 'This announcement has expired.';

  @override
  String get socialEntryTitle => 'Community';

  @override
  String get socialEntrySubtitle => 'Wall, groups, questions and more';

  @override
  String get socialEntryNews => 'There is something new';

  @override
  String get socialHubTitle => 'Community';

  @override
  String get socialWallTitle => 'Wall';

  @override
  String get socialWallSubtitle => 'What the community shares';

  @override
  String get socialGroupsTitle => 'Groups';

  @override
  String get socialGroupsSubtitle => 'Course and sangha chats';

  @override
  String get socialSessionsTitle => 'Meditate together';

  @override
  String get socialSessionsSubtitle =>
      'Sessions at the same time as the community';

  @override
  String get socialQuestionsTitle => 'Questions';

  @override
  String get socialQuestionsSubtitle => 'Ask and the team answers';

  @override
  String get socialIntentionsTitle => 'Intentions and dedications';

  @override
  String get socialIntentionsSubtitle => 'Accompany others in their practice';

  @override
  String get socialProfileTitle => 'My community profile';

  @override
  String get socialProfileSubtitleUnregistered =>
      'Choose your name to take part';

  @override
  String get socialComingSoon => 'This section will be available soon.';

  @override
  String get socialNameSetupTitle => 'Your name in the community';

  @override
  String get socialNameSetupIntro =>
      'To read and write in the community, sign up once.';

  @override
  String get socialNameLabel => 'Full name';

  @override
  String get socialNameNotice =>
      'Your name will be shown to other members. Use your real name.';

  @override
  String get socialEntryCodeLabel => 'Entry code';

  @override
  String get socialEntryCodeHint => 'Your community team gives it to you';

  @override
  String get socialRulesTitle => 'Community rules';

  @override
  String get socialAcceptRules => 'I accept the rules';

  @override
  String get socialRegister => 'Join the community';

  @override
  String get socialRenameTitle => 'Change my name';

  @override
  String get socialRenameSave => 'Save name';

  @override
  String get socialRenameNotice =>
      'You can change your name once every 30 days.';

  @override
  String get socialNameProblemLength => 'Use between 2 and 60 characters.';

  @override
  String get socialNameProblemCharacters =>
      'Use only letters, spaces, periods, apostrophes and hyphens.';

  @override
  String get socialNameProblemWords =>
      'Write your first name and at least one last name.';

  @override
  String get socialErrorMuted => 'You can\'t write in the community for now.';

  @override
  String get socialErrorBanned =>
      'You can no longer take part in this community.';

  @override
  String get socialErrorNotGroupMember => 'You are not part of this group.';

  @override
  String get socialErrorNotAllowed => 'You don\'t have permission to do this.';

  @override
  String get socialErrorOwnContent => 'You can\'t report what you wrote.';

  @override
  String get socialErrorNotFound => 'This is no longer available.';

  @override
  String get socialErrorPostGone => 'This post is no longer available.';

  @override
  String get socialErrorNameRequired => 'First choose your community name.';

  @override
  String get socialErrorRulesRequired => 'To continue, accept the rules.';

  @override
  String get socialErrorNameLocked =>
      'Your name was locked by moderation. Write to the team.';

  @override
  String get socialErrorNameChangeTooSoon =>
      'You can change your name once every 30 days.';

  @override
  String get socialErrorClosed => 'This is already closed.';

  @override
  String get socialErrorNameInvalid =>
      'That name is not valid. Write your first and last name with letters.';

  @override
  String get socialErrorNameNotAllowed =>
      'That name is not allowed. Use your real name.';

  @override
  String get socialErrorInvalidCode => 'The code is not correct.';

  @override
  String get socialErrorBlockedWord =>
      'Your text has words this community does not allow.';

  @override
  String get socialErrorRateLimited =>
      'You tried many times in a row. Wait a little.';

  @override
  String socialErrorRateLimitedMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return 'You tried many times in a row. Try again in $_temp0.';
  }

  @override
  String get socialErrorGeneric => 'Something went wrong. Try again.';

  @override
  String get socialLoadError => 'Couldn\'t load.';

  @override
  String get socialTryAgain => 'Try again';

  @override
  String get socialLoadMore => 'Load more';

  @override
  String get socialLoadMoreFailed => 'Couldn\'t load more. Tap to retry.';

  @override
  String get socialWallEmpty =>
      'No posts yet. Share something with the community.';

  @override
  String get socialComposePostTitle => 'New post';

  @override
  String get socialComposePostHint =>
      'What would you like to share with the community?';

  @override
  String get socialPublish => 'Post';

  @override
  String get socialThanks => 'Thanks';

  @override
  String socialThanksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people said thanks',
      one: '1 person said thanks',
      zero: 'No thanks yet',
    );
    return '$_temp0';
  }

  @override
  String socialCommentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comments',
      one: '1 comment',
      zero: 'No comments',
    );
    return '$_temp0';
  }

  @override
  String get socialPostTitle => 'Post';

  @override
  String get socialCommentsTitle => 'Comments';

  @override
  String get socialCommentHint => 'Write a comment';

  @override
  String get socialSend => 'Send';

  @override
  String get socialNoComments => 'No comments yet.';

  @override
  String get socialStaffBadge => 'Team';

  @override
  String get socialVerifiedBadge => 'Verified name';

  @override
  String get socialMenuTooltip => 'More options';

  @override
  String get socialReport => 'Report';

  @override
  String get socialBlock => 'Block this person';

  @override
  String get socialDelete => 'Delete';

  @override
  String get socialDeleteConfirmTitle => 'Delete?';

  @override
  String get socialDeleteConfirmBody => 'It will be deleted forever.';

  @override
  String get socialCancel => 'Cancel';

  @override
  String get socialDeleted => 'Deleted.';

  @override
  String socialBlockConfirmTitle(String name) {
    return 'Block $name?';
  }

  @override
  String get socialBlockConfirmBody =>
      'You will stop seeing their posts, comments, intentions and named questions. Their chat messages will be hidden. We won\'t tell them.';

  @override
  String get socialBlockConfirm => 'Block';

  @override
  String socialBlocked(String name) {
    return 'You blocked $name.';
  }

  @override
  String get socialUnblock => 'Unblock';

  @override
  String socialUnblocked(String name) {
    return 'You unblocked $name.';
  }

  @override
  String get socialReportTitle => 'Report';

  @override
  String get socialReportIntro =>
      'What is wrong with this? The moderation team will review it.';

  @override
  String get socialReportReasonSpam => 'Spam or advertising';

  @override
  String get socialReportReasonAbuse => 'Offensive or abusive';

  @override
  String get socialReportReasonImpersonation => 'Pretends to be someone else';

  @override
  String get socialReportReasonSensitive => 'Personal or sensitive information';

  @override
  String get socialReportReasonOther => 'Something else';

  @override
  String get socialReportNoteHint => 'Add a detail (optional)';

  @override
  String get socialReportSend => 'Send report';

  @override
  String get socialReported => 'Thank you. The moderation team will review it.';

  @override
  String get socialPendingNotSent => 'Couldn\'t send.';

  @override
  String get socialPendingExpired =>
      'It can no longer be retried. Copy your text if you want to write it again.';

  @override
  String get socialRetry => 'Retry';

  @override
  String get socialDiscard => 'Discard';

  @override
  String get socialCopyText => 'Copy text';

  @override
  String get socialCopied => 'Text copied.';

  @override
  String get socialSentPending =>
      'Couldn\'t send. It was saved so you can retry.';

  @override
  String get socialReplayDeleted => 'You had already deleted that.';

  @override
  String get socialIntentionsTab => 'Intentions';

  @override
  String get socialDedicationsTab => 'Dedications';

  @override
  String get socialMyIntentions => 'My intentions';

  @override
  String get socialIntentionsEmpty => 'No intentions yet.';

  @override
  String get socialDedicationsEmpty => 'No dedications yet.';

  @override
  String get socialMyIntentionsEmpty => 'You haven\'t shared any yet.';

  @override
  String get socialComposeIntentionTitle => 'New intention or dedication';

  @override
  String get socialKindIntention => 'Intention';

  @override
  String get socialKindDedication => 'Dedication';

  @override
  String get socialIntentionHint => 'Write your intention or dedication';

  @override
  String get socialPublishAnonymously => 'Post without my name';

  @override
  String get socialAnonymousNote => 'The moderation team can see who wrote it.';

  @override
  String get socialAnonymousAuthor => 'No name';

  @override
  String get socialAccompany => 'Accompany';

  @override
  String get socialAccompanying => 'Accompanying';

  @override
  String socialAccompanyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people accompany',
      one: '1 person accompanies',
      zero: 'Nobody accompanies yet',
    );
    return '$_temp0';
  }

  @override
  String get socialQuestionsAnsweredTab => 'Answered';

  @override
  String get socialQuestionsMineTab => 'My questions';

  @override
  String get socialQuestionsEmpty => 'No answered questions yet.';

  @override
  String get socialMyQuestionsEmpty => 'You haven\'t asked anything yet.';

  @override
  String get socialAskQuestion => 'Ask a question';

  @override
  String get socialAskQuestionTitle => 'New question';

  @override
  String get socialQuestionHint => 'Write your question for the team';

  @override
  String get socialQuestionMinLength => 'Write at least 10 characters.';

  @override
  String get socialAsk => 'Send question';

  @override
  String get socialShareModeTitle => 'If the team answers it:';

  @override
  String get socialSharePublicAnonymous => 'Publish it without my name';

  @override
  String get socialSharePublicAnonymousHelp =>
      'The team may choose to publish your question and its answer, without your name. Only the answering team can see who wrote it.';

  @override
  String get socialSharePublicNamed => 'Publish it with my name';

  @override
  String get socialSharePublicNamedHelp =>
      'The team may choose to publish your question and its answer, with your name.';

  @override
  String get socialSharePrivate => 'Only for me';

  @override
  String get socialSharePrivateHelp =>
      'Only you and the answering team will see it. It is never published.';

  @override
  String get socialQuestionPrivacyNote =>
      'Until the team answers it, only you and the answering team can see it.';

  @override
  String get socialQuestionPending => 'Pending';

  @override
  String get socialQuestionAnswered => 'Answered';

  @override
  String get socialQuestionDeclined => 'Not answered';

  @override
  String get socialQuestionPublished => 'Published';

  @override
  String get socialAnswerLabel => 'Answer';

  @override
  String get socialDeclineNoteLabel => 'Note from the team';

  @override
  String socialMemberCode(String code) {
    return 'Your member code: $code';
  }

  @override
  String get socialMemberCodeHelp =>
      'Only you and the team see it. It helps them identify you.';

  @override
  String get socialVerified => 'Name verified by the team';

  @override
  String socialCanChangeNameOn(String date) {
    return 'You can change your name from $date.';
  }

  @override
  String get socialBlockedPeople => 'Blocked people';

  @override
  String get socialNoBlockedPeople => 'You haven\'t blocked anyone.';

  @override
  String get socialLeave => 'Leave the community';

  @override
  String get socialLeaveConfirmTitle => 'Leave the community?';

  @override
  String get socialLeaveConfirmBody =>
      'Everything you wrote will be deleted: posts, comments, intentions and questions. Your chat messages will show as deleted. This cannot be undone.';

  @override
  String get socialLeaveConfirm => 'Leave and delete';

  @override
  String get socialLeft => 'You left the community.';

  @override
  String socialMutedBanner(String date) {
    return 'Because of moderation, you can\'t write until $date. You can still read.';
  }

  @override
  String get socialMutedBannerNoDate =>
      'Because of moderation, you can\'t write for now. You can still read.';

  @override
  String get socialBannedTitle => 'You can\'t take part in this community.';

  @override
  String get socialBannedBody =>
      'The moderation team closed your access. If you think this is a mistake, write to the team.';

  @override
  String get socialChatsVisibleNotice =>
      'The moderation team can read group chats.';

  @override
  String get socialLiveSessionsEmpty => 'No sessions scheduled.';

  @override
  String get socialLiveSessionsIntro =>
      'Sit at the same time as the community. When the session starts, your timer opens by itself.';

  @override
  String socialLiveSessionWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people waiting',
      one: '1 person waiting',
    );
    return '$_temp0';
  }

  @override
  String socialLiveSessionSitting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people meditating',
      one: '1 person meditating',
    );
    return '$_temp0';
  }

  @override
  String socialLiveSessionMeditated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people meditated together',
      one: '1 person meditated',
    );
    return '$_temp0';
  }

  @override
  String socialLiveSessionStartsIn(String time) {
    return 'Starts in $time';
  }

  @override
  String socialLiveSessionStartedAgo(int minutes) {
    return 'The session started $minutes min ago';
  }

  @override
  String get socialLiveSessionJustStarted => 'The session just started';

  @override
  String get socialLiveSessionJoinNow => 'Join now';

  @override
  String get socialLiveSessionCancelled => 'The session was cancelled';

  @override
  String get socialLiveSessionEnded => 'The session already ended.';

  @override
  String get socialLiveSessionEnding => 'The session is about to end.';

  @override
  String get socialLiveSessionNotOpen =>
      'The room opens 15 minutes before the start.';

  @override
  String socialLiveSessionMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get socialLiveSessionPhaseLive => 'In progress';

  @override
  String get socialLiveSessionPhaseLobby => 'Room open';

  @override
  String get socialLiveSessionPreparing => 'Preparing the session…';

  @override
  String get socialLiveSessionLobbyHint =>
      'Stay on this screen. Your timer opens by itself and everyone starts at the same time.';

  @override
  String get socialLiveSessionStartFailed =>
      'Couldn\'t start the session. Try again.';

  @override
  String get socialLiveSessionConnectionLost => 'No connection. Retrying…';

  @override
  String get socialLiveSessionBack => 'Back';

  @override
  String get socialLiveGroupsEmpty => 'There are no groups yet.';

  @override
  String get socialLiveGroupMine => 'My groups';

  @override
  String get socialLiveGroupOthers => 'Other groups';

  @override
  String get socialLiveGroupJoin => 'Join';

  @override
  String get socialLiveGroupJoined => 'You joined the group.';

  @override
  String get socialLiveGroupLeave => 'Leave group';

  @override
  String get socialLiveGroupLeaveConfirmTitle => 'Leave the group?';

  @override
  String get socialLiveGroupLeaveConfirmBody =>
      'You will stop seeing this chat. The messages you wrote stay in the group.';

  @override
  String get socialLiveGroupLeaveConfirm => 'Leave';

  @override
  String get socialLiveGroupLeft => 'You left the group.';

  @override
  String get socialLiveGroupCodeTitle => 'Group code';

  @override
  String get socialLiveGroupCodeBody =>
      'This group asks for a code. Type the one the team gave you.';

  @override
  String get socialLiveGroupCodeHint => 'Code';

  @override
  String get socialLiveGroupNeedsCode => 'With code';

  @override
  String get socialLiveGroupKindCourse => 'Course';

  @override
  String get socialLiveGroupKindSangha => 'Sangha';

  @override
  String socialLiveGroupMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String socialLiveGroupUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread messages',
      one: '1 unread message',
    );
    return '$_temp0';
  }

  @override
  String get socialLiveChatEmpty => 'No messages yet. Write the first one.';

  @override
  String get socialLiveChatHint => 'Write a message';

  @override
  String get socialLiveChatSend => 'Send';

  @override
  String get socialLiveChatSending => 'Sending…';

  @override
  String get socialLiveChatRemoved => 'Message removed by moderation.';

  @override
  String get socialLiveChatDeleted => 'Message deleted.';

  @override
  String get socialLiveChatBlocked => 'Message from a person you blocked.';

  @override
  String get socialLiveChatLoadOlder => 'See earlier messages';

  @override
  String get socialLiveChatLoadOlderFailed =>
      'Couldn\'t load earlier messages. Tap to retry.';

  @override
  String get socialLiveChatReconnecting => 'No connection. Retrying…';

  @override
  String get socialLiveChatLoadFailed => 'Couldn\'t load the chat. Retrying…';

  @override
  String get socialLiveChatMessageActions => 'Message options';

  @override
  String get homeLayoutReorderHint =>
      'Tippe und halte, um die Elemente in deine bevorzugte Reihenfolge zu ziehen';

  @override
  String get announcementUnavailable =>
      'Diese Mitteilung ist nicht mehr verfügbar.';

  @override
  String get announcementOpenFailed =>
      'Die Mitteilung konnte nicht geöffnet werden. Prüfe deine Verbindung und versuch es noch einmal.';
}
