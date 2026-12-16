// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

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
  String get licenses => 'Licenses';

  @override
  String get basedOnMeditoCredit => 'Based on Medito, free software (AGPL v3)';

  @override
  String get privacyPolicyTitle => 'Privacy Policy';

  @override
  String get unableToOpenPrivacyPolicy => 'Unable to open privacy policy';

  @override
  String get meditoUrl => 'https://meditofoundation.org/';

  @override
  String get downloads => 'Downloads';

  @override
  String get volume => 'Volume';

  @override
  String get home => 'Home';

  @override
  String get backgroundSoundDownloadFailed =>
      'Couldn\'t download. Tap to try again.';

  @override
  String get none => 'None';

  @override
  String get removed => 'Removed';

  @override
  String get undo => 'Undo';

  @override
  String get reorder => 'Reorder';

  @override
  String get meditationProducts => 'Shop to Support';

  @override
  String get blackFridayTitle => 'Support Free Meditation';

  @override
  String get blackFridaySubtitle =>
      'This Black Friday, support free meditation for everyone. Your purchase helps keep Medito free and accessible to millions worldwide';

  @override
  String get blackFridaySeeAllButton => 'Visit store';

  @override
  String get fromPrefix => 'From ';

  @override
  String get emptyDownloadsMessage =>
      'It looks like you haven\'t downloaded anything yet. Downloads are useful to save mobile data or to access sessions in places without signal.';

  @override
  String get meanWhileListen => 'Meanwhile, you can listen to your';

  @override
  String get retrying => 'Retrying...';

  @override
  String get tryAgain => 'Try again';

  @override
  String get retry => 'Retry';

  @override
  String get statsSuccess => 'Stats updated';

  @override
  String get shareStatsText =>
      'I\'m practicing meditation with Intronauts. Come practice with me 💜';

  @override
  String get backgroundSounds => 'Background Sound';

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
  String get searchMeditations => 'Search meditations';

  @override
  String get search => 'Search';

  @override
  String get searchEmptyHint =>
      'Find a pack or a session. Try sleep, anxiety or focus.';

  @override
  String get share => 'Share';

  @override
  String get tapToShare => 'Tap to share';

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
  String get debugInfo => 'Debug info';

  @override
  String get explore => 'Explore';

  @override
  String get welcome => '👋 Welcome';

  @override
  String get thanksForSharing => 'Thanks for sharing  💜';

  @override
  String get thanksForSharingNeutral => 'Happy face';

  @override
  String get thanksForSharingHappy => 'Neutral face';

  @override
  String get thanksForSharingSad => 'Sad face';

  @override
  String get min => 'min';

  @override
  String get hey => '👋 Hey';

  @override
  String get someThingWentWrong => 'Something went wrong';

  @override
  String get invalidEmail => 'Invalid Email.';

  @override
  String get emailForReceipt => 'Email for Receipt';

  @override
  String get emailForReceiptDescription =>
      'We\'ll send your donation receipt to this email address. This helps us identify your payment for support and records.';

  @override
  String get fieldRequired => 'Field is Required';

  @override
  String get invalidInput => 'Invalid Input';

  @override
  String get connectionTimeout => 'Error connection timeout';

  @override
  String get noInternetConnection => 'No internet connection';

  @override
  String get badRequest => 'Bad request';

  @override
  String get unauthorizedRequest => 'Session expired - please sign in again';

  @override
  String get accessForbidden => 'Access forbidden';

  @override
  String get apiNotFound => 'Api not found';

  @override
  String get anErrorOccurred =>
      'An unknown error occurred. Either we\'re having issues or you\'re offline.';

  @override
  String get unableToLoadAudio =>
      'Unable to load audio. Please go back and try again';

  @override
  String get loadingError =>
      'It looks like you\'re offline or there was little hiccup from our end';

  @override
  String get timeout =>
      'Oops! It seems like there was an error. If the problem persists, Close the app and try again.';

  @override
  String get connectivityError =>
      'Make sure you are connected to the internet to use Intronauts';

  @override
  String get howDoYouFeel => 'How do you feel after this session?';

  @override
  String get yourFeedbackHelpsUs =>
      'Your feedback helps us improve our content and allows you to reflect on your experience.';

  @override
  String get didYouKnow => 'Did you know?';

  @override
  String get meditoReliesOnYourDonationsToSurvive =>
      'Medito relies only on your donations to survive. We produce free content to help humanity.';

  @override
  String get pickTimeHelpText => 'Select your daily reminder time';

  @override
  String get reminderNotificationScheduled =>
      'Reminder notification scheduled at';

  @override
  String get dailyReminderTitle => 'Daily Reminder';

  @override
  String get setFor => 'Set for';

  @override
  String get signInSignUp => 'Sign in / Sign up';

  @override
  String get settings => 'Settings';

  @override
  String get stats => 'Stats';

  @override
  String get history => 'History';

  @override
  String get reminderNotificationCleared => 'Reminder cancelled';

  @override
  String get cancel => 'Cancel';

  @override
  String get areYouSure => 'Are you sure?';

  @override
  String get requestPermission => 'Request Permission';

  @override
  String get reminderPermissions => 'Reminder Permissions';

  @override
  String get weNeedYourPermissionReminder =>
      'We need permission to send you reminders about tracking your meditation progress. This helps you maintain consistency in your practice.';

  @override
  String get syncWithHealth => 'Sync with Apple Health';

  @override
  String get syncWithHealthConnect => 'Sync with Health Connect';

  @override
  String get permissionExplanation =>
      'Permissions set. To change them, go to Settings > Privacy and Security > Health > Intronauts';

  @override
  String get permissionExplanationAndroid =>
      'Permissions set. To change them, open Health Connect from your device settings.';

  @override
  String get healthConnectNotInstalled =>
      'Health Connect is required to sync. Install it from the Play Store?';

  @override
  String get confirmDeletionTitle => 'Confirm Deletion';

  @override
  String get confirmDeletionFromPlayerTitle => 'Already Downloaded';

  @override
  String get confirmDeletionFromPlayerMessage =>
      'This meditation is already in your downloads. Do you want to delete it?';

  @override
  String get confirmDeletionMessage => 'Are you sure you want to delete';

  @override
  String get delete => 'Delete';

  @override
  String get copy => 'Copy';

  @override
  String get debugInfoCopied => 'Debug info copied to clipboard';

  @override
  String get goToDownloads => 'Go to Downloads';

  @override
  String get signInSuccess => 'Sign in successful';

  @override
  String get signInError => 'Sign in failed. Please try again.';

  @override
  String get backgroundSoundsDisabled =>
      'Background sounds are disabled for this track';

  @override
  String get neww => 'New';

  @override
  String get statsLoadError => 'Unable to load stats. Please try again later.';

  @override
  String get statsLoading => 'Loading stats...';

  @override
  String get loading => 'Loading...';

  @override
  String get statsErrorRetry => 'Retry';

  @override
  String get consistencyScore => 'Consistency Score';

  @override
  String get totalTracksCompleted => 'Total Tracks Completed';

  @override
  String get totalTimeListened => 'Total Time Listened';

  @override
  String get days => 'days';

  @override
  String get day => 'day';

  @override
  String get hours => 'h';

  @override
  String get hoursFull => 'hours';

  @override
  String get hourFull => 'hour';

  @override
  String get minute => 'minute';

  @override
  String get showConsistencyScore => 'Show Consistency Score';

  @override
  String get gotIt => 'Got it';

  @override
  String get signUpLogInTitle => 'Sign in to Intronauts';

  @override
  String get createAccountTitle => 'Create account';

  @override
  String get signInAgain => 'Sign in again';

  @override
  String get emailLabel => 'Email';

  @override
  String get createAccountButtonText => 'Create Account';

  @override
  String get createAccountLogInButtonText => 'Sign in or Sign up';

  @override
  String get getStarted => 'Get started';

  @override
  String get splashSignInOrSignUp => 'Sign in or sign up';

  @override
  String get sendMeMyPasswordText => 'Continue';

  @override
  String get logInButtonText => 'Sign In';

  @override
  String get authenticationFailed => 'Authentication failed';

  @override
  String get invalidVerificationCode =>
      'Invalid verification code. Please try again.';

  @override
  String get errorPrefix => 'Error: ';

  @override
  String retryInSeconds(Object seconds) {
    return 'Retry in $seconds s';
  }

  @override
  String resendCodeInSeconds(Object seconds) {
    return 'Resend code in $seconds s';
  }

  @override
  String get byContinuingAgreeTo => 'By continuing, you agree to our ';

  @override
  String get andText => ' and ';

  @override
  String get emailVerificationText =>
      'We\'ll send you a code by email to verify your account';

  @override
  String get createAccountBenefits =>
      '• Track your mindfulness journey\n• Never lose your meditation progress\n• Build a lasting meditation practice 💜';

  @override
  String get loginBenefits =>
      '• Download your previously saved data\\n• Continue your meditation journey from where you left off';

  @override
  String get accountTransitionWarningTitle => 'Wait!';

  @override
  String get loginWarningQuestion => 'Do you want to continue with this email?';

  @override
  String get loginWarningExplanation =>
      'If you already have an Intronauts account:\n• Your previous meditation data will be downloaded\n• Your current unsaved progress will be lost\n\nIf you\'re new to Intronauts:\n• A new account will be created\n• Your current progress will be saved to this account';

  @override
  String get createNewAccount => 'Create New Account';

  @override
  String get continueLogin => 'Yes, continue';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get goBack => 'Go Back';

  @override
  String get userProfileTitle => 'User Profile';

  @override
  String get userProfileEmailLabel => 'Email:';

  @override
  String get signOutButtonText => 'Sign Out';

  @override
  String get signOutSuccessMessage => 'You have been signed out successfully';

  @override
  String get signOutErrorMessage => 'Failed to sign out. Please try again.';

  @override
  String get deleteAccountTitle => 'Delete Account';

  @override
  String get deleteAccountConfirmation =>
      'This permanently deletes your account, including your stats and favorites. It can\'t be undone.';

  @override
  String get deleteAccountButtonText => 'Delete Account';

  @override
  String get accountMarkedForDeletion =>
      'Your account has been marked for deletion.';

  @override
  String get deleteAccountError => 'Failed to delete account.';

  @override
  String get deleteAccountDonationNotice =>
      'Deleting your account does not cancel a recurring (monthly or yearly) donation. You can cancel it in the donation portal with the email you donated with.';

  @override
  String get deleteAccountManageDonations => 'Manage donations';

  @override
  String get deleteAccountReasonTitle => 'Why are you leaving?';

  @override
  String get deleteAccountReasonSubtitle =>
      'Optional, but it helps us improve Intronauts.';

  @override
  String get deleteAccountReasonNotUsing => 'I\'m not using it anymore';

  @override
  String get deleteAccountReasonPrivacy => 'Privacy concerns';

  @override
  String get deleteAccountReasonSwitchingApp => 'I\'m switching to another app';

  @override
  String get deleteAccountReasonTechnicalIssues => 'Technical problems';

  @override
  String get deleteAccountReasonTooManyNotifications =>
      'Too many notifications';

  @override
  String get deleteAccountReasonOther => 'Something else';

  @override
  String get deleteAccountDetailsHint =>
      'Anything else you\'d like to tell us? (optional)';

  @override
  String get deleteAccountFinalButton => 'Delete my account';

  @override
  String get deleteAccountFailed =>
      'Failed to delete account, please try again.';

  @override
  String get deleteAccountUnconfirmed =>
      'We couldn\'t confirm your account was deleted. Check your connection and try again.';

  @override
  String get accountDeletedTitle => 'Your account has been deleted';

  @override
  String get accountDeletedBody =>
      'Your profile, stats and favorites have been removed. You can keep using Intronauts without an account.';

  @override
  String get accountMarkedForDeletionError =>
      'This account has been marked for deletion and cannot be accessed.';

  @override
  String get faqTitle => 'FAQ';

  @override
  String get editStatsTitle => 'Edit stats';

  @override
  String get telegramTitle => 'Join our Telegram community';

  @override
  String get whatsappTitle => 'Follow us on WhatsApp';

  @override
  String get donateTitle => 'Donate';

  @override
  String get contactUsTitle => 'Contact us';

  @override
  String get accountTitle => 'Account';

  @override
  String get path => 'Path';

  @override
  String get stepTitle => 'Step';

  @override
  String get completed => 'Completed';

  @override
  String get locked => 'Locked';

  @override
  String get pathLoadError => 'Failed to load path. Please try again.';

  @override
  String get stepCompleted => 'Step completed!';

  @override
  String get stepCompletionError =>
      'Failed to complete step. Please try again.';

  @override
  String get meditatedOutsideApp =>
      'You meditated outside the app? Listen to the last unlocked session to unlock the next step in the path';

  @override
  String get enterMeditationDuration =>
      'Please enter the duration of your meditation outside the app';

  @override
  String get meditationMarkingError =>
      'Failed to mark meditation. Please try again.';

  @override
  String get listenToUnlockNextStep =>
      'Listen to the last unlocked session to unlock the next step in the app';

  @override
  String get unknownTaskType => 'Unknown task type';

  @override
  String get invalidDuration =>
      'Invalid duration. Please enter a positive number.';

  @override
  String get submit => 'Submit';

  @override
  String get journalEntry => 'Journal Entry';

  @override
  String get writeYourJournalEntryHere => 'Write your journal entry here...';

  @override
  String get journalEntrySaved => 'Journal entry saved';

  @override
  String get sessionCompleted => 'Session completed successfully!';

  @override
  String get taskUpdateError => 'Failed to update task. Please try again.';

  @override
  String get syncingPath => 'Syncing your progress...';

  @override
  String get stepLocked => 'Complete previous steps to unlock';

  @override
  String get duration => 'Duration';

  @override
  String get tapToReadArticle => 'Tap to read article';

  @override
  String get monday => 'M';

  @override
  String get tuesday => 'T';

  @override
  String get wednesday => 'W';

  @override
  String get thursday => 'T';

  @override
  String get friday => 'F';

  @override
  String get saturday => 'S';

  @override
  String get sunday => 'S';

  @override
  String get dailyPracticeMessage => 'Coming back is the practice.';

  @override
  String get dailyQuote => 'Daily Quote';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get offlineMode => 'You are now in offline mode due to an error.';

  @override
  String get addToSiri => 'Add to Siri';

  @override
  String get shareTrack => 'Share Track';

  @override
  String get open => 'Open';

  @override
  String shareTrackText(Object link, Object trackName) {
    return 'Take a moment to breathe. Try this meditation session: \"$trackName\" on Intronauts. $link';
  }

  @override
  String sharePackText(Object link, Object packName) {
    return 'Check out $packName on Intronauts! $link #Meditation #Mindfulness';
  }

  @override
  String get followingDeepLink => 'Following deep link...';

  @override
  String get invalidDeepLink => 'Invalid deep link';

  @override
  String get deepLinkError => 'Unable to handle deep link';

  @override
  String get statsInitError =>
      'Stats sync may have failed. Please check your connection.';

  @override
  String get appInitError =>
      'App initialization failed. Entering offline mode.';

  @override
  String get noConnection => 'No connection';

  @override
  String get continueAsGuest => 'Continue';

  @override
  String get isMonthlyDonor => 'd';

  @override
  String get otpLabel => 'Enter verification code';

  @override
  String get invalidOtpError => 'Please enter a valid 6-digit code';

  @override
  String get otpSentSuccess => 'Check your email for the verification code';

  @override
  String get otpInstructions => 'Enter the code we just sent to';

  @override
  String get resendCode => 'Didn\'t get the code? Resend it';

  @override
  String get verifyOtpButtonText => 'Continue';

  @override
  String get warningTitle => 'Warning';

  @override
  String get localStatsWarning =>
      'Signing into a new account will result in the loss of your current local stats. Do you wish to proceed?';

  @override
  String get proceed => 'Proceed';

  @override
  String get errorNotFound => 'Resource not found';

  @override
  String get requestOtpBeforeDeepLink =>
      'Please request an OTP first before using a deep link';

  @override
  String get shortcutsTitle => 'Shortcuts';

  @override
  String get carouselTitle => 'Featured';

  @override
  String get quoteTitle => 'Daily Quote';

  @override
  String get customization => 'Customisation';

  @override
  String get customiseHomeLayout => 'Organize Home Layout';

  @override
  String get featuresIntegrations => 'Features & Integrations';

  @override
  String get account => 'Account';

  @override
  String get supportCommunity => 'Support & Community';

  @override
  String get helpLegal => 'Help & Legal';

  @override
  String get advanced => 'Advanced';

  @override
  String get restorePreviousStats => 'Restore previous stats';

  @override
  String get restorePreviousStatsExplainer =>
      'Pick a snapshot to restore. Snapshots are saved automatically when your stats sync, and the most recent 20 are kept on this device — including snapshots taken from other accounts you\'ve signed into here.';

  @override
  String get noBackupsAvailable =>
      'No stats snapshots are stored on this device yet.';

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
  String get restoreStatsConfirmTitle => 'Restore these stats?';

  @override
  String get restoreStatsConfirmBody =>
      'Your current stats on this device will be replaced with the selected snapshot, and the snapshot will be uploaded for the currently signed-in account. This can\'t be undone.';

  @override
  String get restore => 'Restore';

  @override
  String get restoreStatsSuccess => 'Stats restored';

  @override
  String get restoreStatsFailed => 'Couldn\'t restore stats. Please try again.';

  @override
  String daysSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days selected',
      one: '1 day selected',
    );
    return '$_temp0';
  }

  @override
  String get newSessions => 'New sessions';

  @override
  String get addSessionsToSelectedDays => 'Add sessions to selected days';

  @override
  String addSessionsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count sessions',
      one: 'Add 1 session',
    );
    return '$_temp0';
  }

  @override
  String daysAlreadyHaveSession(int filled, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      filled,
      locale: localeName,
      other:
          '$filled of $total days already have a session and will be skipped.',
      one: '1 of $total days already has a session and will be skipped.',
    );
    return '$_temp0';
  }

  @override
  String get minutesPerDayOptional => 'Minutes per day (optional)';

  @override
  String get onboarding => 'Onboarding';

  @override
  String get enableNotificationsTitle =>
      'Stay on Track with Meditation Reminders';

  @override
  String get enableNotificationsBody =>
      'Enable notifications so you never miss a session.';

  @override
  String get enableNotificationsTitleLearn => 'Keep the learning going';

  @override
  String get enableNotificationsBodyLearn =>
      'A daily reminder is the single biggest thing that helps beginners stick with it.';

  @override
  String get enableNotificationsTitleHabit => 'Build the habit you\'re after';

  @override
  String get enableNotificationsBodyHabit =>
      'People who set a reminder are far more likely to meditate regularly.';

  @override
  String get enableNotificationsTitleStress => 'Make it part of your day';

  @override
  String get enableNotificationsBodyStress =>
      'Just a few minutes daily is enough to start feeling the difference.';

  @override
  String get enableNotificationsCta => 'Enable Notifications';

  @override
  String get notificationPreviewTimestamp => 'now';

  @override
  String get notificationPreviewTitleB => 'Your cushion is still here';

  @override
  String get notificationPreviewBodyB =>
      'One minute is enough, whenever you like.';

  @override
  String onboardingStepIndicator(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String onboardingReminderCurrentlySet(String time) {
    return 'Daily reminder set for $time';
  }

  @override
  String get reminderChipsQuestion => 'When will you meditate?';

  @override
  String get reminderSlotMorning => 'Morning';

  @override
  String get reminderSlotAfternoon => 'Afternoon';

  @override
  String get reminderSlotEvening => 'Evening';

  @override
  String get reminderSlotNight => 'Night';

  @override
  String get reminderSlotCustom => 'Pick my own time';

  @override
  String get notificationsBlockedTitle => 'Notifications are turned off';

  @override
  String get notificationsBlockedBody =>
      'Intronauts can\'t send reminders because notifications are switched off for the app in your phone\'s settings. You can switch them back on there.';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get turnOnInSettings => 'Turn On in Settings';

  @override
  String get notificationsBlockedSubtitle => 'Switched off in phone settings';

  @override
  String get reminderPrimerTitle => 'One quick thing';

  @override
  String get reminderPrimerBody =>
      'Your phone will ask you to allow notifications next. Say yes so that we can send you a daily nudge to meditate.';

  @override
  String get reminderPrimerContinue => 'Continue';

  @override
  String get reminderCustomCancelled =>
      'No time picked yet — choose one above, or skip for now.';

  @override
  String get reminderTitle => 'Daily reminder';

  @override
  String get reminderOff => 'Off';

  @override
  String get reminderTurnOff => 'Turn off reminders';

  @override
  String get onboardingBatteryTitle => 'One Setting, Smoother Meditations';

  @override
  String get onboardingBatteryBody =>
      'Your phone can pause Intronauts mid-session. One quick change prevents this.';

  @override
  String get onboardingBatteryOptimize => 'Update Setting';

  @override
  String get skipForNow => 'Skip for Now';

  @override
  String get skip => 'Skip';

  @override
  String get donationTitle =>
      'Millions find calm here for free. Help keep it that way.';

  @override
  String get donationBody =>
      'Medito is run by a small nonprofit team — no ads, no investors, no paywalls. It stays free because people like you choose to support it.';

  @override
  String get donationPrimerCta => 'See how to help';

  @override
  String get donateNow => 'Become a supporter';

  @override
  String get noThanks => 'No thanks';

  @override
  String get next => 'Next';

  @override
  String get remindLater => 'Remind Me Later';

  @override
  String get allSetTitle => 'You\'re All Set!';

  @override
  String get startMeditating => 'Start Meditating';

  @override
  String get trackingPermissionTitle => 'Help Us Improve Intronauts';

  @override
  String get trackingPermissionBody =>
      'Your privacy matters. We use anonymous data to understand how people use Intronauts, so we can make it better for everyone. We never collect personal information or sell your data.';

  @override
  String get trackingPermissionPrivacyNote =>
      'Your data stays anonymous and is never shared with third parties.';

  @override
  String get trackingPermissionAllow => 'Continue';

  @override
  String get onboardingFirstMeditationTitle => 'Your first meditation';

  @override
  String get onboardingFirstMeditationHook => 'Your first moment of calm.';

  @override
  String get onboardingFirstMeditationDuration => 'Just over 2 minutes';

  @override
  String get onboardingFirstMeditationSubtitle =>
      'Nothing to get right. Just sit back and listen.';

  @override
  String get onboardingFirstMeditationBegin => 'Start';

  @override
  String get onboardingFirstMeditationSkip => 'Maybe later';

  @override
  String get onboardingFirstMeditationSkipShort => 'Skip';

  @override
  String get onboardingFirstMeditationDone => 'That\'s it. You just meditated.';

  @override
  String get onboardingFirstMeditationContinue => 'Continue';

  @override
  String get splashHeadline => 'Meditation Made Simple';

  @override
  String get splashSubtitle => 'Free forever. No ads. Not-for-profit.';

  @override
  String get splashBenefit1Subtitle =>
      'Explore hours of guided meditations, advanced courses, and more. No paywall.';

  @override
  String get splashBenefit2Subtitle =>
      'Stay motivated daily, track progress, and build lasting habits.';

  @override
  String get splashBenefit3Subtitle =>
      'Donations keep us going so everyone can access mindfulness—no ads needed.';

  @override
  String get continueText => 'Continue';

  @override
  String get setReminderB => 'Remind Me Daily';

  @override
  String get donationContinueToPayment => 'Continue to payment';

  @override
  String get donationEmailLabel => 'Email address';

  @override
  String get donationEmailHelper =>
      'For your receipt and to manage your donation.';

  @override
  String get donationEmailRequired =>
      'Enter your email so we can send a receipt.';

  @override
  String get donationEmailInvalid => 'That email address does not look right.';

  @override
  String emailTypoSuggestion(String email) {
    return 'Did you mean $email?';
  }

  @override
  String get emailTypoDialogTitle => 'Check your email';

  @override
  String emailTypoDialogTyped(String email) {
    return 'You typed $email.';
  }

  @override
  String get emailTypoUseSuggestion => 'Use this';

  @override
  String get emailTypoKeepTyped => 'Keep mine';

  @override
  String get donationThankYouTitle => 'Thank You for Your Support!';

  @override
  String get donationThankYouBody =>
      'Your generosity helps keep Medito free and accessible to everyone. We\'re deeply grateful for your contribution to spreading mindfulness worldwide.';

  @override
  String get donationVisitFoundation => 'Visit Medito Foundation';

  @override
  String get donationContinue => 'Continue';

  @override
  String get notNow => 'Not Now';

  @override
  String get helpTitle => 'Help';

  @override
  String get meditationInterruptionTitle => 'Meditations stop unexpectedly';

  @override
  String get meditationInterruptionContent =>
      'This is likely due to your phone\'s battery optimization settings. Visit DontKillMyApp.com for specific instructions on how to allow Intronauts to run properly in the background on your device.';

  @override
  String get supportTitle => 'I want to support you';

  @override
  String get supportContent =>
      'You can support Medito Foundation through several methods';

  @override
  String get stopDonationTitle => 'I want to stop my monthly donation';

  @override
  String get stopDonationContent =>
      'Go to the donation portal. You need the email address you used to set them up';

  @override
  String get statsWrongTitle => 'My stats are wrong';

  @override
  String get statsWrongContent =>
      'You can edit them at the dedicated stats editing page.';

  @override
  String get contactUsContent =>
      'If you have any questions not addressed on this page, any feedback, or if you need assistance, try updating the app. If that doesn\'t help, please reach out to us. We\'re here to help!';

  @override
  String get contactUsActionText => 'Contact Us';

  @override
  String get downloadTracksTitle => 'How to download tracks';

  @override
  String get downloadTracksContent =>
      'To download a track, start playing it and then look for the download icon (a down arrow) at the bottom of the player screen—it\'s the second icon.\\n\\nOnce downloaded, you can access your tracks by tapping the \"Downloads\" tile on the home screen.';

  @override
  String get openBatterySettingsText => 'Visit DontKillMyApp.com';

  @override
  String get dontKillMyAppUrl => 'https://dontkillmyapp.com';

  @override
  String get goToDonationPortalText => 'Go to Donation Portal';

  @override
  String get editStatsActionText => 'Edit Stats';

  @override
  String get donateViaDonationFormText => 'Donate via Donation Form';

  @override
  String get donateViaPayPalText => 'Donate via PayPal';

  @override
  String get donateViaBankTransferText => 'Donate via Bank Transfer';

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
      'Your device has additional battery optimization';

  @override
  String get batteryOptimizationDescription =>
      'Follow the steps and disable the optimizations to allow smooth functioning of this app';

  @override
  String get autoStartTitle => 'Enable Auto Start';

  @override
  String get autoStartDescription =>
      'Follow the steps and enable the auto start of this app';

  @override
  String get batteryOptimizationAlreadyDisabled =>
      'Battery optimization is already disabled for Intronauts';

  @override
  String get donationRetentionTitle => 'Please Reconsider';

  @override
  String get donationRetentionMainMessage =>
      'Millions of people rely on Medito, and we operate solely on donations.';

  @override
  String get donationRetentionBenefitsHeading => 'Your support helps us:';

  @override
  String get donationRetentionBenefit1 =>
      'Add new meditation content regularly';

  @override
  String get donationRetentionBenefit2 =>
      'Develop new features to improve your experience';

  @override
  String get donationRetentionBenefit3 =>
      'Keep Medito free and accessible for everyone';

  @override
  String get donationRetentionFinancialMessage =>
      'If you\'re experiencing financial difficulties, we understand. But if you can continue your support, even at a reduced amount, it would make a significant difference.';

  @override
  String get stayAsDonorButtonText => 'Stay as a donor';

  @override
  String get continueToCancellationButtonText => 'Continue to cancellation';

  @override
  String get donationRetentionThankYouMessage =>
      'Thank you! Your continued support means the world to us and helps millions of people access meditation.';

  @override
  String get errorNetworkMessage => 'Unable to connect to server';

  @override
  String get errorNoInternetMessage => 'No internet connection';

  @override
  String get errorTimeoutMessage => 'Connection timed out';

  @override
  String get errorHostLookupMessage =>
      'Couldn\'t reach the Intronauts servers. Check for a VPN, ad blocker or Private DNS setting.';

  @override
  String get errorConnectTimeoutMessage =>
      'Connection to the Intronauts servers timed out. Please try again.';

  @override
  String get errorServerUnreachableMessage =>
      'Couldn\'t connect to the Intronauts servers. Please try again later.';

  @override
  String get errorUnauthorizedMessage =>
      'Session expired, please sign in again';

  @override
  String get errorNotFoundMessage => 'Content not found';

  @override
  String get errorServerMessage => 'Server error, please try again later';

  @override
  String get errorUnknownMessage => 'Something went wrong, please try again';

  @override
  String get inactiveEmailError =>
      'This email address is currently unable to receive messages due to email provider restrictions or delivery issues. Please try using a different email address.';

  @override
  String get enableDndDuringMeditation => 'Silence phone during meditation';

  @override
  String get zenMode => 'Zen Mode';

  @override
  String get zenModeEnabledMessage => 'Stats will be hidden throughout the app';

  @override
  String get zenModeOn => 'On';

  @override
  String get zenModeOff => 'Off';

  @override
  String get zenModeOffDescription => 'Show your practice stats.';

  @override
  String get zenModeOnDescription =>
      'Hide your practice stats throughout the app.';

  @override
  String get zenModeFootnote => 'Your progress is recorded either way.';

  @override
  String get dndOn => 'On';

  @override
  String get dndOff => 'Off';

  @override
  String get dndOnDescription =>
      'Turn on Do Not Disturb while a session plays and turn it off again when it ends. Alarms still sound.';

  @override
  String get dndOffDescription =>
      'Leave your phone\'s notifications as they are during sessions.';

  @override
  String get dndFootnote =>
      'Needs Do Not Disturb access on Android. Intronauts only changes it during a session.';

  @override
  String get dndAccessTitle => 'Allow Do Not Disturb access';

  @override
  String get dndAccessBody =>
      'To silence your phone during meditation, Android needs to give Intronauts Do Not Disturb access. On the next screen, find Intronauts in the list and turn it on, then come back to the app.';

  @override
  String get mindClear => 'Mind Clear';

  @override
  String get donateToMedito => 'Donate Now';

  @override
  String get currency => 'Currency';

  @override
  String get custom => 'Custom Amount';

  @override
  String get payWithPaypal => 'Donate with PayPal';

  @override
  String get bankTransfer => 'Bank Transfer';

  @override
  String get changeCurrency => 'Change Currency';

  @override
  String get chooseAmount => 'Choose an amount';

  @override
  String get otherPaymentMethods => 'Other donation methods';

  @override
  String get donationSecurityMessage =>
      'All donations are securely processed. We are a registered non-profit organisation dedicated to making meditation accessible to everyone.';

  @override
  String get donationImpactTitle => 'Your donation helps us to:';

  @override
  String get donationImpactPoints =>
      '• Create new free meditation content\n• Maintain the app without ads\n• Make mental wellbeing accessible to all\n• Helps us keep meditation free for everyone';

  @override
  String get donationSecurityInfo =>
      'We do not sell or trade your information with anyone.';

  @override
  String get foundationRegistrationInfo =>
      'Medito Foundation or in Dutch, Stichting Medito is a non-profit organisation registered in the Netherlands.';

  @override
  String get foundationContactInfo =>
      'KvK-nummer: 75284251\nRSIN: 860222627\nEmail: hello@meditofoundation.org';

  @override
  String get redirectingToSecurePayment =>
      'Redirecting to a secure payment page...';

  @override
  String get couldNotOpenDonationPage => 'Could not open the donation page.';

  @override
  String get monthlyDonation => 'Monthly';

  @override
  String get singleDonation => 'One-time';

  @override
  String get monthlyDonationImpact =>
      '£10/month can bring meditation to hundreds, helping fight depression and anxiety.';

  @override
  String get oneTimeDonationImpact =>
      'Your donation directly supports free mindfulness resources, bringing peace to thousands today.';

  @override
  String get donationSuccessful => 'Donation Successful!';

  @override
  String get completePaymentInForm => 'Complete payment in the form below';

  @override
  String get pleaseCompletePayment =>
      'Please complete your payment in the secure form';

  @override
  String get processingDonation => 'Processing your donation...';

  @override
  String get thankYouForSupport => 'Thank you for your support!';

  @override
  String get tapAmountToStart => 'Tap an amount above to start your donation';

  @override
  String get impactCardHelpMessage =>
      'Help millions worldwide access free meditation';

  @override
  String get impactCardTestimonial =>
      '\"Medito pulled me through a seriously dark period in my life\" - Medito meditator';

  @override
  String get favorites => 'Favorites';

  @override
  String get noFavoriteTracksYet => 'No favorite tracks yet';

  @override
  String get noFavoritePacksYet => 'No favorite packs yet';

  @override
  String get noFavoritesYet => 'No favorites yet';

  @override
  String get addItemsToFavoritesMessage =>
      'Add items to your favorites to see them here';

  @override
  String get all => 'All';

  @override
  String get tracks => 'Tracks';

  @override
  String get packs => 'Packs';

  @override
  String get shopTitle => 'Shop';

  @override
  String get emailExistsDialogTitle => 'Existing Account Found';

  @override
  String get emailExistsDialogMessage =>
      'Looks like you have signed in with an email address before. Would you like to sign in with your email address again?';

  @override
  String get emailExistsContinueNewAccount => 'Continue';

  @override
  String get emailExistsSignInWithEmail => 'Sign in with Email';

  @override
  String get emailMismatchDialogTitle => 'Different email';

  @override
  String get emailMismatchDialogMessage =>
      'This phone was signed in with a different email address before. If that is your account, go back and use that email. Otherwise continue to create a new account. Your existing progress stays with the original email.';

  @override
  String get emailMismatchStartNewAccount => 'Continue';

  @override
  String get emailMismatchGoBack => 'Go back';

  @override
  String get analyticsTrackingTitle => 'Data Collection';

  @override
  String get analyticsTrackingContent =>
      'We collect usage data and limited identifiers (such as a user ID and, where permitted, device or advertising identifiers) to help us improve the app and understand feature usage. You can turn analytics off at any time. See our Privacy Policy for details.';

  @override
  String get turnOffAnalyticsText => 'Turn Off Analytics';

  @override
  String get turnOnAnalyticsText => 'Turn On Analytics';

  @override
  String get analyticsDisabledMessage => 'Analytics tracking has been disabled';

  @override
  String get analyticsEnabledMessage => 'Analytics tracking has been enabled';

  @override
  String get iosTrackingDialogTitle => 'Data Collection';

  @override
  String get iosTrackingDialogContent =>
      'This will disable analytics tracking in the app. We may collect limited identifiers (e.g. user ID and, where permitted, device/advertising IDs) to measure usage and improve features. You can also control tracking permissions in iOS Settings > Privacy & Security > Tracking.';

  @override
  String get androidTrackingDialogContent =>
      'This will disable analytics tracking in the app. We may collect limited identifiers (e.g. user ID and, where permitted, device/advertising IDs) to measure usage and improve features.';

  @override
  String get iosTrackingDialogCancel => 'Cancel';

  @override
  String get iosTrackingDialogDisable => 'Disable Tracking';

  @override
  String get newProductLabel => 'NEW';

  @override
  String get packsSectionHeader => 'Packs';

  @override
  String get tracksSectionHeader => 'Tracks';

  @override
  String get noResultsFound => 'No results found for your search';

  @override
  String get consistencyScoreInfoTitle => 'Consistency Score';

  @override
  String get consistencyScoreInfoMessage =>
      'Your consistency score reflects how regularly you\'ve meditated since you started. Recent days carry more weight.';

  @override
  String get accountDeletionInitiated =>
      'Account deletion process initiated. Please complete the steps in your browser.';

  @override
  String get reportError => 'Report Error';

  @override
  String get errorReportedMessage => 'Thank you, your report has been sent.';

  @override
  String get language => 'Language';

  @override
  String get languageSubtitle => 'Change app language';

  @override
  String get selectLanguage => 'Select Language';

  @override
  String get systemLanguage => 'System';

  @override
  String get english => 'English';

  @override
  String get german => 'Deutsch';

  @override
  String get spanish => 'Español (beta)';

  @override
  String get reportTrack => 'Report Track';

  @override
  String get reportForThisTrack => 'Report for this track';

  @override
  String get reportAtCurrentPosition => 'Report at';

  @override
  String reportTrackDescription(String trackTitle) {
    return 'Report an issue with \"$trackTitle\"';
  }

  @override
  String get reportDialogQuestion => 'What would you like to report?';

  @override
  String get reportDialogHelpLink =>
      'Please check the help page if your issue has been addressed';

  @override
  String get helpPage => 'Help';

  @override
  String get storageReadError => 'Failed to read data from local storage';

  @override
  String get accountInactiveError =>
      'This email address is currently unable to receive messages due to email provider restrictions or delivery issues. Please try using a different email address.';

  @override
  String get rateLimitError => 'Something went wrong';

  @override
  String get backgroundSoundNone => 'None';

  @override
  String get customAmount => 'Custom Amount';

  @override
  String get debugInfoLabel => 'Debug info';

  @override
  String get writeBelowThisLine => '--- Write below this line ---';

  @override
  String get fieldRequiredError => 'Field is Required';

  @override
  String get invalidEmailError => 'Invalid Email.';

  @override
  String get invalidInputError => 'Invalid Input';

  @override
  String get connectivityErrorMessage =>
      'Make sure you are connected to the internet to use Intronauts';

  @override
  String get timeoutErrorMessage =>
      'Oops! It seems like there was an error. If the problem persists, Close the app and try again.';

  @override
  String get anErrorOccurredMessage =>
      'An unknown error occurred. Either we\'re having issues or you\'re offline.';

  @override
  String get reminderNotificationTitle => 'A moment for your practice';

  @override
  String get reminderNotificationBody =>
      'Breathe for a moment and notice how you are.';

  @override
  String get helpLegalSection => 'Help';

  @override
  String get supportCommunitySection => 'Support & Community';

  @override
  String get customizationSection => 'Customisation';

  @override
  String get addHomeScreenWidget => 'Add Home Screen Widget';

  @override
  String get themeTitle => 'Theme';

  @override
  String get appIconTitle => 'App Icon';

  @override
  String get appIconDefault => 'Default';

  @override
  String get appIconNearBlack => 'Dark';

  @override
  String get appIconDusk => 'Dusk';

  @override
  String get appIconPurple => 'Purple';

  @override
  String get appIconClassic => 'Classic';

  @override
  String get appIconBlush => 'Blush';

  @override
  String get appIconOcean => 'Ocean';

  @override
  String get appIconForest => 'Forest';

  @override
  String get appIconPink => 'Golden';

  @override
  String get appIconChanged => 'Icon updated. Restarting…';

  @override
  String get systemTheme => 'System';

  @override
  String get systemThemeDescription => 'Follows your device setting';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get selectTheme => 'Select Theme';

  @override
  String get processing => 'Processing...';

  @override
  String get thankYouForDonationMessage =>
      'Thank you for your donation! Your support helps us continue our mission.';

  @override
  String get paymentCancelled => 'Payment cancelled';

  @override
  String get processingPayment => 'Processing payment...';

  @override
  String get preparingDonation => 'Preparing donation...';

  @override
  String get thisMayTakeAMoment => 'This may take a moment';

  @override
  String paymentSuccessMessage(String amount, String currency) {
    return 'Payment successful! Thank you for your donation of $amount $currency.';
  }

  @override
  String paymentFailedMessage(String paymentIntentId) {
    return 'Payment failed for payment intent id: $paymentIntentId';
  }

  @override
  String get paymentCancelledMessage => 'Payment was cancelled.';

  @override
  String get newMessageFallback => 'New message';

  @override
  String get viewAction => 'View';

  @override
  String get thankYouForYourSupport => 'Thank You for Your Support';

  @override
  String get donorSupportMessage =>
      'We rely on donors like you to continue providing mindfulness to everyone.';

  @override
  String get donationInfoTitle => 'Why You Might See This';

  @override
  String get donationInfoMessage =>
      'Sometimes we don\'t know when someone has donated. We are looking at how to improve this. You can hide this message for a while if you\'ve already donated.';

  @override
  String get hideForNow => 'I\'ve Already Donated';

  @override
  String get donationAskHiddenMessage => 'Donation ask hidden for 30 days';

  @override
  String get dailyReminders => 'Daily Reminders';

  @override
  String get turnOnReminders => 'Turn on reminders';

  @override
  String get reminderPromptDismissedMessage =>
      'You can turn reminders on or off in Settings';

  @override
  String get reminderDay1TitleVar1 => 'Your cushion is still here';

  @override
  String get reminderDay1BodyVar1 => 'One minute is enough, whenever you like.';

  @override
  String get reminderDay1TitleVar2 => 'Take a breath';

  @override
  String get reminderDay1BodyVar2 => 'Breathe in slowly and let the air go.';

  @override
  String get reminderDay1TitleVar3 => 'A moment for yourself';

  @override
  String get reminderDay1BodyVar3 =>
      'Notice how you feel, without changing anything.';

  @override
  String get reminderDay1TitleVar4 => 'Make room for calm';

  @override
  String get reminderDay1BodyVar4 => 'If you like, sit quietly for a moment.';

  @override
  String get reminderDay1TitleVar5 => 'One breath at a time';

  @override
  String get reminderDay1BodyVar5 => 'Start with a single breath, no rush.';

  @override
  String get reminderDay2TitleVar1 => 'Your practice is here for you';

  @override
  String get reminderDay2BodyVar1 => 'Coming back is the practice.';

  @override
  String get reminderDay2TitleVar2 => 'A moment to pause';

  @override
  String get reminderDay2BodyVar2 =>
      'A short practice is here whenever you feel like it.';

  @override
  String get reminderDay2TitleVar3 => 'Follow your breath';

  @override
  String get reminderDay2BodyVar3 => 'Notice the air coming in and going out.';

  @override
  String get reminderDay2TitleVar4 => 'Some time with yourself';

  @override
  String get reminderDay2BodyVar4 => 'A few quiet minutes, at your own pace.';

  @override
  String get reminderDay2TitleVar5 => 'Come as you are';

  @override
  String get reminderDay2BodyVar5 => 'You don\'t need anything special to sit.';

  @override
  String get reminderDay3TitleVar1 => 'Anywhere will do';

  @override
  String get reminderDay3BodyVar1 =>
      'A chair, the cushion or the edge of the bed: your choice.';

  @override
  String get reminderDay3TitleVar2 => 'A small pause';

  @override
  String get reminderDay3BodyVar2 => 'Take a short pause and breathe.';

  @override
  String get reminderDay3TitleVar3 => 'No rush';

  @override
  String get reminderDay3BodyVar3 =>
      'Start with one minute and see how it goes.';

  @override
  String get reminderDay3TitleVar4 => 'Let your shoulders drop';

  @override
  String get reminderDay3BodyVar4 =>
      'Feel the weight of your body and breathe calmly.';

  @override
  String get reminderDay3TitleVar5 => 'Here and now';

  @override
  String get reminderDay3BodyVar5 =>
      'Notice what is here right now, without judging.';

  @override
  String get reminderDay4Title => 'Small steps';

  @override
  String get reminderDay4Body => 'A short practice is still practice.';

  @override
  String get reminderDay5Title => 'A moment to come back';

  @override
  String get reminderDay5Body =>
      'Sit down whenever you like and see what\'s there.';

  @override
  String get reminderDay6Title => 'The door is open';

  @override
  String get reminderDay6Body =>
      'Come back whenever you like. Nothing to catch up on.';

  @override
  String get reminderDay7Title => 'Take a breather';

  @override
  String get reminderDay7Body => 'A quiet moment on your own, just for you.';

  @override
  String get reminderDay8Title => 'Start where you are';

  @override
  String get reminderDay8Body => 'One mindful breath is a good beginning.';

  @override
  String get reminderDay9Title => 'Find your center';

  @override
  String get reminderDay9Body =>
      'Rest your attention on your breath for a moment.';

  @override
  String get reminderDay10Title => 'Listen to the silence';

  @override
  String get reminderDay10Body =>
      'Close your eyes and notice the sounds around you.';

  @override
  String get reminderDay11Title => 'A kind pause';

  @override
  String get reminderDay11Body => 'Stop, breathe and notice how you feel.';

  @override
  String get reminderDay12Title => 'A calm moment';

  @override
  String get reminderDay12Body => 'Some quiet time is here, whenever you like.';

  @override
  String get reminderDay13Title => 'Gently';

  @override
  String get reminderDay13Body =>
      'Sit for a few minutes and let your body rest.';

  @override
  String get reminderDay14Title => 'Your space is still here';

  @override
  String get reminderDay14Body => 'Your practice isn\'t going anywhere.';

  @override
  String get reminderDay15Title => 'Pausing reminders';

  @override
  String get reminderDay15Body =>
      'We won\'t send more reminders for now. Your practice stays here.';

  @override
  String get reminderDay30Title => 'A quiet invitation';

  @override
  String get reminderDay30Body =>
      'If you feel like sitting for a moment, we\'re here.';

  @override
  String get repeatModeNormal => 'Normal';

  @override
  String get repeatModeOnce => 'Repeat Once';

  @override
  String get repeatModeForever => 'Repeat Forever';

  @override
  String get repeatModeOff => 'Off';

  @override
  String get repeatModeOffDescription => 'Play once, then finish.';

  @override
  String get repeatModeOnceDescription => 'Play it twice, then finish.';

  @override
  String get repeatModeForeverDescription => 'Keep playing until you stop it.';

  @override
  String get addSession => 'Add Session';

  @override
  String get deleteSessionTitle => 'Delete Session';

  @override
  String get deleteSessionConfirmation =>
      'Delete this session from your practice history?';

  @override
  String get deleteSessionError => 'Failed to delete session.';

  @override
  String get date => 'Date';

  @override
  String get time => 'Time';

  @override
  String get selectDate => 'Select date';

  @override
  String get singleDay => 'Single day';

  @override
  String get dateRange => 'Date range';

  @override
  String get startDate => 'Start date';

  @override
  String get endDate => 'End date';

  @override
  String get endDateBeforeStartError =>
      'End date must be on or after the start date';

  @override
  String get selectTime => 'Select time';

  @override
  String get durationInMinutes => 'Duration (minutes)';

  @override
  String get minutes => 'Minutes';

  @override
  String get optional => 'Optional';

  @override
  String get morningMeditation => 'Morning meditation';

  @override
  String get afternoonMeditation => 'Afternoon meditation';

  @override
  String get eveningMeditation => 'Evening meditation';

  @override
  String get nightMeditation => 'Night meditation';

  @override
  String get add => 'Add';

  @override
  String get addedManually => 'Added manually';

  @override
  String get manuallyAddedSession => 'Manually added session';

  @override
  String get addSessionExplanation =>
      'If you\'ve done a meditation session outside the app, you can add it here to track it in your stats.';

  @override
  String get cannotAddFutureSession => 'Cannot add sessions in the future';

  @override
  String get completedAt => 'Completed at';

  @override
  String get upNextTitle => 'Continue';

  @override
  String upNextProgress(int completed, int total) {
    return '$completed of $total';
  }

  @override
  String upNextPackCompletedTitle(String packTitle) {
    return 'You finished $packTitle';
  }

  @override
  String upNextPackCompletedSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions complete',
      one: '1 session complete',
    );
    return '$_temp0';
  }

  @override
  String get upNextPackCompletedCta => 'Start the next pack';

  @override
  String upNextPackCompletedCtaNamed(String packTitle) {
    return 'Start $packTitle';
  }

  @override
  String get upNextPathCompletedTitle =>
      'You\'ve finished every pack in the series';

  @override
  String get upNextPathCompletedSubtitle =>
      'Explore the library to find what\'s next.';

  @override
  String upNextNextPackPinnedSnack(String packTitle) {
    return '$packTitle is ready on Home';
  }

  @override
  String upNextSessionCount(int current, int total) {
    return 'Session $current of $total';
  }

  @override
  String get manageDefaults => 'Manage Defaults';

  @override
  String get defaults => 'Defaults';

  @override
  String get defaultGuideName => 'Default Guide Name';

  @override
  String get defaultDuration => 'Default Duration';

  @override
  String get defaultGuideNameCleared => 'Default guide name cleared';

  @override
  String get defaultDurationCleared => 'Default duration cleared';

  @override
  String get notSet => 'Not set';

  @override
  String get defaultsNote =>
      'These defaults are set from your last selection on any track. Home uses them to skip the selection screen when you continue a pack.';

  @override
  String get session => 'session';

  @override
  String get sessions => 'sessions';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get skipBackward10Seconds => 'Skip back 10 seconds';

  @override
  String get skipForward10Seconds => 'Skip forward 10 seconds';

  @override
  String get repeat => 'Repeat';

  @override
  String get close => 'Close';

  @override
  String get downloadAudio => 'Download audio';

  @override
  String get deleteDownload => 'Delete download';

  @override
  String get playbackSpeed => 'Playback speed';

  @override
  String get speedReset => 'Reset';

  @override
  String get backgroundSoundsSection => 'Sounds';

  @override
  String get reportIssue => 'Report issue';

  @override
  String get refresh => 'Refresh';

  @override
  String get upNext => 'Continue';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get donationInfo => 'Donation info';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get saveJournalEntry => 'Save journal entry';

  @override
  String get clearDefault => 'Clear default guide';

  @override
  String get lockedContent => 'Locked';

  @override
  String get yourPathExplainerText =>
      'Learn meditation one minute at a time. Sessions get longer as you learn.';

  @override
  String get yourPathExplainerSwipeHint =>
      'Swipe left to skip or open the pack.';

  @override
  String get onboardingExperienceQuestion => 'Have you meditated before?';

  @override
  String get onboardingExperienceSubtext =>
      'This helps us show you the right starting point.';

  @override
  String get onboardingExperienceNever => 'Never tried it';

  @override
  String get onboardingExperienceALittle => 'A little, here and there';

  @override
  String get onboardingExperienceRegular => 'I have a regular practice';

  @override
  String get onboardingIntentQuestion =>
      'What are you hoping to get from Intronauts?';

  @override
  String get onboardingIntentSubtext =>
      'Pick whichever feels most true right now.';

  @override
  String get onboardingIntentLearn => 'Learn how to meditate properly';

  @override
  String get onboardingIntentHabit => 'Build a regular habit';

  @override
  String get onboardingIntentStress => 'Manage stress, sleep, or emotions';

  @override
  String get onboardingStep1of2 => '1 of 2';

  @override
  String get onboardingStep2of2 => '2 of 2';

  @override
  String get onboardingAttributionQuestion =>
      'How did you hear about Intronauts?';

  @override
  String get onboardingAttributionSubtext =>
      'This helps us reach more people who need it.';

  @override
  String get onboardingAttributionGoogleAd => 'Google ad';

  @override
  String get onboardingAttributionSocialAd => 'Instagram or Facebook ad';

  @override
  String get onboardingAttributionFriend => 'A friend told me';

  @override
  String get onboardingAttributionTherapist =>
      'Therapist or healthcare professional';

  @override
  String get onboardingAttributionAppStore => 'App Store';

  @override
  String get onboardingAttributionPlayStore => 'Play Store';

  @override
  String get onboardingAttributionOther => 'Other';

  @override
  String get onboardingAttributionOtherLabel => 'Something else?';

  @override
  String get onboardingAttributionOtherHint =>
      'Tell us where you heard about us';

  @override
  String get onboardingResultLearnHeading => 'You\'re in the right place.';

  @override
  String get onboardingResultLearnBody =>
      'We\'ll start you off with just 1 minute and build from there. No experience needed — just show up.';

  @override
  String get onboardingResultEaseInHeading => 'Good to have you here.';

  @override
  String get onboardingResultEaseInBody =>
      'We\'ll ease you back in with short sessions that build on each other. Go at whatever pace suits you.';

  @override
  String get onboardingResultPracticeHeading => 'Welcome to Intronauts.';

  @override
  String get onboardingResultPracticeBody =>
      'Your Daily is a great place to keep your practice going. A fresh session is waiting for you every day.';

  @override
  String get onboardingResultCta => 'Get started';

  @override
  String get addToFavorites => 'Add to favorites';

  @override
  String get addedToFavorites => 'Added to Favorites';

  @override
  String get removedFromFavorites => 'Removed from Favorites';

  @override
  String get removeFromFavorites => 'Remove from favorites';

  @override
  String get openPack => 'Open pack';

  @override
  String get yourPathAllDone => 'All sessions done';

  @override
  String get connectionErrorTitle => 'Couldn\'t load paywall';

  @override
  String get connectionErrorMessage =>
      'Please check your connection and try again.';

  @override
  String get tryAgainButton => 'Try again';

  @override
  String get closeButton => 'Close';

  @override
  String get markAllComplete => 'Mark all complete';

  @override
  String get markAllIncomplete => 'Mark all incomplete';

  @override
  String get markTrackComplete => 'Mark complete';

  @override
  String get markTrackIncomplete => 'Mark incomplete';

  @override
  String get accountPromptTitle => 'Keep your progress safe';

  @override
  String get accountPromptBody =>
      'Add your email to take your practice history to a new phone.';

  @override
  String get accountPromptCta => 'Save my progress';

  @override
  String donateAmountPerMonth(String amount) {
    return 'Donate $amount/month';
  }

  @override
  String get donateWithApplePayPrefix => 'Donate with';

  @override
  String get donateOtherAmount => 'Other amount';

  @override
  String get donateMostPopular => 'Most popular';

  @override
  String get donateMonthlyDisclosure =>
      'Monthly, cancel any time. Secure payment via Stripe.';

  @override
  String get tagSleep => 'Sleep';

  @override
  String get tagStress => 'Stress';

  @override
  String get tagAnxiety => 'Anxiety';

  @override
  String get tagLowMood => 'Low mood';

  @override
  String get tagFocus => 'Focus';

  @override
  String get tagCalm => 'Calm';

  @override
  String get tagSelfCompassion => 'Self-compassion';

  @override
  String get tagGratitude => 'Gratitude';

  @override
  String get tagEmotions => 'Difficult emotions';

  @override
  String get tagPain => 'Pain';

  @override
  String get tagConfidence => 'Confidence';

  @override
  String get tagRelationships => 'Relationships';

  @override
  String get tagGrief => 'Grief';

  @override
  String get tagHabitBuilding => 'Habit building';

  @override
  String get tagBreathing => 'Breathing';

  @override
  String get tagBodyScan => 'Body scan';

  @override
  String get tagLovingKindness => 'Loving-kindness';

  @override
  String get tagOpenAwareness => 'Open awareness';

  @override
  String get tagVisualization => 'Visualisation';

  @override
  String get tagMantra => 'Mantra';

  @override
  String get tagWalking => 'Walking';

  @override
  String get tagReflection => 'Reflection';

  @override
  String get tagSound => 'Sound';

  @override
  String get tagGuidedMeditation => 'Guided meditation';

  @override
  String get tagTalk => 'Talks';

  @override
  String get tagSleepStory => 'Sleep stories';

  @override
  String get tagMusic => 'Music';

  @override
  String get tagNatureSounds => 'Nature sounds';

  @override
  String get tagCourseLesson => 'Course lessons';

  @override
  String get tagBeginners => 'For beginners';

  @override
  String get tagExperienced => 'Experienced';

  @override
  String get tagTeensStudents => 'Teens & students';

  @override
  String get tagTeachers => 'Teachers';

  @override
  String get tagWorkplace => 'Work';

  @override
  String get tagKids => 'Kids';

  @override
  String get tagMorning => 'Morning';

  @override
  String get tagEvening => 'Evening';

  @override
  String get tagSos => 'SOS';

  @override
  String get tagOnTheGo => 'On the go';

  @override
  String get tagCrisis => 'Times of crisis';

  @override
  String get tagSpanish => 'Español';

  @override
  String get tagNoTracks => 'No sessions with this tag yet';

  @override
  String get sessionBells => 'Session bells';

  @override
  String get sessionBellsDescription =>
      'A bell at the beginning, middle and end';

  @override
  String get upNextStartHere => 'Start here';

  @override
  String get removeFromHomeShort => 'Remove';

  @override
  String get removeFromHome => 'Remove from Home';

  @override
  String get removedFromHome => 'Removed from Home.';

  @override
  String get packStart => 'Start';

  @override
  String get packContinue => 'Continue';

  @override
  String get packAddedToHome =>
      'Added to Home so you can pick up where you left off.';

  @override
  String get shopSubtitle =>
      'Every purchase helps keep Medito free for everyone.';

  @override
  String get shopAllCollection => 'All';

  @override
  String shopFromPrice(String price) {
    return 'From $price';
  }

  @override
  String get shopSoldOut => 'Sold out';

  @override
  String get shopAddToBag => 'Add to bag';

  @override
  String get shopAddedToBag => 'Added to bag';

  @override
  String get shopSelectSize => 'Select a size';

  @override
  String get shopColour => 'Colour';

  @override
  String get shopSize => 'Size';

  @override
  String get shopOption => 'Option';

  @override
  String get shopBagTitle => 'Your bag';

  @override
  String get shopBagEmpty => 'Your bag is empty';

  @override
  String get shopBagEmptyBody =>
      'Anything you add will wait here until you\'re ready.';

  @override
  String get shopBrowse => 'Browse the shop';

  @override
  String get shopSubtotal => 'Subtotal';

  @override
  String get shopShippingNote =>
      'Shipping and taxes are calculated at checkout.';

  @override
  String get shopCheckout => 'Checkout';

  @override
  String get shopCheckoutPrompt => 'Already placed your order?';

  @override
  String get shopClearBag => 'Clear bag';

  @override
  String get shopSupportNote =>
      'Medito is a nonprofit. Every purchase supports free meditation for everyone.';

  @override
  String get shopLoadError => 'We couldn\'t load the shop right now.';

  @override
  String get shopOpenInBrowser => 'Open in browser';

  @override
  String get shopRemoveItem => 'Remove';

  @override
  String get shopIncreaseQuantity => 'Increase quantity';

  @override
  String get shopDecreaseQuantity => 'Decrease quantity';

  @override
  String get shopViewBag => 'View bag';

  @override
  String get shopMoreDetails => 'Details';

  @override
  String shopBagItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get shopSeeAll => 'See all';

  @override
  String get shopAddOnsTitle => 'Add a little something';

  @override
  String get shopSizeGuide => 'Size guide';

  @override
  String get shopSizeChartNote =>
      'Garment measurements laid flat, from the supplier. They can vary by up to 2 in (5 cm), so compare with a tee you own.';

  @override
  String get shopMeasureLength => 'Length';

  @override
  String get shopMeasureWidth => 'Width';

  @override
  String get shopMeasureSleeve => 'Sleeve';

  @override
  String get shopInches => 'in';

  @override
  String get shopCentimetres => 'cm';

  @override
  String get timerTitle => 'Timer';

  @override
  String get timerModeStopwatch => 'Stopwatch';

  @override
  String get timerHoursLabel => 'Hours';

  @override
  String get timerMinutesLabel => 'Minutes';

  @override
  String get timerStopwatchCaption =>
      'The clock counts up from zero, for up to 5 hours. Tap “End session” when you\'re done and your session is saved.';

  @override
  String get timerStart => 'Start';

  @override
  String get timerEndSession => 'End session';

  @override
  String get timerElapsed => 'elapsed';

  @override
  String get timerTooShort => 'Sessions under a minute aren\'t saved';

  @override
  String timerHistoryTitle(String duration) {
    return 'Timer · $duration';
  }

  @override
  String timerPresetSemantics(int minutes) {
    return '$minutes minutes';
  }

  @override
  String get soundNeedsConnection => 'Not downloaded. Connect to play';

  @override
  String get timerStopwatchTitle => 'Sit for as long as you like';

  @override
  String get openTimer => 'Open timer';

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
  String get timerBells => 'Bells';

  @override
  String get timerStartBell => 'At the start';

  @override
  String get timerEndBell => 'At the end';

  @override
  String get timerBellRepeats => 'Times it rings';

  @override
  String timerBellRepeatCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      one: '1 time',
    );
    return '$_temp0';
  }

  @override
  String timerBellEvery(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Every $minutes minutes',
      one: 'Every 1 minute',
    );
    return '$_temp0';
  }

  @override
  String get timerBellInterval => 'Bell every…';

  @override
  String get timerBellsOff => 'None';

  @override
  String get timerRandomBells => 'Random bells';

  @override
  String timerRandomBellCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bells',
      one: '1 bell',
    );
    return '$_temp0';
  }

  @override
  String get timerExtraTime => 'Extra time';

  @override
  String get timerExtraTimeDescription =>
      'When the time is up, the clock keeps counting. Tap “End session” to finish.';

  @override
  String timerExtraTimeElapsed(String time) {
    return 'Extra time +$time';
  }

  @override
  String get timerBackgroundTitle => 'Screen';

  @override
  String get timerBackgroundAnimation => 'Animation';

  @override
  String get timerBackgroundImage => 'Gradients';

  @override
  String get timerBackgroundColor => 'Colors';

  @override
  String get timerBackgroundNone => 'Black';

  @override
  String get timerBackgroundBreathing => 'Breathing';

  @override
  String get timerBackgroundWaves => 'Waves';

  @override
  String get timerBackgroundParticles => 'Particles';

  @override
  String get timerBackgroundSunrise => 'Sunrise';

  @override
  String get timerBackgroundMist => 'Mist';

  @override
  String get timerBackgroundNight => 'Night';

  @override
  String get timerBackgroundSlate => 'Slate';

  @override
  String get timerBackgroundForest => 'Forest';

  @override
  String get timerBackgroundPlum => 'Plum';

  @override
  String get timerBackgroundOcean => 'Ocean';

  @override
  String get timerBackgroundCream => 'Cream';

  @override
  String get timerBackgroundIce => 'Ice';

  @override
  String get timerBackgroundRose => 'Rose';

  @override
  String get timerBackgroundLavender => 'Lavender';

  @override
  String timerExtraTimeCount(String time) {
    return '+$time';
  }

  @override
  String get timerSavedPresets => 'Your saved timers';

  @override
  String get timerSavePreset => 'Save these settings';

  @override
  String get timerPresetName => 'Name';

  @override
  String get timerPresetSave => 'Save';

  @override
  String get timerPresetCancel => 'Cancel';

  @override
  String timerDeletePresetQuestion(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get timerPresetDelete => 'Delete';

  @override
  String get timerPresetLimit =>
      'You have 20 timers. Delete one to save another.';

  @override
  String get timerPresetWriteError => 'Unable to save the change. Try again.';

  @override
  String get timerStopError => 'Unable to stop the timer. Try again.';

  @override
  String get bellSoundActual => 'Classic bell';

  @override
  String get bellSoundTibetanBowl => 'Tibetan bowl';

  @override
  String get bellSoundWoodBlock => 'Wood block';

  @override
  String get bellSoundSmallBell => 'Small bell';

  @override
  String get bellSoundSoftGong => 'Soft gong';

  @override
  String get bellSoundCrystalBowl => 'Crystal bowl';

  @override
  String get bellSoundTuningFork => 'Tuning fork';

  @override
  String get bellSoundWindGong => 'Wind gong';

  @override
  String get bellSoundFrameDrum => 'Frame drum';

  @override
  String get bellSoundHandpan => 'Handpan';

  @override
  String get bellSoundRainstick => 'Rainstick';

  @override
  String get bellSoundTempleBell => 'Temple bell';

  @override
  String get bellSoundLargeBowl => 'Large bowl';

  @override
  String get bellSoundTingsha => 'Tingsha cymbals';

  @override
  String get bellSoundKalimba => 'Kalimba';

  @override
  String get bellSoundBambooFlute => 'Bamboo flute';

  @override
  String get bellSoundWindChimes => 'Wind chimes';

  @override
  String bellSoundSelection(String name) {
    return 'Sound: $name';
  }

  @override
  String bellSoundPreview(String name) {
    return 'Preview $name';
  }

  @override
  String get timerExit => 'Exit';

  @override
  String get timerEndConfirmTitle => 'End the session?';

  @override
  String timerEndConfirmBody(int minutes) {
    return 'You\'ve meditated $minutes min.';
  }

  @override
  String get timerShortSessionWarning =>
      'You\'ve meditated less than a minute. Sessions under a minute aren\'t saved.';

  @override
  String get timerEndConfirmAction => 'End';

  @override
  String get timerKeepMeditating => 'Keep meditating';

  @override
  String get timerExitConfirmTitle => 'Leave the session?';

  @override
  String timerExitConfirmBody(int minutes) {
    return 'You\'ve meditated $minutes min. Do you want to save them?';
  }

  @override
  String get timerSaveAndExit => 'Save and exit';

  @override
  String get timerExitWithoutSaving => 'Exit without saving';

  @override
  String get timerPaused => 'Paused';

  @override
  String get timerPrepLabel => 'Get ready';

  @override
  String timerTimeLeftSemantics(String form, String time) {
    String _temp0 = intl.Intl.selectLogic(form, {
      'one': '$time left',
      'other': '$time left',
    });
    return '$_temp0';
  }

  @override
  String timerTimeElapsedSemantics(String time) {
    return '$time so far';
  }

  @override
  String timerSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String timerSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String timerSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds seconds',
      one: '1 second',
    );
    return '$_temp0';
  }

  @override
  String timerSpokenTimeLeft(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes left',
      one: '1 minute left',
    );
    return '$_temp0';
  }

  @override
  String timerStageLabel(String stage, int index, int total) {
    return '$stage · part $index of $total';
  }

  @override
  String get timerDone => 'Done';

  @override
  String get timerHeadphonesPaused =>
      'Session paused: your headphones were disconnected';

  @override
  String get timerOtherAudioPaused =>
      'Session paused: another app started playing';

  @override
  String get timerAlertsChannel => 'Timer alerts';

  @override
  String get timerEndBackupChannel => 'Timer end';

  @override
  String get timerEndBackupTitle => 'Your meditation is over';

  @override
  String timerEndBackupBody(int minutes) {
    return 'Your $minutes min are up.';
  }

  @override
  String get timerEndBackupSilentChannel => 'Timer end (vibration only)';

  @override
  String get timerLaunchBusy =>
      'You already have a session in progress. End it to start another.';

  @override
  String get timerDndRuleName => 'Meditation timer';

  @override
  String timerRecoveredSession(int minutes) {
    return 'We saved your $minutes-min session.';
  }

  @override
  String get timerPrepTitle => 'Before you start';

  @override
  String get timerPrepDescription =>
      'A short countdown to settle in. It doesn\'t count as meditation time.';

  @override
  String get timerPrepOff => 'No wait';

  @override
  String timerPrepSecondsOption(int seconds) {
    return '$seconds s';
  }

  @override
  String timerPrepMinutesOption(int minutes) {
    return '$minutes min';
  }

  @override
  String get timerZeroHint => 'Choose at least 1 minute to start.';

  @override
  String get timerStartError => 'Couldn\'t start the timer. Please try again.';

  @override
  String statsBeforeSignIn(int sessions, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sessions',
      one: '1 session',
    );
    return 'On this phone, before you signed in: $_temp0, $minutes min.';
  }

  @override
  String get timerExitFailed =>
      'Couldn\'t leave the session. Please try again.';

  @override
  String get timerVolumeZeroTitle => 'Your volume is at zero';

  @override
  String get timerVolumeZeroBody =>
      'You won\'t hear the bells. Turn up your media volume.';

  @override
  String get timerStartAnyway => 'Start anyway';

  @override
  String get timerExtraTimeBellHint =>
      'Turn on the end bell so you know when the time is up.';

  @override
  String timerPresetAutoName(String duration, String bell) {
    return '$duration · $bell';
  }

  @override
  String get timerManagePresets => 'Edit saved timers';

  @override
  String get timerPresetRename => 'Rename';

  @override
  String get timerPresetUpdate => 'Save current settings';

  @override
  String get timerPresetUpdated => 'Changes saved';

  @override
  String get timerPresetMoveUp => 'Move up';

  @override
  String get timerPresetMoveDown => 'Move down';

  @override
  String timerPresetLoaded(String name) {
    return 'Loaded “$name”. Tap Start when you\'re ready.';
  }

  @override
  String timerPresetOptions(String name) {
    return 'Options for “$name”';
  }

  @override
  String get timerBellsSummaryNone => 'No bells';

  @override
  String get timerSummaryStart => 'at the start';

  @override
  String get timerSummaryEnd => 'at the end';

  @override
  String timerSummaryInterval(int minutes) {
    return 'every $minutes min';
  }

  @override
  String timerSummaryRandom(int count) {
    return '$count at random';
  }

  @override
  String get timerSummaryVibration => 'vibration';

  @override
  String get timerBellOutputTitle => 'How they alert you';

  @override
  String get timerBellOutputSound => 'Sound';

  @override
  String get timerBellOutputVibration => 'Vibration only';

  @override
  String get timerBellOutputBoth => 'Sound and vibration';

  @override
  String get timerBellOutputVibrationHint =>
      'Useful when you meditate next to others. Some phones don\'t vibrate while locked.';

  @override
  String get timerSpokenCues => 'Announce the time left';

  @override
  String get timerSpokenCuesDescription =>
      'A voice tells you when 10, 5 and 1 minutes are left.';

  @override
  String get timerStagesTitle => 'Session in parts';

  @override
  String get timerStagesDescription =>
      'For example: sitting, walking, sitting. Each part starts with its own bell.';

  @override
  String get timerStageSit => 'Sitting';

  @override
  String get timerStageWalk => 'Walking';

  @override
  String get timerStageRest => 'Rest';

  @override
  String get timerStageAdd => 'Add a part';

  @override
  String get timerStageRemove => 'Remove part';

  @override
  String timerStagesTotal(String duration) {
    return 'Total: $duration';
  }

  @override
  String get timerStageLimit => 'You can have up to 6 parts.';

  @override
  String get timerStageMinus => 'One minute less';

  @override
  String get timerStagePlus => 'One minute more';

  @override
  String timerHoursWheelLabel(int value) {
    return 'Hours: $value';
  }

  @override
  String timerMinutesWheelLabel(int value) {
    return 'Minutes: $value';
  }

  @override
  String timerCompletedTitle(String duration) {
    return 'You meditated $duration';
  }

  @override
  String get timerSaveNote => 'Save a note';

  @override
  String get timerRepeat => 'Repeat';

  @override
  String get timerNoteHint => 'What did you notice in your practice?';

  @override
  String get timerNoteSaved => 'Note saved';

  @override
  String get timerNoteError => 'Couldn\'t save your note. Please try again.';

  @override
  String get timerClosingFallback => 'Thank you for giving yourself this time.';

  @override
  String get timerHealthCardTitle => 'Save your minutes to Health';

  @override
  String get timerHealthCardBody =>
      'Your sessions are saved as mindful minutes. We only write; we never read your data.';

  @override
  String get timerHealthCardEnable => 'Turn on';

  @override
  String get timerHealthCardLater => 'Not now';

  @override
  String get timerSettingsSection => 'Timer';

  @override
  String get timerMixWithOthersTitle => 'Music from other apps';

  @override
  String get timerMixWithOthersSubtitle =>
      'Let music from other apps keep playing while you use the timer.';

  @override
  String get timerKeepScreenOnTitle => 'Keep the screen on';

  @override
  String get timerKeepScreenOnSubtitle =>
      'The screen stays on while you use the timer.';

  @override
  String get mindfulnessBellsTitle => 'Bells during the day';

  @override
  String get mindfulnessBellsSubtitle =>
      'A gentle reminder to pause and breathe.';

  @override
  String mindfulnessBellsFrom(String time) {
    return 'From $time';
  }

  @override
  String mindfulnessBellsUntil(String time) {
    return 'Until $time';
  }

  @override
  String mindfulnessBellsEvery(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Every $hours hours',
      one: 'Every hour',
    );
    return '$_temp0';
  }

  @override
  String get mindfulnessBellNotificationTitle => 'Mindfulness bell';

  @override
  String get mindfulnessBellNotificationBody => 'Pause and take a breath.';

  @override
  String get mindfulnessBellsPermissionNeeded =>
      'Turn on notifications to get the bells.';

  @override
  String timerShortcutMinutes(int minutes) {
    return '$minutes-min timer';
  }

  @override
  String get timerShortcutLast => 'Repeat last timer';

  @override
  String get timerHousePracticesTitle => 'House practices';

  @override
  String get mantraCounterTitle => 'Mantra counter';

  @override
  String get mantraCounterHint => 'Tap anywhere on the screen to count.';

  @override
  String mantraCounterBeads(int count, int total) {
    return '$count of $total';
  }

  @override
  String mantraCounterRounds(int rounds) {
    String _temp0 = intl.Intl.pluralLogic(
      rounds,
      locale: localeName,
      other: '$rounds rounds',
      one: '1 round',
      zero: 'No rounds yet',
    );
    return '$_temp0';
  }

  @override
  String get mantraCounterTapAction => 'Count';

  @override
  String get mantraCounterMenu => 'Counter options';

  @override
  String get mantraCounterReset => 'Start over';

  @override
  String get mantraCounterResetConfirm =>
      'Start the count over? Your total stays the same.';

  @override
  String get mantraTotalSwitch => 'Keep my total';

  @override
  String mantraTotalValue(int total) {
    return 'Total: $total';
  }

  @override
  String get mantraTotalAdd => 'Add counts';

  @override
  String get mantraTotalAddHint => 'Counts done outside the app';

  @override
  String get mantraTotalAddConfirm => 'Add';

  @override
  String get mantraTotalClear => 'Delete my total';

  @override
  String get mantraTotalClearConfirm =>
      'Delete your total? This can\'t be undone.';

  @override
  String get mantraPrivacyNote => 'Your counts are saved only on this phone.';

  @override
  String get reminderActionSit3 => 'Sit for 3 min';

  @override
  String get reminderActionNotToday => 'Not today';

  @override
  String get timerSessionNounDefault => 'session';

  @override
  String timerSavedSessionNoun(String noun, int minutes) {
    return 'We saved your $noun of $minutes min.';
  }

  @override
  String get settingsTimerOnlyTitle => 'Just the timer';

  @override
  String get settingsTimerOnlyOpen => 'Open the app on the timer';

  @override
  String get settingsTimerOnlySkipEnd => 'Skip the end screen';

  @override
  String get settingsExportPractice => 'Export my practice';

  @override
  String get settingsExportPracticeSubtitle =>
      'CSV file with the sessions saved on this phone.';

  @override
  String get exportCsvHeader => 'date,time,kind,minutes,content,source';

  @override
  String get exportKindTimer => 'timer';

  @override
  String get exportKindGuided => 'guided';

  @override
  String get exportKindManual => 'manual';

  @override
  String get exportSourceAccount => 'account';

  @override
  String get exportSourceDevice => 'this phone';

  @override
  String get exportEmpty => 'There are no sessions to export yet.';

  @override
  String get exportFailed => 'Couldn\'t create the file. Please try again.';

  @override
  String get exportShareSubject => 'My practice';

  @override
  String get timerNoteConflict =>
      'You already saved another note for this session. Your text is still here so you can copy it.';

  @override
  String get timerNoteUnconfirmed =>
      'We couldn\'t confirm your note. Try again.';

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
      'Tap and hold to drag items into your preferred order';

  @override
  String get announcementUnavailable =>
      'This announcement is no longer available.';

  @override
  String get announcementOpenFailed =>
      'Couldn\'t open the announcement. Check your connection and try again.';

  @override
  String get moreTab => 'More';

  @override
  String get moreTabTitle => 'More';

  @override
  String get moreSectionPractice => 'Practice & Community';

  @override
  String get moreSectionAccount => 'Account';

  @override
  String get moreSectionSupport => 'Support & Legal';

  @override
  String get moreSadhanasTitle => 'Sadhanas & texts';

  @override
  String get moreSadhanasSubtitle => 'Study texts and prayers';

  @override
  String get moreSanghasTitle => 'Sanghas & community';

  @override
  String get moreSanghasSubtitle => 'Groups, sessions and spaces';

  @override
  String get moreEmailLinkTitle => 'Link email / Recover account';

  @override
  String get moreEmailLinkSubtitle =>
      'Keep your practice synced across devices';

  @override
  String moreEmailLinkedSubtitle(String email) {
    return 'Linked: $email';
  }

  @override
  String get moreVoluntarySupportTitle => 'Voluntary donations';

  @override
  String get moreVoluntarySupportSubtitle =>
      'Voluntary support for the organization';

  @override
  String get moreHelpContactTitle => 'Help & contact';

  @override
  String get moreHelpContactSubtitle => 'General support and contact channels';

  @override
  String get morePrivacyTermsTitle => 'Privacy & terms';

  @override
  String get morePrivacyTermsSubtitle => 'Privacy notice and terms of use';

  @override
  String get moreSettingsSubtitle =>
      'Preferences, reminders and device options';

  @override
  String get pausedMembershipTitle => 'Student access paused';

  @override
  String get pausedMembershipBody =>
      'Your student access is paused. Contact your sangha coordination team to review your status.';

  @override
  String get pausedMembershipContactsTitle => 'Sangha coordination';

  @override
  String get pausedMembershipPublicToolsTitle => 'Open tools still available';

  @override
  String get pausedMembershipOpenTimer => 'Meditation timer';

  @override
  String get pausedMembershipOpenCalendar => 'Public teachings calendar';

  @override
  String get pausedMembershipOpenSadhanas => 'Sadhanas & texts';

  @override
  String get pausedMembershipContactCoordinator => 'Coordinator';

  @override
  String get emailLinkTitle => 'Link email or recover account';

  @override
  String get emailLinkIntro =>
      'Enter your email address. We will send you a one-time code to link this device or recover your existing account.';

  @override
  String get emailLinkEmailLabel => 'Email address';

  @override
  String get emailLinkEmailHint => 'name@example.com';

  @override
  String get emailLinkSendCode => 'Send code';

  @override
  String emailLinkCodeSent(String email) {
    return 'We sent a verification code to $email.';
  }

  @override
  String get emailLinkCodeLabel => 'Verification code';

  @override
  String get emailLinkCodeHint => '6-digit code';

  @override
  String get emailLinkConfirm => 'Confirm code';

  @override
  String get emailLinkChangeEmail => 'Use another email';

  @override
  String get emailLinkSuccess => 'Your email is now linked.';

  @override
  String get emailLinkSuccessRecovered =>
      'Account recovered. Syncing your latest state…';

  @override
  String get emailLinkErrorInvalidEmail => 'Enter a valid email address.';

  @override
  String get emailLinkErrorInvalidCode =>
      'The code is not valid or has expired.';

  @override
  String get emailLinkErrorMergeBlocked =>
      'This device already has active content or history that cannot be merged automatically. Contact support for help.';

  @override
  String get emailLinkErrorRateLimited =>
      'Too many attempts. Please wait a few minutes and try again.';

  @override
  String get emailLinkErrorGeneric =>
      'We couldn\'t complete this step. Check your connection and try again.';

  @override
  String get casaTibetOnboardingWelcomeTitle => 'Welcome to Casa Tíbet';

  @override
  String get casaTibetOnboardingWelcomeBody =>
      'A calm space to accompany your daily meditation practice, studies, and sangha community.';

  @override
  String get casaTibetOnboardingToolsTitle => 'Open tools for your practice';

  @override
  String get casaTibetOnboardingToolsBody =>
      'Everything you need to sit and study is ready from day one.';

  @override
  String get casaTibetOnboardingToolTimerTitle => 'Contemplative timer';

  @override
  String get casaTibetOnboardingToolTimerDesc =>
      'Bell intervals, preparation and mantra counter.';

  @override
  String get casaTibetOnboardingToolCalendarTitle =>
      'Public teachings calendar';

  @override
  String get casaTibetOnboardingToolCalendarDesc =>
      'Follow upcoming classes, talks and community events.';

  @override
  String get casaTibetOnboardingToolSadhanasTitle => 'Sadhanas & study texts';

  @override
  String get casaTibetOnboardingToolSadhanasDesc =>
      'Read practice texts calmly with adjustable typography.';

  @override
  String get casaTibetOnboardingRemindersTitle => 'Optional practice reminders';

  @override
  String get casaTibetOnboardingRemindersBody =>
      'If you wish, we can send a gentle reminder for your daily practice. You can change or turn it off anytime in Settings.';

  @override
  String get casaTibetOnboardingEnableReminders => 'Enable reminders';

  @override
  String get casaTibetOnboardingSkipReminders => 'Not now, get started';

  @override
  String get casaTibetOnboardingContinue => 'Continue';

  @override
  String get policyViewerTitle => 'Privacy & terms';

  @override
  String get policyTabPrivacy => 'Privacy';

  @override
  String get policyTabTerms => 'Terms';

  @override
  String get policyOfflineNotice =>
      'Showing local summary because the latest published document could not be loaded.';

  @override
  String get policyFallbackPrivacyTitle => 'Privacy notice';

  @override
  String get policyFallbackPrivacyBody =>
      'Your meditation logs, journals and account preferences are treated as sensitive personal data and belong exclusively to this installation. You may request account deletion at any time from Settings or the public web deletion page.';

  @override
  String get policyFallbackTermsTitle => 'Terms of use';

  @override
  String get policyFallbackTermsBody =>
      'This application accompanies personal contemplation and community study. Open tools are provided without obligation, and community spaces follow shared norms of respect and confidentiality.';

  @override
  String get policyRetry => 'Retry';

  @override
  String policyVersionLabel(int version) {
    return 'Version $version';
  }

  @override
  String get helpContactTitle => 'Help & contact';

  @override
  String get helpContactIntro =>
      'If you have questions about the app, your account or your sangha, write to our support team.';

  @override
  String get helpContactEmailLabel => 'General support';

  @override
  String get helpContactSendEmail => 'Write by email';

  @override
  String get helpContactAccountSection => 'Account & privacy';

  @override
  String get helpContactVersionLabel => 'App version';

  @override
  String get contextualDonationTitle => 'Voluntary support';

  @override
  String get contextualDonationHeading => 'Generosity (dana)';

  @override
  String contextualDonationBody(String brandName) {
    return 'If you wish to sustain the teachings, activities and community work of $brandName, you can make a completely voluntary donation on our external site.';
  }

  @override
  String get contextualDonationNote =>
      'Every contribution is a free expression of generosity toward the organization.';

  @override
  String get contextualDonationOpenButton => 'Open voluntary support page';

  @override
  String get contextualDonationNotConfigured =>
      'No external support page is configured right now.';

  @override
  String get webDeletionCodeMenuTitle => 'Web deletion code';

  @override
  String get generateWebDeletionCode => 'Generate web deletion code';

  @override
  String get webDeletionCodeDialogTitle => 'Web deletion code';

  @override
  String webDeletionCodeDialogBody(int minutes) {
    return 'Use this temporary code on our public account deletion page. It expires in $minutes minutes.';
  }

  @override
  String get webDeletionCodeCopy => 'Copy code';

  @override
  String get webDeletionCodeCopied => 'Code copied to clipboard';

  @override
  String get webDeletionCodeFailed =>
      'We couldn\'t generate a code right now. Check your connection and try again.';

  @override
  String get modularCustomizeParts => 'Customize parts';

  @override
  String get modularSheetTitle => 'Customize parts';

  @override
  String get modularPresetFull => 'Full';

  @override
  String get modularPresetPracticeOnly => 'Practice only';

  @override
  String get modularSavePreset => 'Save setup';

  @override
  String get modularPresetNameHint => 'Name for this setup';

  @override
  String get modularPresetSaved => 'Setup saved';

  @override
  String get modularVariantFull => 'Full';

  @override
  String get modularVariantShort => 'Short';

  @override
  String get modularVariantSilence => 'Silence';

  @override
  String get modularVariantSkip => 'Skip';

  @override
  String get modularGroupPreliminaries => 'Preliminaries';

  @override
  String get modularGroupPractice => 'Main practice';

  @override
  String get modularGroupDedication => 'Dedication';

  @override
  String get modularGroupOther => 'Practice blocks';

  @override
  String get modularEntitlementNotice =>
      'Customizing parts and pauses requires an active membership. You can still start the full meditation as recommended.';

  @override
  String get modularRememberLastChoice => 'Remember my last choice';

  @override
  String get bardoTitle => 'Bardo prayers';

  @override
  String get bardoSubtitle =>
      'Dedicated merit for loved ones and animals in transition';

  @override
  String get bardoEmpty => 'There are no active Bardo prayers right now.';

  @override
  String get bardoAddButton => 'Add prayer';

  @override
  String get bardoCreateTitle => 'New Bardo prayer';

  @override
  String get bardoSubjectPerson => 'Person';

  @override
  String get bardoSubjectPet => 'Animal / Pet';

  @override
  String get bardoNameLabel => 'Name';

  @override
  String get bardoRelationLabel => 'Relation or note (optional)';

  @override
  String get bardoDeathDateLabel => 'Date of passing';

  @override
  String get bardoDeathTimeLabel => 'Time of passing (optional)';

  @override
  String get bardoSaveButton => 'Publish prayer';

  @override
  String get bardoErrorFutureDate => 'Date and time cannot be in the future.';

  @override
  String get bardoErrorInvalidTime =>
      'That local time does not exist on the selected date.';

  @override
  String get bardoStageImmediate => 'First 45 minutes';

  @override
  String get bardoStageUnconscious => 'Days 1 to 3 — Initial transition';

  @override
  String bardoStageCycle(int cycle, int day) {
    return 'Cycle $cycle of 7 · Day $day of 52';
  }

  @override
  String get bardoTransitionDayBadge => 'Cycle transition day';

  @override
  String bardoMeritCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meditations dedicated',
      one: '1 meditation dedicated',
      zero: 'No dedications yet',
    );
    return '$_temp0';
  }

  @override
  String get bardoDedicateButton => 'Dedicate merit';

  @override
  String get bardoDedicatedDone => 'Merit dedicated';

  @override
  String get bardoEndScreenTitle => 'Dedicate the merit of this practice';

  @override
  String get bardoEndScreenSubtitle =>
      'Tap once to dedicate your session to someone in the Bardo.';

  @override
  String get moreJourneysTitle => 'Guided journeys';

  @override
  String get moreJourneysSubtitle =>
      'Step-by-step programs to deepen your practice';

  @override
  String get moreJournalTitle => 'Practice journal';

  @override
  String get moreJournalSubtitle => 'Private meditation and dream notes';

  @override
  String get moreAttentionTitle => 'Attention check-in';

  @override
  String get moreAttentionSubtitle =>
      'Capture a brief moment of clarity and presence';

  @override
  String get moreMembershipTitle => 'Membership';

  @override
  String get moreMembershipSubtitle =>
      'Unlock modular meditations and the full library';

  @override
  String get moreMembershipActiveSubtitle => 'Active membership';

  @override
  String get paywallTitle => 'Intronauts Membership';

  @override
  String get paywallHeadline => 'Deepen your practice at your own pace';

  @override
  String get paywallSubtitle =>
      'Unlock customizable modular meditations, guided journeys, and member recordings.';

  @override
  String get paywallBenefitModular =>
      'Customize parts, silence pauses, and presets in modular meditations';

  @override
  String get paywallBenefitJourneys =>
      'Full access to guided journeys and member library';

  @override
  String get paywallBenefitSync =>
      'Keep your presets and progress synced across devices';

  @override
  String get paywallActiveTitle => 'Your membership is active';

  @override
  String get paywallActiveBody =>
      'Thank you for supporting this space. You have full access.';

  @override
  String get paywallCtaSubscribe => 'Continue with this plan';

  @override
  String get paywallRestoreButton => 'Restore purchases';

  @override
  String get paywallRestoring => 'Checking previous purchases...';

  @override
  String get paywallRestoreSuccess => 'Membership restored successfully.';

  @override
  String get paywallRestoreNone => 'No active purchases found to restore.';

  @override
  String get paywallPurchaseSuccess =>
      'Membership activated. Refreshing access...';

  @override
  String get paywallPurchaseCancelled => 'Purchase cancelled.';

  @override
  String get paywallPurchasePending =>
      'Your purchase is pending confirmation from the store.';

  @override
  String get paywallPurchaseError =>
      'We could not complete your purchase. Please try again.';

  @override
  String get paywallNoPlans => 'No subscription plans are available right now.';

  @override
  String get paywallSandboxNotice =>
      'Sandbox preview mode: no real charge will be made.';

  @override
  String get paywallLegalNote =>
      'Subscriptions auto-renew unless cancelled in your store account settings.';

  @override
  String get paywallTermsLink => 'Terms & privacy';

  @override
  String get journeysTitle => 'Guided journeys';

  @override
  String get journeysEmptyTitle => 'No journeys available yet';

  @override
  String get journeysEmptyBody =>
      'When your organization publishes guided programs they will appear here.';

  @override
  String get journeysEnrollButton => 'Start journey';

  @override
  String get journeysEnrolledBadge => 'In progress';

  @override
  String get journeysCompletedBadge => 'Completed';

  @override
  String get journeysStepCompleteButton => 'Mark step complete';

  @override
  String get journeysStepCompletedLabel => 'Completed';

  @override
  String get journeysOpenPracticeButton => 'Open practice';

  @override
  String journeysProgressLabel(int completed, int total) {
    return '$completed of $total steps completed';
  }

  @override
  String get journeysLoadError => 'We could not load guided journeys.';

  @override
  String get journalTitle => 'Practice journal';

  @override
  String get journalNewEntry => 'New entry';

  @override
  String get journalEditEntry => 'Edit entry';

  @override
  String get journalEmptyTitle => 'Your journal is empty';

  @override
  String get journalEmptyBody =>
      'Save short reflections after meditating or record dream notes privately.';

  @override
  String get journalEntryTitleLabel => 'Title (optional)';

  @override
  String get journalEntryBodyLabel => 'Reflection or note';

  @override
  String get journalEntryTypePractice => 'Practice';

  @override
  String get journalEntryTypeDream => 'Dream';

  @override
  String get journalEntryTypeReflection => 'Reflection';

  @override
  String get journalSaveButton => 'Save entry';

  @override
  String get journalSavedToast => 'Entry saved to your journal.';

  @override
  String get journalLoadError => 'We could not load your practice journal.';

  @override
  String journalSummaryTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
      zero: 'No entries',
    );
    return '$_temp0';
  }

  @override
  String get attentionTitle => 'Attention check-in';

  @override
  String get attentionPrompt => 'How is your attention right now?';

  @override
  String get attentionClarityLabel => 'Clarity and presence';

  @override
  String get attentionLevelLow => 'Scattered';

  @override
  String get attentionLevelMedium => 'Present';

  @override
  String get attentionLevelHigh => 'Very clear';

  @override
  String get attentionNoteLabel => 'Short note (optional)';

  @override
  String get attentionNoteHint => 'e.g. steady breath, restless mind...';

  @override
  String get attentionSubmitButton => 'Record check-in';

  @override
  String get attentionSubmittedToast => 'Check-in recorded.';

  @override
  String get attentionHistoryTitle => 'Recent check-ins';

  @override
  String get attentionHistoryEmpty => 'No attention check-ins recorded yet.';

  @override
  String get attentionLoadError => 'We could not load attention check-ins.';

  @override
  String get settingsHealthTitle => 'Health (Apple Health / Health Connect)';

  @override
  String get settingsHealthSubtitle =>
      'Sync your meditation minutes with your device health app';

  @override
  String get moreDreamYogaTitle => 'Dream Yoga';

  @override
  String get moreDreamYogaSubtitle =>
      'Dream journal, daytime awareness & night ritual';

  @override
  String get dreamYogaTitle => 'Dream Yoga';

  @override
  String get dreamYogaUnavailable =>
      'Dream Yoga is not available for this account right now.';

  @override
  String get dreamYogaLaunchUnavailable =>
      'This Dream Yoga reminder is no longer active or available.';

  @override
  String get dreamYogaSettingsTooltip => 'Dream Yoga settings';

  @override
  String get dreamYogaTabWake => 'Wake';

  @override
  String get dreamYogaTabDaytime => 'Day';

  @override
  String get dreamYogaTabNight => 'Night';

  @override
  String get dreamYogaTabPatterns => 'Patterns';

  @override
  String get dreamYogaHeroWakeTitle => 'Wake — Record your dream before moving';

  @override
  String get dreamYogaHeroWakeBody =>
      'Stay still for a few breaths and capture images, feelings, or dream signs while they are fresh.';

  @override
  String get dreamYogaHeroWakeCta => 'Record dream';

  @override
  String get dreamYogaHeroDaytimeTitle =>
      'Day — Prospective memory & illusory nature';

  @override
  String get dreamYogaHeroDaytimeBody =>
      'Pause through the day to recognize your 4 daily targets and notice the dreamlike quality of experience.';

  @override
  String get dreamYogaHeroDaytimeCta => 'Open daytime practice';

  @override
  String get dreamYogaHeroNightTitle => 'Night — Prepare your evening ritual';

  @override
  String get dreamYogaHeroNightBody =>
      'Settle your posture, visualize clarity at the throat, and carry a calm lucid intention into sleep.';

  @override
  String get dreamYogaHeroNightCta => 'Start night ritual';

  @override
  String get dreamYogaRecordDreamCta => 'Record dream';

  @override
  String get dreamYogaLoadError => 'We could not load Dream Yoga right now.';

  @override
  String get dreamYogaEmptyJournalTitle => 'Your dream journal is empty';

  @override
  String get dreamYogaEmptyJournalBody =>
      'Record even a brief fragment or note “No recall” each morning to build dream memory.';

  @override
  String get dreamYogaUntitledEntry => 'Untitled dream';

  @override
  String get dreamYogaFilterAll => 'All';

  @override
  String get dreamYogaFilterLucidityLabel => 'Lucidity';

  @override
  String get dreamYogaFilterCategoryLabel => 'Dream sign';

  @override
  String get dreamYogaLocalAudioBadge => 'Local voice note';

  @override
  String get dreamYogaLoadMore => 'Load more';

  @override
  String get dreamYogaDeleteEntryTooltip => 'Delete dream entry';

  @override
  String get dreamYogaDeleteConfirmTitle => 'Delete dream entry?';

  @override
  String get dreamYogaDeleteConfirmBody =>
      'This will permanently delete the entry and any local voice note linked to it on this device.';

  @override
  String get dreamYogaDeleteConfirmAction => 'Delete';

  @override
  String get dreamYogaEntryDeleted => 'Dream entry deleted.';

  @override
  String get dreamYogaDeleteError =>
      'We could not delete this entry. Your local note was kept.';

  @override
  String get dreamYogaSessionSyncing =>
      'Confirming your account session. Try again in a moment.';

  @override
  String get dreamYogaRecallNone => 'No recall';

  @override
  String get dreamYogaRecallFragment => 'Fragment';

  @override
  String get dreamYogaRecallPartial => 'Partial';

  @override
  String get dreamYogaRecallVivid => 'Vivid';

  @override
  String get dreamYogaLucidityNonLucid => 'Non-lucid';

  @override
  String get dreamYogaLucidityPreLucid => 'Pre-lucid';

  @override
  String get dreamYogaLucidityLucid => 'Lucid';

  @override
  String get dreamYogaLucidityClearLight => 'Clear light';

  @override
  String get dreamYogaSignCatInnerAwareness => 'Inner awareness';

  @override
  String get dreamYogaSignCatAction => 'Action';

  @override
  String get dreamYogaSignCatForm => 'Form';

  @override
  String get dreamYogaSignCatContext => 'Context';

  @override
  String get dreamYogaStageRecall => 'Recall';

  @override
  String get dreamYogaStageRecognition => 'Recognition';

  @override
  String get dreamYogaStageStabilization => 'Stabilization';

  @override
  String get dreamYogaStageTransformation => 'Transformation';

  @override
  String get dreamYogaStageIllusoryEmptiness => 'Illusory nature';

  @override
  String get dreamYogaStageClearLightSleep => 'Clear light in deep sleep';

  @override
  String get dreamYogaCaptureModeText => 'Text';

  @override
  String get dreamYogaCaptureModeDictation => 'On-device dictation';

  @override
  String get dreamYogaCaptureModeAudioLocal => 'Local voice note';

  @override
  String get dreamYogaCaptureTitleNew => 'Wake dream capture';

  @override
  String get dreamYogaCaptureTitleEdit => 'Edit dream entry';

  @override
  String get dreamYogaCapturePrivacyNote =>
      'Private to you. Voice memos stay only on this device and are never uploaded.';

  @override
  String get dreamYogaDictateOnDevice => 'Dictate (on device)';

  @override
  String get dreamYogaDictateStop => 'Stop dictation';

  @override
  String get dreamYogaSttUnavailableNotice =>
      'Local dictation is not available on this device; use the keyboard or a local voice note.';

  @override
  String get dreamYogaMicPermissionDenied =>
      'Allow microphone access to use local voice capture.';

  @override
  String get dreamYogaVoiceNoteStart => 'Local voice note';

  @override
  String dreamYogaVoiceNoteStop(int seconds) {
    return 'Stop ($seconds s)';
  }

  @override
  String get dreamYogaVoiceNoteReady => 'Local voice note attached';

  @override
  String get dreamYogaVoiceNotePlay => 'Play';

  @override
  String get dreamYogaVoiceNotePause => 'Pause';

  @override
  String get dreamYogaVoiceNoteRemove => 'Remove audio';

  @override
  String get dreamYogaFieldTitleLabel => 'Title (optional)';

  @override
  String get dreamYogaFieldTitleHint => 'Short anchor phrase...';

  @override
  String get dreamYogaFieldNarrativeLabel => 'Dream narrative (optional)';

  @override
  String get dreamYogaFieldNarrativeHint =>
      'Write images, sensations, or fragments...';

  @override
  String get dreamYogaSectionRecall => 'Recall level';

  @override
  String get dreamYogaSectionLucidity => 'Lucidity';

  @override
  String get dreamYogaSectionDreamSigns => 'Dream signs (LaBerge)';

  @override
  String get dreamYogaDreamSignHint => 'Add a recurring sign...';

  @override
  String get dreamYogaDreamSignAdd => 'Add';

  @override
  String get dreamYogaDreamSignSuggestions => 'Your frequent signs';

  @override
  String get dreamYogaSectionPracticeStage => 'Contemplative stage (Wallace)';

  @override
  String get dreamYogaSectionContextToggles => 'Practice context';

  @override
  String get dreamYogaToggleNightRitual => 'Night ritual';

  @override
  String get dreamYogaToggleMild => 'MILD intention';

  @override
  String get dreamYogaToggleWbtb => 'WBTB';

  @override
  String get dreamYogaSaveEntryCta => 'Save dream';

  @override
  String get dreamYogaEntrySaved => 'Dream saved privately.';

  @override
  String get dreamYogaSaveError => 'We could not save right now. Try again.';

  @override
  String get dreamYogaDaytimeCounterTitle => 'Illusory nature';

  @override
  String dreamYogaDaytimeChecksToday(int count) {
    return 'Illusory-nature pauses today: $count';
  }

  @override
  String get dreamYogaDaytimeCheckCta => 'Is this a dream? (+1)';

  @override
  String get dreamYogaDaytimePauseTitle => '15-second contemplation pause';

  @override
  String get dreamYogaDaytimePauseStart => 'Start 15 s pause';

  @override
  String dreamYogaDaytimePauseRemaining(int seconds) {
    return '$seconds s remaining — rest in open awareness';
  }

  @override
  String get dreamYogaDaytimePauseDone =>
      'Pause complete. Carry this clarity forward.';

  @override
  String get dreamYogaDaytimeNextPrompt => 'Another cue';

  @override
  String get dreamYogaProspectiveTitle =>
      'Prospective memory — 4 daily targets';

  @override
  String get dreamYogaProspectiveSubtitle =>
      'Each time you notice one of today’s events, pause and ask whether you are dreaming.';

  @override
  String get dreamYogaTargetPending => 'Pending';

  @override
  String get dreamYogaTargetHit => 'Noticed it!';

  @override
  String get dreamYogaTargetMissed => 'Missed';

  @override
  String get dreamYogaDaytimeRemindersCardTitle => 'Daytime reminder window';

  @override
  String dreamYogaDaytimeRemindersSummary(int count, int start, int end) {
    return '$count cues/day · $start:00–$end:00';
  }

  @override
  String get dreamYogaDaytimeRemindersOff => 'Daytime reminders are turned off';

  @override
  String get dreamYogaAdjustSettings => 'Adjust';

  @override
  String get dreamYogaNightTabSummaryTitle => 'Tonight’s contemplative ritual';

  @override
  String get dreamYogaNightTabSummaryBody =>
      'Prepare sleeping-lion posture, throat visualization, MILD intention, and dedication in an ultra-dark amber view.';

  @override
  String get dreamYogaNightTabCompletedBadge => 'Completed tonight';

  @override
  String get dreamYogaNightTabOpenCta => 'Open night ritual';

  @override
  String get dreamYogaLinkedContentTitle => 'Linked teachings & practices';

  @override
  String get dreamYogaLinkedAudiosLabel => 'Guided audios';

  @override
  String get dreamYogaLinkedTextsLabel => 'Sadhanas & study texts';

  @override
  String get dreamYogaLinkedJourneysLabel => 'Guided journeys';

  @override
  String get dreamYogaNightScreenTitle => 'Night ritual';

  @override
  String get dreamYogaNightWbtbBanner =>
      'Optional WBTB awakening — stay calm, renew your lucid intention, and return gently to sleep.';

  @override
  String dreamYogaNightStepTimerStart(int seconds) {
    return 'Soft timer ($seconds s)';
  }

  @override
  String dreamYogaNightStepTimerRunning(int seconds) {
    return '$seconds s remaining';
  }

  @override
  String get dreamYogaNightStepTimerStop => 'Stop';

  @override
  String get dreamYogaNightMildFocusLabel => 'Dream sign for tonight’s MILD';

  @override
  String get dreamYogaNightMildFocusHint =>
      'e.g. flying, familiar room, sudden emotion...';

  @override
  String get dreamYogaNightMildSuggestedHint =>
      'Suggested from your recurring dream signs';

  @override
  String get dreamYogaNightMildAffirmationToggle =>
      'MILD intention set: “Next time I am dreaming, I will remember I am dreaming.”';

  @override
  String get dreamYogaNightDedicationToggle =>
      'Dedication of merit completed for the benefit of all beings';

  @override
  String get dreamYogaNightWbtbToggleTitle => 'Optional WBTB wake-up tonight';

  @override
  String dreamYogaNightWbtbToggleSubtitle(int hours, int minutes) {
    return 'Single-night local reminder on this device after $hours h $minutes min.';
  }

  @override
  String get dreamYogaNightSaveCta => 'Save tonight’s ritual';

  @override
  String get dreamYogaNightSaved => 'Tonight’s ritual saved.';

  @override
  String get dreamYogaNightSavedWbtbArmed =>
      'Ritual saved and tonight’s local WBTB reminder armed.';

  @override
  String get dreamYogaWbtbConsentTitle => 'Sleep care & optional WBTB';

  @override
  String get dreamYogaWbtbConsentDisclosure =>
      'This schedules a single-night, device-local reminder only. It does not detect sleep stages or REM. You can turn it off at any time.';

  @override
  String get dreamYogaWbtbConsentAccept => 'I understand and opt in';

  @override
  String get dreamYogaPatternsPrivacyNote =>
      '100% private — only you can see your dream patterns and statistics.';

  @override
  String dreamYogaPatternsWindowDays(int days) {
    return '$days days';
  }

  @override
  String get dreamYogaMetricRecallRate => 'Recall rate';

  @override
  String dreamYogaMetricRecallDetail(int recalled, int total) {
    return '$recalled of $total entries';
  }

  @override
  String get dreamYogaMetricStreak => 'Recall streak';

  @override
  String dreamYogaMetricStreakDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get dreamYogaMetricLucid => 'Lucid & clear light';

  @override
  String dreamYogaMetricPreLucidDetail(int count) {
    return '$count pre-lucid';
  }

  @override
  String get dreamYogaMetricProspective => 'Prospective memory';

  @override
  String dreamYogaMetricProspectiveDetail(int hits, int total) {
    return '$hits of $total targets';
  }

  @override
  String get dreamYogaMetricDaytimeChecks => 'Illusory pauses';

  @override
  String get dreamYogaPatternsCategoriesTitle =>
      'Dream sign categories (LaBerge)';

  @override
  String get dreamYogaPatternsTopSignsTitle => 'Most frequent dream signs';

  @override
  String get dreamYogaPatternsTopSignsEmpty =>
      'Add dream signs to your entries to discover recurring patterns.';

  @override
  String get dreamYogaPatternsUseForMild => 'Use for my MILD';

  @override
  String get dreamYogaPatternsStagesTitle => 'Contemplative stages (Wallace)';

  @override
  String get dreamYogaSettingsTitle => 'Dream Yoga settings';

  @override
  String get dreamYogaSettingsDaytimeSection => 'Daytime awareness reminders';

  @override
  String get dreamYogaSettingsDaytimeEnabled =>
      'Enable daytime illusory-nature cues';

  @override
  String dreamYogaSettingsFrequency(int count) {
    return 'Daily cues: $count';
  }

  @override
  String get dreamYogaSettingsStartHour => 'Window start';

  @override
  String get dreamYogaSettingsEndHour => 'Window end';

  @override
  String get dreamYogaSettingsDailyRemindersSection =>
      'Wake & evening reminders';

  @override
  String get dreamYogaSettingsMorningReminder => 'Morning capture reminder';

  @override
  String get dreamYogaSettingsNightReminder => 'Night ritual reminder';

  @override
  String get dreamYogaSettingsNotSet => 'Not set';

  @override
  String get dreamYogaSettingsClearTime => 'Turn off';

  @override
  String get dreamYogaSettingsExperienceSection => 'Night comfort & capture';

  @override
  String get dreamYogaSettingsUltraDarkTitle => 'Ultra-dark amber mode';

  @override
  String get dreamYogaSettingsUltraDarkSubtitle =>
      'Uses deep amber tones for wake capture and night ritual to protect your rest.';

  @override
  String get dreamYogaSettingsPreferredCapture => 'Preferred capture mode';

  @override
  String get dreamYogaSettingsWbtbSection => 'Optional WBTB awakening';

  @override
  String get dreamYogaSettingsWbtbOptIn => 'Allow optional WBTB reminder';

  @override
  String get dreamYogaSettingsWbtbOptInSubtitle =>
      'Off by default. Armed only per night from the night ritual.';

  @override
  String dreamYogaSettingsWbtbDelay(int hours, int minutes) {
    return 'Delay after bedtime: $hours h $minutes min';
  }

  @override
  String get dreamYogaSettingsSaveCta => 'Save settings';

  @override
  String get dreamYogaSettingsSaved => 'Dream Yoga settings saved.';

  @override
  String get dreamYogaSettingsWindowError =>
      'End hour must be later than start hour.';
}
