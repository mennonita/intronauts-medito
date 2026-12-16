import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @trackConfiguratorTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your practice'**
  String get trackConfiguratorTitle;

  /// No description provided for @trackConfiguratorTotalDuration.
  ///
  /// In en, this message translates to:
  /// **'Total duration'**
  String get trackConfiguratorTotalDuration;

  /// No description provided for @trackConfiguratorPauses.
  ///
  /// In en, this message translates to:
  /// **'Pauses between guidance'**
  String get trackConfiguratorPauses;

  /// No description provided for @trackConfiguratorAfter.
  ///
  /// In en, this message translates to:
  /// **'After \"{title}\"'**
  String trackConfiguratorAfter(String title);

  /// No description provided for @trackConfiguratorReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get trackConfiguratorReset;

  /// No description provided for @trackConfiguratorDecreasePause.
  ///
  /// In en, this message translates to:
  /// **'Decrease pause'**
  String get trackConfiguratorDecreasePause;

  /// No description provided for @trackConfiguratorIncreasePause.
  ///
  /// In en, this message translates to:
  /// **'Increase pause'**
  String get trackConfiguratorIncreasePause;

  /// No description provided for @trackConfiguratorStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get trackConfiguratorStart;

  /// No description provided for @trackConfiguratorError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t prepare the audio. Try again.'**
  String get trackConfiguratorError;

  /// No description provided for @trackConfiguratorConflict.
  ///
  /// In en, this message translates to:
  /// **'The meditation changed. Open it again.'**
  String get trackConfiguratorConflict;

  /// No description provided for @trackAudioUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This meditation is not available yet.'**
  String get trackAudioUnavailable;

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Intronauts'**
  String get appName;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get licenses;

  /// No description provided for @basedOnMeditoCredit.
  ///
  /// In en, this message translates to:
  /// **'Based on Medito, free software (AGPL v3)'**
  String get basedOnMeditoCredit;

  /// No description provided for @privacyPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicyTitle;

  /// No description provided for @unableToOpenPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Unable to open privacy policy'**
  String get unableToOpenPrivacyPolicy;

  /// No description provided for @meditoUrl.
  ///
  /// In en, this message translates to:
  /// **'https://meditofoundation.org/'**
  String get meditoUrl;

  /// No description provided for @downloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloads;

  /// No description provided for @volume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volume;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @backgroundSoundDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download. Tap to try again.'**
  String get backgroundSoundDownloadFailed;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @removed.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get removed;

  /// Snackbar action that reverses the removal just made
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// Accessibility label for a drag handle that reorders a list item
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get reorder;

  /// No description provided for @meditationProducts.
  ///
  /// In en, this message translates to:
  /// **'Shop to Support'**
  String get meditationProducts;

  /// No description provided for @blackFridayTitle.
  ///
  /// In en, this message translates to:
  /// **'Support Free Meditation'**
  String get blackFridayTitle;

  /// No description provided for @blackFridaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'This Black Friday, support free meditation for everyone. Your purchase helps keep Medito free and accessible to millions worldwide'**
  String get blackFridaySubtitle;

  /// No description provided for @blackFridaySeeAllButton.
  ///
  /// In en, this message translates to:
  /// **'Visit store'**
  String get blackFridaySeeAllButton;

  /// No description provided for @fromPrefix.
  ///
  /// In en, this message translates to:
  /// **'From '**
  String get fromPrefix;

  /// No description provided for @emptyDownloadsMessage.
  ///
  /// In en, this message translates to:
  /// **'It looks like you haven\'t downloaded anything yet. Downloads are useful to save mobile data or to access sessions in places without signal.'**
  String get emptyDownloadsMessage;

  /// No description provided for @meanWhileListen.
  ///
  /// In en, this message translates to:
  /// **'Meanwhile, you can listen to your'**
  String get meanWhileListen;

  /// No description provided for @retrying.
  ///
  /// In en, this message translates to:
  /// **'Retrying...'**
  String get retrying;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @statsSuccess.
  ///
  /// In en, this message translates to:
  /// **'Stats updated'**
  String get statsSuccess;

  /// No description provided for @shareStatsText.
  ///
  /// In en, this message translates to:
  /// **'I\'m practicing meditation with Intronauts. Come practice with me 💜'**
  String get shareStatsText;

  /// No description provided for @backgroundSounds.
  ///
  /// In en, this message translates to:
  /// **'Background Sound'**
  String get backgroundSounds;

  /// No description provided for @x06.
  ///
  /// In en, this message translates to:
  /// **'x0.6'**
  String get x06;

  /// No description provided for @x07.
  ///
  /// In en, this message translates to:
  /// **'x0.7'**
  String get x07;

  /// No description provided for @x08.
  ///
  /// In en, this message translates to:
  /// **'x0.8'**
  String get x08;

  /// No description provided for @x09.
  ///
  /// In en, this message translates to:
  /// **'x0.9'**
  String get x09;

  /// No description provided for @x1.
  ///
  /// In en, this message translates to:
  /// **'x1'**
  String get x1;

  /// No description provided for @searchMeditations.
  ///
  /// In en, this message translates to:
  /// **'Search meditations'**
  String get searchMeditations;

  /// Label of the search button in the floating navigation bar
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// Shown on the search page before anything is typed
  ///
  /// In en, this message translates to:
  /// **'Find a pack or a session. Try sleep, anxiety or focus.'**
  String get searchEmptyHint;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @tapToShare.
  ///
  /// In en, this message translates to:
  /// **'Tap to share'**
  String get tapToShare;

  /// No description provided for @id.
  ///
  /// In en, this message translates to:
  /// **'id'**
  String get id;

  /// No description provided for @env.
  ///
  /// In en, this message translates to:
  /// **'env'**
  String get env;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'email'**
  String get email;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'appVersion'**
  String get appVersion;

  /// No description provided for @deviceModel.
  ///
  /// In en, this message translates to:
  /// **'deviceModel'**
  String get deviceModel;

  /// No description provided for @deviceOs.
  ///
  /// In en, this message translates to:
  /// **'deviceOs'**
  String get deviceOs;

  /// No description provided for @devicePlatform.
  ///
  /// In en, this message translates to:
  /// **'devicePlatform'**
  String get devicePlatform;

  /// No description provided for @buildNumber.
  ///
  /// In en, this message translates to:
  /// **'buildNumber'**
  String get buildNumber;

  /// No description provided for @debugInfo.
  ///
  /// In en, this message translates to:
  /// **'Debug info'**
  String get debugInfo;

  /// No description provided for @explore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get explore;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'👋 Welcome'**
  String get welcome;

  /// No description provided for @thanksForSharing.
  ///
  /// In en, this message translates to:
  /// **'Thanks for sharing  💜'**
  String get thanksForSharing;

  /// No description provided for @thanksForSharingNeutral.
  ///
  /// In en, this message translates to:
  /// **'Happy face'**
  String get thanksForSharingNeutral;

  /// No description provided for @thanksForSharingHappy.
  ///
  /// In en, this message translates to:
  /// **'Neutral face'**
  String get thanksForSharingHappy;

  /// No description provided for @thanksForSharingSad.
  ///
  /// In en, this message translates to:
  /// **'Sad face'**
  String get thanksForSharingSad;

  /// No description provided for @min.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get min;

  /// No description provided for @hey.
  ///
  /// In en, this message translates to:
  /// **'👋 Hey'**
  String get hey;

  /// No description provided for @someThingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get someThingWentWrong;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Invalid Email.'**
  String get invalidEmail;

  /// No description provided for @emailForReceipt.
  ///
  /// In en, this message translates to:
  /// **'Email for Receipt'**
  String get emailForReceipt;

  /// No description provided for @emailForReceiptDescription.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send your donation receipt to this email address. This helps us identify your payment for support and records.'**
  String get emailForReceiptDescription;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Field is Required'**
  String get fieldRequired;

  /// No description provided for @invalidInput.
  ///
  /// In en, this message translates to:
  /// **'Invalid Input'**
  String get invalidInput;

  /// No description provided for @connectionTimeout.
  ///
  /// In en, this message translates to:
  /// **'Error connection timeout'**
  String get connectionTimeout;

  /// No description provided for @noInternetConnection.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get noInternetConnection;

  /// No description provided for @badRequest.
  ///
  /// In en, this message translates to:
  /// **'Bad request'**
  String get badRequest;

  /// No description provided for @unauthorizedRequest.
  ///
  /// In en, this message translates to:
  /// **'Session expired - please sign in again'**
  String get unauthorizedRequest;

  /// No description provided for @accessForbidden.
  ///
  /// In en, this message translates to:
  /// **'Access forbidden'**
  String get accessForbidden;

  /// No description provided for @apiNotFound.
  ///
  /// In en, this message translates to:
  /// **'Api not found'**
  String get apiNotFound;

  /// No description provided for @anErrorOccurred.
  ///
  /// In en, this message translates to:
  /// **'An unknown error occurred. Either we\'re having issues or you\'re offline.'**
  String get anErrorOccurred;

  /// No description provided for @unableToLoadAudio.
  ///
  /// In en, this message translates to:
  /// **'Unable to load audio. Please go back and try again'**
  String get unableToLoadAudio;

  /// No description provided for @loadingError.
  ///
  /// In en, this message translates to:
  /// **'It looks like you\'re offline or there was little hiccup from our end'**
  String get loadingError;

  /// No description provided for @timeout.
  ///
  /// In en, this message translates to:
  /// **'Oops! It seems like there was an error. If the problem persists, Close the app and try again.'**
  String get timeout;

  /// No description provided for @connectivityError.
  ///
  /// In en, this message translates to:
  /// **'Make sure you are connected to the internet to use Intronauts'**
  String get connectivityError;

  /// No description provided for @howDoYouFeel.
  ///
  /// In en, this message translates to:
  /// **'How do you feel after this session?'**
  String get howDoYouFeel;

  /// No description provided for @yourFeedbackHelpsUs.
  ///
  /// In en, this message translates to:
  /// **'Your feedback helps us improve our content and allows you to reflect on your experience.'**
  String get yourFeedbackHelpsUs;

  /// No description provided for @didYouKnow.
  ///
  /// In en, this message translates to:
  /// **'Did you know?'**
  String get didYouKnow;

  /// No description provided for @meditoReliesOnYourDonationsToSurvive.
  ///
  /// In en, this message translates to:
  /// **'Medito relies only on your donations to survive. We produce free content to help humanity.'**
  String get meditoReliesOnYourDonationsToSurvive;

  /// No description provided for @pickTimeHelpText.
  ///
  /// In en, this message translates to:
  /// **'Select your daily reminder time'**
  String get pickTimeHelpText;

  /// No description provided for @reminderNotificationScheduled.
  ///
  /// In en, this message translates to:
  /// **'Reminder notification scheduled at'**
  String get reminderNotificationScheduled;

  /// No description provided for @dailyReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Reminder'**
  String get dailyReminderTitle;

  /// No description provided for @setFor.
  ///
  /// In en, this message translates to:
  /// **'Set for'**
  String get setFor;

  /// No description provided for @signInSignUp.
  ///
  /// In en, this message translates to:
  /// **'Sign in / Sign up'**
  String get signInSignUp;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @stats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get stats;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @reminderNotificationCleared.
  ///
  /// In en, this message translates to:
  /// **'Reminder cancelled'**
  String get reminderNotificationCleared;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @areYouSure.
  ///
  /// In en, this message translates to:
  /// **'Are you sure?'**
  String get areYouSure;

  /// No description provided for @requestPermission.
  ///
  /// In en, this message translates to:
  /// **'Request Permission'**
  String get requestPermission;

  /// No description provided for @reminderPermissions.
  ///
  /// In en, this message translates to:
  /// **'Reminder Permissions'**
  String get reminderPermissions;

  /// No description provided for @weNeedYourPermissionReminder.
  ///
  /// In en, this message translates to:
  /// **'We need permission to send you reminders about tracking your meditation progress. This helps you maintain consistency in your practice.'**
  String get weNeedYourPermissionReminder;

  /// No description provided for @syncWithHealth.
  ///
  /// In en, this message translates to:
  /// **'Sync with Apple Health'**
  String get syncWithHealth;

  /// No description provided for @syncWithHealthConnect.
  ///
  /// In en, this message translates to:
  /// **'Sync with Health Connect'**
  String get syncWithHealthConnect;

  /// No description provided for @permissionExplanation.
  ///
  /// In en, this message translates to:
  /// **'Permissions set. To change them, go to Settings > Privacy and Security > Health > Intronauts'**
  String get permissionExplanation;

  /// No description provided for @permissionExplanationAndroid.
  ///
  /// In en, this message translates to:
  /// **'Permissions set. To change them, open Health Connect from your device settings.'**
  String get permissionExplanationAndroid;

  /// No description provided for @healthConnectNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Health Connect is required to sync. Install it from the Play Store?'**
  String get healthConnectNotInstalled;

  /// No description provided for @confirmDeletionTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Deletion'**
  String get confirmDeletionTitle;

  /// No description provided for @confirmDeletionFromPlayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Already Downloaded'**
  String get confirmDeletionFromPlayerTitle;

  /// No description provided for @confirmDeletionFromPlayerMessage.
  ///
  /// In en, this message translates to:
  /// **'This meditation is already in your downloads. Do you want to delete it?'**
  String get confirmDeletionFromPlayerMessage;

  /// No description provided for @confirmDeletionMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete'**
  String get confirmDeletionMessage;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @debugInfoCopied.
  ///
  /// In en, this message translates to:
  /// **'Debug info copied to clipboard'**
  String get debugInfoCopied;

  /// No description provided for @goToDownloads.
  ///
  /// In en, this message translates to:
  /// **'Go to Downloads'**
  String get goToDownloads;

  /// No description provided for @signInSuccess.
  ///
  /// In en, this message translates to:
  /// **'Sign in successful'**
  String get signInSuccess;

  /// No description provided for @signInError.
  ///
  /// In en, this message translates to:
  /// **'Sign in failed. Please try again.'**
  String get signInError;

  /// No description provided for @backgroundSoundsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Background sounds are disabled for this track'**
  String get backgroundSoundsDisabled;

  /// No description provided for @neww.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get neww;

  /// No description provided for @statsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load stats. Please try again later.'**
  String get statsLoadError;

  /// No description provided for @statsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading stats...'**
  String get statsLoading;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @statsErrorRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get statsErrorRetry;

  /// No description provided for @consistencyScore.
  ///
  /// In en, this message translates to:
  /// **'Consistency Score'**
  String get consistencyScore;

  /// No description provided for @totalTracksCompleted.
  ///
  /// In en, this message translates to:
  /// **'Total Tracks Completed'**
  String get totalTracksCompleted;

  /// No description provided for @totalTimeListened.
  ///
  /// In en, this message translates to:
  /// **'Total Time Listened'**
  String get totalTimeListened;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get days;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'day'**
  String get day;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get hours;

  /// No description provided for @hoursFull.
  ///
  /// In en, this message translates to:
  /// **'hours'**
  String get hoursFull;

  /// No description provided for @hourFull.
  ///
  /// In en, this message translates to:
  /// **'hour'**
  String get hourFull;

  /// No description provided for @minute.
  ///
  /// In en, this message translates to:
  /// **'minute'**
  String get minute;

  /// No description provided for @showConsistencyScore.
  ///
  /// In en, this message translates to:
  /// **'Show Consistency Score'**
  String get showConsistencyScore;

  /// No description provided for @gotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotIt;

  /// No description provided for @signUpLogInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Intronauts'**
  String get signUpLogInTitle;

  /// No description provided for @createAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccountTitle;

  /// No description provided for @signInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get signInAgain;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @createAccountButtonText.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccountButtonText;

  /// No description provided for @createAccountLogInButtonText.
  ///
  /// In en, this message translates to:
  /// **'Sign in or Sign up'**
  String get createAccountLogInButtonText;

  /// Primary button on the splash screen; starts the app as a guest
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// Secondary link on the splash screen to sign in or create an account
  ///
  /// In en, this message translates to:
  /// **'Sign in or sign up'**
  String get splashSignInOrSignUp;

  /// No description provided for @sendMeMyPasswordText.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get sendMeMyPasswordText;

  /// No description provided for @logInButtonText.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get logInButtonText;

  /// No description provided for @authenticationFailed.
  ///
  /// In en, this message translates to:
  /// **'Authentication failed'**
  String get authenticationFailed;

  /// No description provided for @invalidVerificationCode.
  ///
  /// In en, this message translates to:
  /// **'Invalid verification code. Please try again.'**
  String get invalidVerificationCode;

  /// No description provided for @errorPrefix.
  ///
  /// In en, this message translates to:
  /// **'Error: '**
  String get errorPrefix;

  /// No description provided for @retryInSeconds.
  ///
  /// In en, this message translates to:
  /// **'Retry in {seconds} s'**
  String retryInSeconds(Object seconds);

  /// No description provided for @resendCodeInSeconds.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {seconds} s'**
  String resendCodeInSeconds(Object seconds);

  /// No description provided for @byContinuingAgreeTo.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our '**
  String get byContinuingAgreeTo;

  /// No description provided for @andText.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get andText;

  /// No description provided for @emailVerificationText.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send you a code by email to verify your account'**
  String get emailVerificationText;

  /// No description provided for @createAccountBenefits.
  ///
  /// In en, this message translates to:
  /// **'• Track your mindfulness journey\n• Never lose your meditation progress\n• Build a lasting meditation practice 💜'**
  String get createAccountBenefits;

  /// No description provided for @loginBenefits.
  ///
  /// In en, this message translates to:
  /// **'• Download your previously saved data\\n• Continue your meditation journey from where you left off'**
  String get loginBenefits;

  /// No description provided for @accountTransitionWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Wait!'**
  String get accountTransitionWarningTitle;

  /// No description provided for @loginWarningQuestion.
  ///
  /// In en, this message translates to:
  /// **'Do you want to continue with this email?'**
  String get loginWarningQuestion;

  /// No description provided for @loginWarningExplanation.
  ///
  /// In en, this message translates to:
  /// **'If you already have an Intronauts account:\n• Your previous meditation data will be downloaded\n• Your current unsaved progress will be lost\n\nIf you\'re new to Intronauts:\n• A new account will be created\n• Your current progress will be saved to this account'**
  String get loginWarningExplanation;

  /// No description provided for @createNewAccount.
  ///
  /// In en, this message translates to:
  /// **'Create New Account'**
  String get createNewAccount;

  /// No description provided for @continueLogin.
  ///
  /// In en, this message translates to:
  /// **'Yes, continue'**
  String get continueLogin;

  /// No description provided for @cancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// No description provided for @goBack.
  ///
  /// In en, this message translates to:
  /// **'Go Back'**
  String get goBack;

  /// No description provided for @userProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'User Profile'**
  String get userProfileTitle;

  /// No description provided for @userProfileEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email:'**
  String get userProfileEmailLabel;

  /// No description provided for @signOutButtonText.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOutButtonText;

  /// No description provided for @signOutSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'You have been signed out successfully'**
  String get signOutSuccessMessage;

  /// No description provided for @signOutErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to sign out. Please try again.'**
  String get signOutErrorMessage;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountConfirmation.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account, including your stats and favorites. It can\'t be undone.'**
  String get deleteAccountConfirmation;

  /// No description provided for @deleteAccountButtonText.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccountButtonText;

  /// No description provided for @accountMarkedForDeletion.
  ///
  /// In en, this message translates to:
  /// **'Your account has been marked for deletion.'**
  String get accountMarkedForDeletion;

  /// No description provided for @deleteAccountError.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete account.'**
  String get deleteAccountError;

  /// Shown in the delete-account confirmation dialog; account deletion does not cancel Stripe subscriptions
  ///
  /// In en, this message translates to:
  /// **'Deleting your account does not cancel a recurring (monthly or yearly) donation. You can cancel it in the donation portal with the email you donated with.'**
  String get deleteAccountDonationNotice;

  /// No description provided for @deleteAccountManageDonations.
  ///
  /// In en, this message translates to:
  /// **'Manage donations'**
  String get deleteAccountManageDonations;

  /// Heading of the delete-account reason picker screen
  ///
  /// In en, this message translates to:
  /// **'Why are you leaving?'**
  String get deleteAccountReasonTitle;

  /// No description provided for @deleteAccountReasonSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Optional, but it helps us improve Intronauts.'**
  String get deleteAccountReasonSubtitle;

  /// No description provided for @deleteAccountReasonNotUsing.
  ///
  /// In en, this message translates to:
  /// **'I\'m not using it anymore'**
  String get deleteAccountReasonNotUsing;

  /// No description provided for @deleteAccountReasonPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy concerns'**
  String get deleteAccountReasonPrivacy;

  /// No description provided for @deleteAccountReasonSwitchingApp.
  ///
  /// In en, this message translates to:
  /// **'I\'m switching to another app'**
  String get deleteAccountReasonSwitchingApp;

  /// No description provided for @deleteAccountReasonTechnicalIssues.
  ///
  /// In en, this message translates to:
  /// **'Technical problems'**
  String get deleteAccountReasonTechnicalIssues;

  /// No description provided for @deleteAccountReasonTooManyNotifications.
  ///
  /// In en, this message translates to:
  /// **'Too many notifications'**
  String get deleteAccountReasonTooManyNotifications;

  /// No description provided for @deleteAccountReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get deleteAccountReasonOther;

  /// No description provided for @deleteAccountDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Anything else you\'d like to tell us? (optional)'**
  String get deleteAccountDetailsHint;

  /// No description provided for @deleteAccountFinalButton.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteAccountFinalButton;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete account, please try again.'**
  String get deleteAccountFailed;

  /// Delete-account error when the request never got a definite answer (network dropped or timed out after retries)
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t confirm your account was deleted. Check your connection and try again.'**
  String get deleteAccountUnconfirmed;

  /// Confirmation screen shown after the account was deleted (required by Apple)
  ///
  /// In en, this message translates to:
  /// **'Your account has been deleted'**
  String get accountDeletedTitle;

  /// No description provided for @accountDeletedBody.
  ///
  /// In en, this message translates to:
  /// **'Your profile, stats and favorites have been removed. You can keep using Intronauts without an account.'**
  String get accountDeletedBody;

  /// No description provided for @accountMarkedForDeletionError.
  ///
  /// In en, this message translates to:
  /// **'This account has been marked for deletion and cannot be accessed.'**
  String get accountMarkedForDeletionError;

  /// No description provided for @faqTitle.
  ///
  /// In en, this message translates to:
  /// **'FAQ'**
  String get faqTitle;

  /// No description provided for @editStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit stats'**
  String get editStatsTitle;

  /// No description provided for @telegramTitle.
  ///
  /// In en, this message translates to:
  /// **'Join our Telegram community'**
  String get telegramTitle;

  /// No description provided for @whatsappTitle.
  ///
  /// In en, this message translates to:
  /// **'Follow us on WhatsApp'**
  String get whatsappTitle;

  /// No description provided for @donateTitle.
  ///
  /// In en, this message translates to:
  /// **'Donate'**
  String get donateTitle;

  /// No description provided for @contactUsTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get contactUsTitle;

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountTitle;

  /// No description provided for @path.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get path;

  /// No description provided for @stepTitle.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get stepTitle;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @locked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get locked;

  /// No description provided for @pathLoadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load path. Please try again.'**
  String get pathLoadError;

  /// No description provided for @stepCompleted.
  ///
  /// In en, this message translates to:
  /// **'Step completed!'**
  String get stepCompleted;

  /// No description provided for @stepCompletionError.
  ///
  /// In en, this message translates to:
  /// **'Failed to complete step. Please try again.'**
  String get stepCompletionError;

  /// No description provided for @meditatedOutsideApp.
  ///
  /// In en, this message translates to:
  /// **'You meditated outside the app? Listen to the last unlocked session to unlock the next step in the path'**
  String get meditatedOutsideApp;

  /// No description provided for @enterMeditationDuration.
  ///
  /// In en, this message translates to:
  /// **'Please enter the duration of your meditation outside the app'**
  String get enterMeditationDuration;

  /// No description provided for @meditationMarkingError.
  ///
  /// In en, this message translates to:
  /// **'Failed to mark meditation. Please try again.'**
  String get meditationMarkingError;

  /// No description provided for @listenToUnlockNextStep.
  ///
  /// In en, this message translates to:
  /// **'Listen to the last unlocked session to unlock the next step in the app'**
  String get listenToUnlockNextStep;

  /// No description provided for @unknownTaskType.
  ///
  /// In en, this message translates to:
  /// **'Unknown task type'**
  String get unknownTaskType;

  /// No description provided for @invalidDuration.
  ///
  /// In en, this message translates to:
  /// **'Invalid duration. Please enter a positive number.'**
  String get invalidDuration;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @journalEntry.
  ///
  /// In en, this message translates to:
  /// **'Journal Entry'**
  String get journalEntry;

  /// No description provided for @writeYourJournalEntryHere.
  ///
  /// In en, this message translates to:
  /// **'Write your journal entry here...'**
  String get writeYourJournalEntryHere;

  /// No description provided for @journalEntrySaved.
  ///
  /// In en, this message translates to:
  /// **'Journal entry saved'**
  String get journalEntrySaved;

  /// No description provided for @sessionCompleted.
  ///
  /// In en, this message translates to:
  /// **'Session completed successfully!'**
  String get sessionCompleted;

  /// No description provided for @taskUpdateError.
  ///
  /// In en, this message translates to:
  /// **'Failed to update task. Please try again.'**
  String get taskUpdateError;

  /// No description provided for @syncingPath.
  ///
  /// In en, this message translates to:
  /// **'Syncing your progress...'**
  String get syncingPath;

  /// No description provided for @stepLocked.
  ///
  /// In en, this message translates to:
  /// **'Complete previous steps to unlock'**
  String get stepLocked;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @tapToReadArticle.
  ///
  /// In en, this message translates to:
  /// **'Tap to read article'**
  String get tapToReadArticle;

  /// No description provided for @monday.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get monday;

  /// No description provided for @tuesday.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get tuesday;

  /// No description provided for @wednesday.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get wednesday;

  /// No description provided for @thursday.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get thursday;

  /// No description provided for @friday.
  ///
  /// In en, this message translates to:
  /// **'F'**
  String get friday;

  /// No description provided for @saturday.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get saturday;

  /// No description provided for @sunday.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get sunday;

  /// No description provided for @dailyPracticeMessage.
  ///
  /// In en, this message translates to:
  /// **'Coming back is the practice.'**
  String get dailyPracticeMessage;

  /// No description provided for @dailyQuote.
  ///
  /// In en, this message translates to:
  /// **'Daily Quote'**
  String get dailyQuote;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @offlineMode.
  ///
  /// In en, this message translates to:
  /// **'You are now in offline mode due to an error.'**
  String get offlineMode;

  /// No description provided for @addToSiri.
  ///
  /// In en, this message translates to:
  /// **'Add to Siri'**
  String get addToSiri;

  /// No description provided for @shareTrack.
  ///
  /// In en, this message translates to:
  /// **'Share Track'**
  String get shareTrack;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @shareTrackText.
  ///
  /// In en, this message translates to:
  /// **'Take a moment to breathe. Try this meditation session: \"{trackName}\" on Intronauts. {link}'**
  String shareTrackText(Object link, Object trackName);

  /// No description provided for @sharePackText.
  ///
  /// In en, this message translates to:
  /// **'Check out {packName} on Intronauts! {link} #Meditation #Mindfulness'**
  String sharePackText(Object link, Object packName);

  /// No description provided for @followingDeepLink.
  ///
  /// In en, this message translates to:
  /// **'Following deep link...'**
  String get followingDeepLink;

  /// No description provided for @invalidDeepLink.
  ///
  /// In en, this message translates to:
  /// **'Invalid deep link'**
  String get invalidDeepLink;

  /// No description provided for @deepLinkError.
  ///
  /// In en, this message translates to:
  /// **'Unable to handle deep link'**
  String get deepLinkError;

  /// No description provided for @statsInitError.
  ///
  /// In en, this message translates to:
  /// **'Stats sync may have failed. Please check your connection.'**
  String get statsInitError;

  /// No description provided for @appInitError.
  ///
  /// In en, this message translates to:
  /// **'App initialization failed. Entering offline mode.'**
  String get appInitError;

  /// No description provided for @noConnection.
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get noConnection;

  /// No description provided for @continueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAsGuest;

  /// No description provided for @isMonthlyDonor.
  ///
  /// In en, this message translates to:
  /// **'d'**
  String get isMonthlyDonor;

  /// No description provided for @otpLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter verification code'**
  String get otpLabel;

  /// No description provided for @invalidOtpError.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid 6-digit code'**
  String get invalidOtpError;

  /// No description provided for @otpSentSuccess.
  ///
  /// In en, this message translates to:
  /// **'Check your email for the verification code'**
  String get otpSentSuccess;

  /// No description provided for @otpInstructions.
  ///
  /// In en, this message translates to:
  /// **'Enter the code we just sent to'**
  String get otpInstructions;

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get the code? Resend it'**
  String get resendCode;

  /// No description provided for @verifyOtpButtonText.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get verifyOtpButtonText;

  /// No description provided for @warningTitle.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get warningTitle;

  /// No description provided for @localStatsWarning.
  ///
  /// In en, this message translates to:
  /// **'Signing into a new account will result in the loss of your current local stats. Do you wish to proceed?'**
  String get localStatsWarning;

  /// No description provided for @proceed.
  ///
  /// In en, this message translates to:
  /// **'Proceed'**
  String get proceed;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'Resource not found'**
  String get errorNotFound;

  /// No description provided for @requestOtpBeforeDeepLink.
  ///
  /// In en, this message translates to:
  /// **'Please request an OTP first before using a deep link'**
  String get requestOtpBeforeDeepLink;

  /// No description provided for @shortcutsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get shortcutsTitle;

  /// No description provided for @carouselTitle.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get carouselTitle;

  /// No description provided for @quoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Quote'**
  String get quoteTitle;

  /// No description provided for @customization.
  ///
  /// In en, this message translates to:
  /// **'Customisation'**
  String get customization;

  /// No description provided for @customiseHomeLayout.
  ///
  /// In en, this message translates to:
  /// **'Organize Home Layout'**
  String get customiseHomeLayout;

  /// No description provided for @featuresIntegrations.
  ///
  /// In en, this message translates to:
  /// **'Features & Integrations'**
  String get featuresIntegrations;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @supportCommunity.
  ///
  /// In en, this message translates to:
  /// **'Support & Community'**
  String get supportCommunity;

  /// No description provided for @helpLegal.
  ///
  /// In en, this message translates to:
  /// **'Help & Legal'**
  String get helpLegal;

  /// No description provided for @advanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get advanced;

  /// No description provided for @restorePreviousStats.
  ///
  /// In en, this message translates to:
  /// **'Restore previous stats'**
  String get restorePreviousStats;

  /// No description provided for @restorePreviousStatsExplainer.
  ///
  /// In en, this message translates to:
  /// **'Pick a snapshot to restore. Snapshots are saved automatically when your stats sync, and the most recent 20 are kept on this device — including snapshots taken from other accounts you\'ve signed into here.'**
  String get restorePreviousStatsExplainer;

  /// No description provided for @noBackupsAvailable.
  ///
  /// In en, this message translates to:
  /// **'No stats snapshots are stored on this device yet.'**
  String get noBackupsAvailable;

  /// Resumen de sesiones y minutos en una copia del historial.
  ///
  /// In en, this message translates to:
  /// **'{sessions, plural, =1{1 session} other{{sessions} sessions}} · {minutes} min'**
  String backupSummary(int sessions, int minutes);

  /// No description provided for @restoreStatsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore these stats?'**
  String get restoreStatsConfirmTitle;

  /// No description provided for @restoreStatsConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your current stats on this device will be replaced with the selected snapshot, and the snapshot will be uploaded for the currently signed-in account. This can\'t be undone.'**
  String get restoreStatsConfirmBody;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restoreStatsSuccess.
  ///
  /// In en, this message translates to:
  /// **'Stats restored'**
  String get restoreStatsSuccess;

  /// No description provided for @restoreStatsFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore stats. Please try again.'**
  String get restoreStatsFailed;

  /// No description provided for @daysSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day selected} other{{count} days selected}}'**
  String daysSelected(int count);

  /// No description provided for @newSessions.
  ///
  /// In en, this message translates to:
  /// **'New sessions'**
  String get newSessions;

  /// No description provided for @addSessionsToSelectedDays.
  ///
  /// In en, this message translates to:
  /// **'Add sessions to selected days'**
  String get addSessionsToSelectedDays;

  /// No description provided for @addSessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 session} other{Add {count} sessions}}'**
  String addSessionsTitle(int count);

  /// No description provided for @daysAlreadyHaveSession.
  ///
  /// In en, this message translates to:
  /// **'{filled, plural, =1{1 of {total} days already has a session and will be skipped.} other{{filled} of {total} days already have a session and will be skipped.}}'**
  String daysAlreadyHaveSession(int filled, int total);

  /// No description provided for @minutesPerDayOptional.
  ///
  /// In en, this message translates to:
  /// **'Minutes per day (optional)'**
  String get minutesPerDayOptional;

  /// Title for the onboarding section in settings
  ///
  /// In en, this message translates to:
  /// **'Onboarding'**
  String get onboarding;

  /// No description provided for @enableNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Stay on Track with Meditation Reminders'**
  String get enableNotificationsTitle;

  /// No description provided for @enableNotificationsBody.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications so you never miss a session.'**
  String get enableNotificationsBody;

  /// Notifications screen title for users who want to learn to meditate (intent: learn_properly)
  ///
  /// In en, this message translates to:
  /// **'Keep the learning going'**
  String get enableNotificationsTitleLearn;

  /// Notifications screen body for users who want to learn to meditate (intent: learn_properly)
  ///
  /// In en, this message translates to:
  /// **'A daily reminder is the single biggest thing that helps beginners stick with it.'**
  String get enableNotificationsBodyLearn;

  /// Notifications screen title for users who want to build a habit (intent: build_habit)
  ///
  /// In en, this message translates to:
  /// **'Build the habit you\'re after'**
  String get enableNotificationsTitleHabit;

  /// Notifications screen body for users who want to build a habit (intent: build_habit)
  ///
  /// In en, this message translates to:
  /// **'People who set a reminder are far more likely to meditate regularly.'**
  String get enableNotificationsBodyHabit;

  /// Notifications screen title for users managing stress, sleep, or emotions (intent: stress_sleep_emotions)
  ///
  /// In en, this message translates to:
  /// **'Make it part of your day'**
  String get enableNotificationsTitleStress;

  /// Notifications screen body for users managing stress, sleep, or emotions (intent: stress_sleep_emotions)
  ///
  /// In en, this message translates to:
  /// **'Just a few minutes daily is enough to start feeling the difference.'**
  String get enableNotificationsBodyStress;

  /// No description provided for @enableNotificationsCta.
  ///
  /// In en, this message translates to:
  /// **'Enable Notifications'**
  String get enableNotificationsCta;

  /// Timestamp shown on a fake iOS notification preview, mirroring iOS's 'now' label for a notification that just arrived
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get notificationPreviewTimestamp;

  /// Title of the fake notification shown in the onboarding notifications screen preview
  ///
  /// In en, this message translates to:
  /// **'Your cushion is still here'**
  String get notificationPreviewTitleB;

  /// Body of the fake notification shown in the onboarding notifications screen preview
  ///
  /// In en, this message translates to:
  /// **'One minute is enough, whenever you like.'**
  String get notificationPreviewBodyB;

  /// Progress label under the onboarding pages, next to the circular progress ring
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStepIndicator(int current, int total);

  /// Shown on the onboarding reminder screen when a reminder is already set, above the chips that let the user change it
  ///
  /// In en, this message translates to:
  /// **'Daily reminder set for {time}'**
  String onboardingReminderCurrentlySet(String time);

  /// Question above the time-of-day chips in the onboarding notifications screen (chips arm of the reminder experiment)
  ///
  /// In en, this message translates to:
  /// **'When will you meditate?'**
  String get reminderChipsQuestion;

  /// Time-of-day chip label; shown with a concrete time, e.g. 'Morning · 7:00 AM'
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get reminderSlotMorning;

  /// Time-of-day chip label; shown with a concrete time, e.g. 'Afternoon · 1:00 PM'. CURRENTLY UNUSED — the afternoon preset was swapped for reminderSlotNight, and is kept so that swap is a one-line revert.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get reminderSlotAfternoon;

  /// Time-of-day chip label; shown with a concrete time, e.g. 'Evening · 8:00 PM'
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get reminderSlotEvening;

  /// Time-of-day chip label; shown with a concrete time, e.g. 'Night · 10:00 PM'
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get reminderSlotNight;

  /// Option below the time-of-day chips that opens a time picker
  ///
  /// In en, this message translates to:
  /// **'Pick my own time'**
  String get reminderSlotCustom;

  /// Title of the dialog shown when notification permission is permanently denied, so no OS prompt can be raised and the phone's settings are the only route
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off'**
  String get notificationsBlockedTitle;

  /// Body of the dialog shown when notification permission is permanently denied
  ///
  /// In en, this message translates to:
  /// **'Intronauts can\'t send reminders because notifications are switched off for the app in your phone\'s settings. You can switch them back on there.'**
  String get notificationsBlockedBody;

  /// Button that opens the phone's settings app on the Medito page
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettings;

  /// Call to action replacing 'Turn on Daily reminders' when notification permission is permanently denied
  ///
  /// In en, this message translates to:
  /// **'Turn On in Settings'**
  String get turnOnInSettings;

  /// Subtitle on the settings daily-reminder tile when notification permission is permanently denied
  ///
  /// In en, this message translates to:
  /// **'Switched off in phone settings'**
  String get notificationsBlockedSubtitle;

  /// Title of the confirmation dialog shown before the OS notification permission prompt on the end-screen reminder card
  ///
  /// In en, this message translates to:
  /// **'One quick thing'**
  String get reminderPrimerTitle;

  /// Body of the confirmation dialog shown before the OS notification permission prompt
  ///
  /// In en, this message translates to:
  /// **'Your phone will ask you to allow notifications next. Say yes so that we can send you a daily nudge to meditate.'**
  String get reminderPrimerBody;

  /// Button on the pre-permission dialog that proceeds to the OS notification permission prompt
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get reminderPrimerContinue;

  /// Feedback shown when the user opens the custom time picker and dismisses it without choosing, so the tap is not a silent dead end
  ///
  /// In en, this message translates to:
  /// **'No time picked yet — choose one above, or skip for now.'**
  String get reminderCustomCancelled;

  /// Title of the settings tile that opens the reminder time bottom sheet (replaced the Daily reminders switch)
  ///
  /// In en, this message translates to:
  /// **'Daily reminder'**
  String get reminderTitle;

  /// Subtitle on the settings reminder tile when no daily reminder is scheduled
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get reminderOff;

  /// Last row of the reminder time bottom sheet; cancels the scheduled reminders
  ///
  /// In en, this message translates to:
  /// **'Turn off reminders'**
  String get reminderTurnOff;

  /// No description provided for @onboardingBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'One Setting, Smoother Meditations'**
  String get onboardingBatteryTitle;

  /// No description provided for @onboardingBatteryBody.
  ///
  /// In en, this message translates to:
  /// **'Your phone can pause Intronauts mid-session. One quick change prevents this.'**
  String get onboardingBatteryBody;

  /// No description provided for @onboardingBatteryOptimize.
  ///
  /// In en, this message translates to:
  /// **'Update Setting'**
  String get onboardingBatteryOptimize;

  /// No description provided for @skipForNow.
  ///
  /// In en, this message translates to:
  /// **'Skip for Now'**
  String get skipForNow;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @donationTitle.
  ///
  /// In en, this message translates to:
  /// **'Millions find calm here for free. Help keep it that way.'**
  String get donationTitle;

  /// No description provided for @donationBody.
  ///
  /// In en, this message translates to:
  /// **'Medito is run by a small nonprofit team — no ads, no investors, no paywalls. It stays free because people like you choose to support it.'**
  String get donationBody;

  /// CTA button on the onboarding donation primer screen, opens the donation paywall
  ///
  /// In en, this message translates to:
  /// **'See how to help'**
  String get donationPrimerCta;

  /// No description provided for @donateNow.
  ///
  /// In en, this message translates to:
  /// **'Become a supporter'**
  String get donateNow;

  /// No description provided for @noThanks.
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get noThanks;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @remindLater.
  ///
  /// In en, this message translates to:
  /// **'Remind Me Later'**
  String get remindLater;

  /// No description provided for @allSetTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re All Set!'**
  String get allSetTitle;

  /// No description provided for @startMeditating.
  ///
  /// In en, this message translates to:
  /// **'Start Meditating'**
  String get startMeditating;

  /// No description provided for @trackingPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Help Us Improve Intronauts'**
  String get trackingPermissionTitle;

  /// No description provided for @trackingPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Your privacy matters. We use anonymous data to understand how people use Intronauts, so we can make it better for everyone. We never collect personal information or sell your data.'**
  String get trackingPermissionBody;

  /// No description provided for @trackingPermissionPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Your data stays anonymous and is never shared with third parties.'**
  String get trackingPermissionPrivacyNote;

  /// No description provided for @trackingPermissionAllow.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get trackingPermissionAllow;

  /// No description provided for @onboardingFirstMeditationTitle.
  ///
  /// In en, this message translates to:
  /// **'Your first meditation'**
  String get onboardingFirstMeditationTitle;

  /// No description provided for @onboardingFirstMeditationHook.
  ///
  /// In en, this message translates to:
  /// **'Your first moment of calm.'**
  String get onboardingFirstMeditationHook;

  /// No description provided for @onboardingFirstMeditationDuration.
  ///
  /// In en, this message translates to:
  /// **'Just over 2 minutes'**
  String get onboardingFirstMeditationDuration;

  /// No description provided for @onboardingFirstMeditationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to get right. Just sit back and listen.'**
  String get onboardingFirstMeditationSubtitle;

  /// No description provided for @onboardingFirstMeditationBegin.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get onboardingFirstMeditationBegin;

  /// No description provided for @onboardingFirstMeditationSkip.
  ///
  /// In en, this message translates to:
  /// **'Maybe later'**
  String get onboardingFirstMeditationSkip;

  /// No description provided for @onboardingFirstMeditationSkipShort.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingFirstMeditationSkipShort;

  /// No description provided for @onboardingFirstMeditationDone.
  ///
  /// In en, this message translates to:
  /// **'That\'s it. You just meditated.'**
  String get onboardingFirstMeditationDone;

  /// No description provided for @onboardingFirstMeditationContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingFirstMeditationContinue;

  /// No description provided for @splashHeadline.
  ///
  /// In en, this message translates to:
  /// **'Meditation Made Simple'**
  String get splashHeadline;

  /// One-line value proposition under the splash headline
  ///
  /// In en, this message translates to:
  /// **'Free forever. No ads. Not-for-profit.'**
  String get splashSubtitle;

  /// No description provided for @splashBenefit1Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Explore hours of guided meditations, advanced courses, and more. No paywall.'**
  String get splashBenefit1Subtitle;

  /// No description provided for @splashBenefit2Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Stay motivated daily, track progress, and build lasting habits.'**
  String get splashBenefit2Subtitle;

  /// No description provided for @splashBenefit3Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Donations keep us going so everyone can access mindfulness—no ads needed.'**
  String get splashBenefit3Subtitle;

  /// No description provided for @continueText.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueText;

  /// CTA on the onboarding notifications screen
  ///
  /// In en, this message translates to:
  /// **'Remind Me Daily'**
  String get setReminderB;

  /// No description provided for @donationContinueToPayment.
  ///
  /// In en, this message translates to:
  /// **'Continue to payment'**
  String get donationContinueToPayment;

  /// No description provided for @donationEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get donationEmailLabel;

  /// No description provided for @donationEmailHelper.
  ///
  /// In en, this message translates to:
  /// **'For your receipt and to manage your donation.'**
  String get donationEmailHelper;

  /// No description provided for @donationEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email so we can send a receipt.'**
  String get donationEmailRequired;

  /// No description provided for @donationEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'That email address does not look right.'**
  String get donationEmailInvalid;

  /// Tappable hint under an email field when the domain looks mistyped, e.g. gmil.com.
  ///
  /// In en, this message translates to:
  /// **'Did you mean {email}?'**
  String emailTypoSuggestion(String email);

  /// No description provided for @emailTypoDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get emailTypoDialogTitle;

  /// First line of the email typo confirm dialog.
  ///
  /// In en, this message translates to:
  /// **'You typed {email}.'**
  String emailTypoDialogTyped(String email);

  /// No description provided for @emailTypoUseSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Use this'**
  String get emailTypoUseSuggestion;

  /// No description provided for @emailTypoKeepTyped.
  ///
  /// In en, this message translates to:
  /// **'Keep mine'**
  String get emailTypoKeepTyped;

  /// No description provided for @donationThankYouTitle.
  ///
  /// In en, this message translates to:
  /// **'Thank You for Your Support!'**
  String get donationThankYouTitle;

  /// No description provided for @donationThankYouBody.
  ///
  /// In en, this message translates to:
  /// **'Your generosity helps keep Medito free and accessible to everyone. We\'re deeply grateful for your contribution to spreading mindfulness worldwide.'**
  String get donationThankYouBody;

  /// No description provided for @donationVisitFoundation.
  ///
  /// In en, this message translates to:
  /// **'Visit Medito Foundation'**
  String get donationVisitFoundation;

  /// No description provided for @donationContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get donationContinue;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not Now'**
  String get notNow;

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpTitle;

  /// No description provided for @meditationInterruptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Meditations stop unexpectedly'**
  String get meditationInterruptionTitle;

  /// No description provided for @meditationInterruptionContent.
  ///
  /// In en, this message translates to:
  /// **'This is likely due to your phone\'s battery optimization settings. Visit DontKillMyApp.com for specific instructions on how to allow Intronauts to run properly in the background on your device.'**
  String get meditationInterruptionContent;

  /// No description provided for @supportTitle.
  ///
  /// In en, this message translates to:
  /// **'I want to support you'**
  String get supportTitle;

  /// No description provided for @supportContent.
  ///
  /// In en, this message translates to:
  /// **'You can support Medito Foundation through several methods'**
  String get supportContent;

  /// No description provided for @stopDonationTitle.
  ///
  /// In en, this message translates to:
  /// **'I want to stop my monthly donation'**
  String get stopDonationTitle;

  /// No description provided for @stopDonationContent.
  ///
  /// In en, this message translates to:
  /// **'Go to the donation portal. You need the email address you used to set them up'**
  String get stopDonationContent;

  /// No description provided for @statsWrongTitle.
  ///
  /// In en, this message translates to:
  /// **'My stats are wrong'**
  String get statsWrongTitle;

  /// No description provided for @statsWrongContent.
  ///
  /// In en, this message translates to:
  /// **'You can edit them at the dedicated stats editing page.'**
  String get statsWrongContent;

  /// No description provided for @contactUsContent.
  ///
  /// In en, this message translates to:
  /// **'If you have any questions not addressed on this page, any feedback, or if you need assistance, try updating the app. If that doesn\'t help, please reach out to us. We\'re here to help!'**
  String get contactUsContent;

  /// No description provided for @contactUsActionText.
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get contactUsActionText;

  /// No description provided for @downloadTracksTitle.
  ///
  /// In en, this message translates to:
  /// **'How to download tracks'**
  String get downloadTracksTitle;

  /// No description provided for @downloadTracksContent.
  ///
  /// In en, this message translates to:
  /// **'To download a track, start playing it and then look for the download icon (a down arrow) at the bottom of the player screen—it\'s the second icon.\\n\\nOnce downloaded, you can access your tracks by tapping the \"Downloads\" tile on the home screen.'**
  String get downloadTracksContent;

  /// No description provided for @openBatterySettingsText.
  ///
  /// In en, this message translates to:
  /// **'Visit DontKillMyApp.com'**
  String get openBatterySettingsText;

  /// No description provided for @dontKillMyAppUrl.
  ///
  /// In en, this message translates to:
  /// **'https://dontkillmyapp.com'**
  String get dontKillMyAppUrl;

  /// No description provided for @goToDonationPortalText.
  ///
  /// In en, this message translates to:
  /// **'Go to Donation Portal'**
  String get goToDonationPortalText;

  /// No description provided for @editStatsActionText.
  ///
  /// In en, this message translates to:
  /// **'Edit Stats'**
  String get editStatsActionText;

  /// No description provided for @donateViaDonationFormText.
  ///
  /// In en, this message translates to:
  /// **'Donate via Donation Form'**
  String get donateViaDonationFormText;

  /// No description provided for @donateViaPayPalText.
  ///
  /// In en, this message translates to:
  /// **'Donate via PayPal'**
  String get donateViaPayPalText;

  /// No description provided for @donateViaBankTransferText.
  ///
  /// In en, this message translates to:
  /// **'Donate via Bank Transfer'**
  String get donateViaBankTransferText;

  /// No description provided for @donationFormUrl.
  ///
  /// In en, this message translates to:
  /// **'https://donate.meditofoundation.org'**
  String get donationFormUrl;

  /// No description provided for @payPalDonationUrl.
  ///
  /// In en, this message translates to:
  /// **'https://paypal.me/meditofoundation'**
  String get payPalDonationUrl;

  /// No description provided for @bankTransferDetailsUrl.
  ///
  /// In en, this message translates to:
  /// **'https://meditofoundation.org/about/bank-details'**
  String get bankTransferDetailsUrl;

  /// No description provided for @donationPortalUrl.
  ///
  /// In en, this message translates to:
  /// **'https://bit.ly/3yFqVbM'**
  String get donationPortalUrl;

  /// No description provided for @contactFormBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'https://tally.so/r/wLGBaO'**
  String get contactFormBaseUrl;

  /// No description provided for @batteryOptimizationTitle.
  ///
  /// In en, this message translates to:
  /// **'Your device has additional battery optimization'**
  String get batteryOptimizationTitle;

  /// No description provided for @batteryOptimizationDescription.
  ///
  /// In en, this message translates to:
  /// **'Follow the steps and disable the optimizations to allow smooth functioning of this app'**
  String get batteryOptimizationDescription;

  /// No description provided for @autoStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Auto Start'**
  String get autoStartTitle;

  /// No description provided for @autoStartDescription.
  ///
  /// In en, this message translates to:
  /// **'Follow the steps and enable the auto start of this app'**
  String get autoStartDescription;

  /// No description provided for @batteryOptimizationAlreadyDisabled.
  ///
  /// In en, this message translates to:
  /// **'Battery optimization is already disabled for Intronauts'**
  String get batteryOptimizationAlreadyDisabled;

  /// No description provided for @donationRetentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Please Reconsider'**
  String get donationRetentionTitle;

  /// No description provided for @donationRetentionMainMessage.
  ///
  /// In en, this message translates to:
  /// **'Millions of people rely on Medito, and we operate solely on donations.'**
  String get donationRetentionMainMessage;

  /// No description provided for @donationRetentionBenefitsHeading.
  ///
  /// In en, this message translates to:
  /// **'Your support helps us:'**
  String get donationRetentionBenefitsHeading;

  /// No description provided for @donationRetentionBenefit1.
  ///
  /// In en, this message translates to:
  /// **'Add new meditation content regularly'**
  String get donationRetentionBenefit1;

  /// No description provided for @donationRetentionBenefit2.
  ///
  /// In en, this message translates to:
  /// **'Develop new features to improve your experience'**
  String get donationRetentionBenefit2;

  /// No description provided for @donationRetentionBenefit3.
  ///
  /// In en, this message translates to:
  /// **'Keep Medito free and accessible for everyone'**
  String get donationRetentionBenefit3;

  /// No description provided for @donationRetentionFinancialMessage.
  ///
  /// In en, this message translates to:
  /// **'If you\'re experiencing financial difficulties, we understand. But if you can continue your support, even at a reduced amount, it would make a significant difference.'**
  String get donationRetentionFinancialMessage;

  /// No description provided for @stayAsDonorButtonText.
  ///
  /// In en, this message translates to:
  /// **'Stay as a donor'**
  String get stayAsDonorButtonText;

  /// No description provided for @continueToCancellationButtonText.
  ///
  /// In en, this message translates to:
  /// **'Continue to cancellation'**
  String get continueToCancellationButtonText;

  /// No description provided for @donationRetentionThankYouMessage.
  ///
  /// In en, this message translates to:
  /// **'Thank you! Your continued support means the world to us and helps millions of people access meditation.'**
  String get donationRetentionThankYouMessage;

  /// No description provided for @errorNetworkMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect to server'**
  String get errorNetworkMessage;

  /// No description provided for @errorNoInternetMessage.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get errorNoInternetMessage;

  /// No description provided for @errorTimeoutMessage.
  ///
  /// In en, this message translates to:
  /// **'Connection timed out'**
  String get errorTimeoutMessage;

  /// No description provided for @errorHostLookupMessage.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the Intronauts servers. Check for a VPN, ad blocker or Private DNS setting.'**
  String get errorHostLookupMessage;

  /// No description provided for @errorConnectTimeoutMessage.
  ///
  /// In en, this message translates to:
  /// **'Connection to the Intronauts servers timed out. Please try again.'**
  String get errorConnectTimeoutMessage;

  /// No description provided for @errorServerUnreachableMessage.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect to the Intronauts servers. Please try again later.'**
  String get errorServerUnreachableMessage;

  /// No description provided for @errorUnauthorizedMessage.
  ///
  /// In en, this message translates to:
  /// **'Session expired, please sign in again'**
  String get errorUnauthorizedMessage;

  /// No description provided for @errorNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'Content not found'**
  String get errorNotFoundMessage;

  /// No description provided for @errorServerMessage.
  ///
  /// In en, this message translates to:
  /// **'Server error, please try again later'**
  String get errorServerMessage;

  /// No description provided for @errorUnknownMessage.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong, please try again'**
  String get errorUnknownMessage;

  /// No description provided for @inactiveEmailError.
  ///
  /// In en, this message translates to:
  /// **'This email address is currently unable to receive messages due to email provider restrictions or delivery issues. Please try using a different email address.'**
  String get inactiveEmailError;

  /// No description provided for @enableDndDuringMeditation.
  ///
  /// In en, this message translates to:
  /// **'Silence phone during meditation'**
  String get enableDndDuringMeditation;

  /// Title for zen mode setting in customization section
  ///
  /// In en, this message translates to:
  /// **'Zen Mode'**
  String get zenMode;

  /// Message shown when zen mode is enabled
  ///
  /// In en, this message translates to:
  /// **'Stats will be hidden throughout the app'**
  String get zenModeEnabledMessage;

  /// Zen Mode state label; button in the sheet and subtitle on the settings row
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get zenModeOn;

  /// Zen Mode state label; button in the sheet and subtitle on the settings row
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get zenModeOff;

  /// Description under the Off option in the Zen Mode sheet
  ///
  /// In en, this message translates to:
  /// **'Show your practice stats.'**
  String get zenModeOffDescription;

  /// Description under the On option in the Zen Mode sheet
  ///
  /// In en, this message translates to:
  /// **'Hide your practice stats throughout the app.'**
  String get zenModeOnDescription;

  /// Small note under the Zen Mode options
  ///
  /// In en, this message translates to:
  /// **'Your progress is recorded either way.'**
  String get zenModeFootnote;

  /// State label for 'Silence phone during meditation'; option in the sheet and subtitle on the settings row
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get dndOn;

  /// State label for 'Silence phone during meditation'; option in the sheet and subtitle on the settings row
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get dndOff;

  /// Description under the On option in the silence-phone sheet
  ///
  /// In en, this message translates to:
  /// **'Turn on Do Not Disturb while a session plays and turn it off again when it ends. Alarms still sound.'**
  String get dndOnDescription;

  /// Description under the Off option in the silence-phone sheet
  ///
  /// In en, this message translates to:
  /// **'Leave your phone\'s notifications as they are during sessions.'**
  String get dndOffDescription;

  /// Small note under the silence-phone options explaining the Android permission
  ///
  /// In en, this message translates to:
  /// **'Needs Do Not Disturb access on Android. Intronauts only changes it during a session.'**
  String get dndFootnote;

  /// Title of the dialog shown when the user turns on silence-phone without the Android permission
  ///
  /// In en, this message translates to:
  /// **'Allow Do Not Disturb access'**
  String get dndAccessTitle;

  /// Body of the dialog explaining the Android Do Not Disturb access permission before opening system settings
  ///
  /// In en, this message translates to:
  /// **'To silence your phone during meditation, Android needs to give Intronauts Do Not Disturb access. On the next screen, find Intronauts in the list and turn it on, then come back to the app.'**
  String get dndAccessBody;

  /// Message shown in zen mode after completing meditation
  ///
  /// In en, this message translates to:
  /// **'Mind Clear'**
  String get mindClear;

  /// No description provided for @donateToMedito.
  ///
  /// In en, this message translates to:
  /// **'Donate Now'**
  String get donateToMedito;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom Amount'**
  String get custom;

  /// No description provided for @payWithPaypal.
  ///
  /// In en, this message translates to:
  /// **'Donate with PayPal'**
  String get payWithPaypal;

  /// No description provided for @bankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank Transfer'**
  String get bankTransfer;

  /// No description provided for @changeCurrency.
  ///
  /// In en, this message translates to:
  /// **'Change Currency'**
  String get changeCurrency;

  /// No description provided for @chooseAmount.
  ///
  /// In en, this message translates to:
  /// **'Choose an amount'**
  String get chooseAmount;

  /// No description provided for @otherPaymentMethods.
  ///
  /// In en, this message translates to:
  /// **'Other donation methods'**
  String get otherPaymentMethods;

  /// No description provided for @donationSecurityMessage.
  ///
  /// In en, this message translates to:
  /// **'All donations are securely processed. We are a registered non-profit organisation dedicated to making meditation accessible to everyone.'**
  String get donationSecurityMessage;

  /// No description provided for @donationImpactTitle.
  ///
  /// In en, this message translates to:
  /// **'Your donation helps us to:'**
  String get donationImpactTitle;

  /// No description provided for @donationImpactPoints.
  ///
  /// In en, this message translates to:
  /// **'• Create new free meditation content\n• Maintain the app without ads\n• Make mental wellbeing accessible to all\n• Helps us keep meditation free for everyone'**
  String get donationImpactPoints;

  /// No description provided for @donationSecurityInfo.
  ///
  /// In en, this message translates to:
  /// **'We do not sell or trade your information with anyone.'**
  String get donationSecurityInfo;

  /// No description provided for @foundationRegistrationInfo.
  ///
  /// In en, this message translates to:
  /// **'Medito Foundation or in Dutch, Stichting Medito is a non-profit organisation registered in the Netherlands.'**
  String get foundationRegistrationInfo;

  /// No description provided for @foundationContactInfo.
  ///
  /// In en, this message translates to:
  /// **'KvK-nummer: 75284251\nRSIN: 860222627\nEmail: hello@meditofoundation.org'**
  String get foundationContactInfo;

  /// No description provided for @redirectingToSecurePayment.
  ///
  /// In en, this message translates to:
  /// **'Redirecting to a secure payment page...'**
  String get redirectingToSecurePayment;

  /// No description provided for @couldNotOpenDonationPage.
  ///
  /// In en, this message translates to:
  /// **'Could not open the donation page.'**
  String get couldNotOpenDonationPage;

  /// No description provided for @monthlyDonation.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthlyDonation;

  /// No description provided for @singleDonation.
  ///
  /// In en, this message translates to:
  /// **'One-time'**
  String get singleDonation;

  /// No description provided for @monthlyDonationImpact.
  ///
  /// In en, this message translates to:
  /// **'£10/month can bring meditation to hundreds, helping fight depression and anxiety.'**
  String get monthlyDonationImpact;

  /// No description provided for @oneTimeDonationImpact.
  ///
  /// In en, this message translates to:
  /// **'Your donation directly supports free mindfulness resources, bringing peace to thousands today.'**
  String get oneTimeDonationImpact;

  /// Shown in donate button when payment completes successfully
  ///
  /// In en, this message translates to:
  /// **'Donation Successful!'**
  String get donationSuccessful;

  /// Shown in donate button when Stripe bottom sheet is open
  ///
  /// In en, this message translates to:
  /// **'Complete payment in the form below'**
  String get completePaymentInForm;

  /// Helper text when Stripe bottom sheet is open
  ///
  /// In en, this message translates to:
  /// **'Please complete your payment in the secure form'**
  String get pleaseCompletePayment;

  /// Helper text when payment is being processed
  ///
  /// In en, this message translates to:
  /// **'Processing your donation...'**
  String get processingDonation;

  /// Helper text shown after successful donation
  ///
  /// In en, this message translates to:
  /// **'Thank you for your support!'**
  String get thankYouForSupport;

  /// Default helper text in donate button
  ///
  /// In en, this message translates to:
  /// **'Tap an amount above to start your donation'**
  String get tapAmountToStart;

  /// No description provided for @impactCardHelpMessage.
  ///
  /// In en, this message translates to:
  /// **'Help millions worldwide access free meditation'**
  String get impactCardHelpMessage;

  /// No description provided for @impactCardTestimonial.
  ///
  /// In en, this message translates to:
  /// **'\"Medito pulled me through a seriously dark period in my life\" - Medito meditator'**
  String get impactCardTestimonial;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @noFavoriteTracksYet.
  ///
  /// In en, this message translates to:
  /// **'No favorite tracks yet'**
  String get noFavoriteTracksYet;

  /// No description provided for @noFavoritePacksYet.
  ///
  /// In en, this message translates to:
  /// **'No favorite packs yet'**
  String get noFavoritePacksYet;

  /// No description provided for @noFavoritesYet.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get noFavoritesYet;

  /// No description provided for @addItemsToFavoritesMessage.
  ///
  /// In en, this message translates to:
  /// **'Add items to your favorites to see them here'**
  String get addItemsToFavoritesMessage;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @tracks.
  ///
  /// In en, this message translates to:
  /// **'Tracks'**
  String get tracks;

  /// No description provided for @packs.
  ///
  /// In en, this message translates to:
  /// **'Packs'**
  String get packs;

  /// No description provided for @shopTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shopTitle;

  /// No description provided for @emailExistsDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Existing Account Found'**
  String get emailExistsDialogTitle;

  /// No description provided for @emailExistsDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'Looks like you have signed in with an email address before. Would you like to sign in with your email address again?'**
  String get emailExistsDialogMessage;

  /// No description provided for @emailExistsContinueNewAccount.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get emailExistsContinueNewAccount;

  /// No description provided for @emailExistsSignInWithEmail.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Email'**
  String get emailExistsSignInWithEmail;

  /// No description provided for @emailMismatchDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Different email'**
  String get emailMismatchDialogTitle;

  /// No description provided for @emailMismatchDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'This phone was signed in with a different email address before. If that is your account, go back and use that email. Otherwise continue to create a new account. Your existing progress stays with the original email.'**
  String get emailMismatchDialogMessage;

  /// No description provided for @emailMismatchStartNewAccount.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get emailMismatchStartNewAccount;

  /// No description provided for @emailMismatchGoBack.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get emailMismatchGoBack;

  /// No description provided for @analyticsTrackingTitle.
  ///
  /// In en, this message translates to:
  /// **'Data Collection'**
  String get analyticsTrackingTitle;

  /// No description provided for @analyticsTrackingContent.
  ///
  /// In en, this message translates to:
  /// **'We collect usage data and limited identifiers (such as a user ID and, where permitted, device or advertising identifiers) to help us improve the app and understand feature usage. You can turn analytics off at any time. See our Privacy Policy for details.'**
  String get analyticsTrackingContent;

  /// No description provided for @turnOffAnalyticsText.
  ///
  /// In en, this message translates to:
  /// **'Turn Off Analytics'**
  String get turnOffAnalyticsText;

  /// No description provided for @turnOnAnalyticsText.
  ///
  /// In en, this message translates to:
  /// **'Turn On Analytics'**
  String get turnOnAnalyticsText;

  /// No description provided for @analyticsDisabledMessage.
  ///
  /// In en, this message translates to:
  /// **'Analytics tracking has been disabled'**
  String get analyticsDisabledMessage;

  /// No description provided for @analyticsEnabledMessage.
  ///
  /// In en, this message translates to:
  /// **'Analytics tracking has been enabled'**
  String get analyticsEnabledMessage;

  /// No description provided for @iosTrackingDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Data Collection'**
  String get iosTrackingDialogTitle;

  /// No description provided for @iosTrackingDialogContent.
  ///
  /// In en, this message translates to:
  /// **'This will disable analytics tracking in the app. We may collect limited identifiers (e.g. user ID and, where permitted, device/advertising IDs) to measure usage and improve features. You can also control tracking permissions in iOS Settings > Privacy & Security > Tracking.'**
  String get iosTrackingDialogContent;

  /// No description provided for @androidTrackingDialogContent.
  ///
  /// In en, this message translates to:
  /// **'This will disable analytics tracking in the app. We may collect limited identifiers (e.g. user ID and, where permitted, device/advertising IDs) to measure usage and improve features.'**
  String get androidTrackingDialogContent;

  /// No description provided for @iosTrackingDialogCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get iosTrackingDialogCancel;

  /// No description provided for @iosTrackingDialogDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable Tracking'**
  String get iosTrackingDialogDisable;

  /// No description provided for @newProductLabel.
  ///
  /// In en, this message translates to:
  /// **'NEW'**
  String get newProductLabel;

  /// No description provided for @packsSectionHeader.
  ///
  /// In en, this message translates to:
  /// **'Packs'**
  String get packsSectionHeader;

  /// No description provided for @tracksSectionHeader.
  ///
  /// In en, this message translates to:
  /// **'Tracks'**
  String get tracksSectionHeader;

  /// No description provided for @noResultsFound.
  ///
  /// In en, this message translates to:
  /// **'No results found for your search'**
  String get noResultsFound;

  /// No description provided for @consistencyScoreInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Consistency Score'**
  String get consistencyScoreInfoTitle;

  /// No description provided for @consistencyScoreInfoMessage.
  ///
  /// In en, this message translates to:
  /// **'Your consistency score reflects how regularly you\'ve meditated since you started. Recent days carry more weight.'**
  String get consistencyScoreInfoMessage;

  /// No description provided for @accountDeletionInitiated.
  ///
  /// In en, this message translates to:
  /// **'Account deletion process initiated. Please complete the steps in your browser.'**
  String get accountDeletionInitiated;

  /// No description provided for @reportError.
  ///
  /// In en, this message translates to:
  /// **'Report Error'**
  String get reportError;

  /// No description provided for @errorReportedMessage.
  ///
  /// In en, this message translates to:
  /// **'Thank you, your report has been sent.'**
  String get errorReportedMessage;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Change app language'**
  String get languageSubtitle;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @systemLanguage.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemLanguage;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @german.
  ///
  /// In en, this message translates to:
  /// **'Deutsch'**
  String get german;

  /// No description provided for @spanish.
  ///
  /// In en, this message translates to:
  /// **'Español (beta)'**
  String get spanish;

  /// Title for reporting issues with a meditation track
  ///
  /// In en, this message translates to:
  /// **'Report Track'**
  String get reportTrack;

  /// Button text to report issues for the entire track
  ///
  /// In en, this message translates to:
  /// **'Report for this track'**
  String get reportForThisTrack;

  /// Button text to report issues at the current playback position
  ///
  /// In en, this message translates to:
  /// **'Report at'**
  String get reportAtCurrentPosition;

  /// Dialog description text for reporting track issues
  ///
  /// In en, this message translates to:
  /// **'Report an issue with \"{trackTitle}\"'**
  String reportTrackDescription(String trackTitle);

  /// Question shown in the report dialog
  ///
  /// In en, this message translates to:
  /// **'What would you like to report?'**
  String get reportDialogQuestion;

  /// Help link text in the report dialog
  ///
  /// In en, this message translates to:
  /// **'Please check the help page if your issue has been addressed'**
  String get reportDialogHelpLink;

  /// Label for the help page link
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpPage;

  /// Error message when reading from local storage fails
  ///
  /// In en, this message translates to:
  /// **'Failed to read data from local storage'**
  String get storageReadError;

  /// Error message when account is inactive
  ///
  /// In en, this message translates to:
  /// **'This email address is currently unable to receive messages due to email provider restrictions or delivery issues. Please try using a different email address.'**
  String get accountInactiveError;

  /// Error message for rate limit errors
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get rateLimitError;

  /// Title for the 'no background sound' option
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get backgroundSoundNone;

  /// Label for custom donation amount
  ///
  /// In en, this message translates to:
  /// **'Custom Amount'**
  String get customAmount;

  /// Label for debug information
  ///
  /// In en, this message translates to:
  /// **'Debug info'**
  String get debugInfoLabel;

  /// Text indicating where to write in debug reports
  ///
  /// In en, this message translates to:
  /// **'--- Write below this line ---'**
  String get writeBelowThisLine;

  /// Error message when a required field is empty
  ///
  /// In en, this message translates to:
  /// **'Field is Required'**
  String get fieldRequiredError;

  /// Error message for invalid email format
  ///
  /// In en, this message translates to:
  /// **'Invalid Email.'**
  String get invalidEmailError;

  /// Error message for invalid input
  ///
  /// In en, this message translates to:
  /// **'Invalid Input'**
  String get invalidInputError;

  /// Error message when there's no internet connection
  ///
  /// In en, this message translates to:
  /// **'Make sure you are connected to the internet to use Intronauts'**
  String get connectivityErrorMessage;

  /// Error message for timeout errors
  ///
  /// In en, this message translates to:
  /// **'Oops! It seems like there was an error. If the problem persists, Close the app and try again.'**
  String get timeoutErrorMessage;

  /// Generic error message for unknown errors
  ///
  /// In en, this message translates to:
  /// **'An unknown error occurred. Either we\'re having issues or you\'re offline.'**
  String get anErrorOccurredMessage;

  /// Title for daily meditation reminder notifications
  ///
  /// In en, this message translates to:
  /// **'A moment for your practice'**
  String get reminderNotificationTitle;

  /// Body text for daily meditation reminder notifications
  ///
  /// In en, this message translates to:
  /// **'Breathe for a moment and notice how you are.'**
  String get reminderNotificationBody;

  /// Section title for help settings
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpLegalSection;

  /// Section title for support and community settings
  ///
  /// In en, this message translates to:
  /// **'Support & Community'**
  String get supportCommunitySection;

  /// Section title for customization settings
  ///
  /// In en, this message translates to:
  /// **'Customisation'**
  String get customizationSection;

  /// Title for adding home screen widget option in customization section
  ///
  /// In en, this message translates to:
  /// **'Add Home Screen Widget'**
  String get addHomeScreenWidget;

  /// Title for theme selection setting in customization section
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeTitle;

  /// Title for app icon selection setting in customization section
  ///
  /// In en, this message translates to:
  /// **'App Icon'**
  String get appIconTitle;

  /// Label for the default app icon option
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get appIconDefault;

  /// Label for the near-black app icon option
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appIconNearBlack;

  /// Label for the dusk gradient app icon option (now the default)
  ///
  /// In en, this message translates to:
  /// **'Dusk'**
  String get appIconDusk;

  /// Label for the original purple app icon option
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get appIconPurple;

  /// Label for the classic app icon option (purple M on white)
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get appIconClassic;

  /// Label for the blush pink gradient app icon option
  ///
  /// In en, this message translates to:
  /// **'Blush'**
  String get appIconBlush;

  /// Label for the ocean blue gradient app icon option
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get appIconOcean;

  /// Label for the forest green gradient app icon option
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get appIconForest;

  /// Label for the pink-to-gold sunset gradient app icon option
  ///
  /// In en, this message translates to:
  /// **'Golden'**
  String get appIconPink;

  /// Snackbar message shown on Android after changing the app icon
  ///
  /// In en, this message translates to:
  /// **'Icon updated. Restarting…'**
  String get appIconChanged;

  /// System theme option that follows device settings
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemTheme;

  /// Description under the System option in the theme sheet
  ///
  /// In en, this message translates to:
  /// **'Follows your device setting'**
  String get systemThemeDescription;

  /// Light theme option
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightTheme;

  /// Dark theme option
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkTheme;

  /// Dialog title for theme selection
  ///
  /// In en, this message translates to:
  /// **'Select Theme'**
  String get selectTheme;

  /// Loading text shown while processing donation
  ///
  /// In en, this message translates to:
  /// **'Processing...'**
  String get processing;

  /// Success message shown after successful donation
  ///
  /// In en, this message translates to:
  /// **'Thank you for your donation! Your support helps us continue our mission.'**
  String get thankYouForDonationMessage;

  /// Message shown when payment is cancelled
  ///
  /// In en, this message translates to:
  /// **'Payment cancelled'**
  String get paymentCancelled;

  /// Loading text while payment is being processed
  ///
  /// In en, this message translates to:
  /// **'Processing payment...'**
  String get processingPayment;

  /// Loading text while preparing donation
  ///
  /// In en, this message translates to:
  /// **'Preparing donation...'**
  String get preparingDonation;

  /// Helper text shown while loading donation options
  ///
  /// In en, this message translates to:
  /// **'This may take a moment'**
  String get thisMayTakeAMoment;

  /// Success message shown after successful payment
  ///
  /// In en, this message translates to:
  /// **'Payment successful! Thank you for your donation of {amount} {currency}.'**
  String paymentSuccessMessage(String amount, String currency);

  /// Error message shown when payment fails
  ///
  /// In en, this message translates to:
  /// **'Payment failed for payment intent id: {paymentIntentId}'**
  String paymentFailedMessage(String paymentIntentId);

  /// Message shown when payment is cancelled by user
  ///
  /// In en, this message translates to:
  /// **'Payment was cancelled.'**
  String get paymentCancelledMessage;

  /// Fallback text for notifications when no body is provided
  ///
  /// In en, this message translates to:
  /// **'New message'**
  String get newMessageFallback;

  /// Action label for notification actions
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get viewAction;

  /// Title shown to existing donors in the donation widget
  ///
  /// In en, this message translates to:
  /// **'Thank You for Your Support'**
  String get thankYouForYourSupport;

  /// Message shown to existing donors explaining their importance
  ///
  /// In en, this message translates to:
  /// **'We rely on donors like you to continue providing mindfulness to everyone.'**
  String get donorSupportMessage;

  /// Title for the donation info dialog explaining why users might see the donation ask
  ///
  /// In en, this message translates to:
  /// **'Why You Might See This'**
  String get donationInfoTitle;

  /// Message explaining why users might see the donation ask even if they've donated
  ///
  /// In en, this message translates to:
  /// **'Sometimes we don\'t know when someone has donated. We are looking at how to improve this. You can hide this message for a while if you\'ve already donated.'**
  String get donationInfoMessage;

  /// Button text to temporarily hide the donation ask
  ///
  /// In en, this message translates to:
  /// **'I\'ve Already Donated'**
  String get hideForNow;

  /// Message shown after hiding the donation ask
  ///
  /// In en, this message translates to:
  /// **'Donation ask hidden for 30 days'**
  String get donationAskHiddenMessage;

  /// Label for the daily reminders opt-in card on the end screen
  ///
  /// In en, this message translates to:
  /// **'Daily Reminders'**
  String get dailyReminders;

  /// Button text to enable daily reminders
  ///
  /// In en, this message translates to:
  /// **'Turn on reminders'**
  String get turnOnReminders;

  /// Message shown when user dismisses the reminder prompt on the end screen
  ///
  /// In en, this message translates to:
  /// **'You can turn reminders on or off in Settings'**
  String get reminderPromptDismissedMessage;

  /// Daily reminder day 1 title variant 1
  ///
  /// In en, this message translates to:
  /// **'Your cushion is still here'**
  String get reminderDay1TitleVar1;

  /// Texto de la invitación de práctica en el recordatorio.
  ///
  /// In en, this message translates to:
  /// **'One minute is enough, whenever you like.'**
  String get reminderDay1BodyVar1;

  /// Daily reminder day 1 title variant 2
  ///
  /// In en, this message translates to:
  /// **'Take a breath'**
  String get reminderDay1TitleVar2;

  /// Texto de la invitación de práctica en el recordatorio.
  ///
  /// In en, this message translates to:
  /// **'Breathe in slowly and let the air go.'**
  String get reminderDay1BodyVar2;

  /// Daily reminder day 1 title variant 3
  ///
  /// In en, this message translates to:
  /// **'A moment for yourself'**
  String get reminderDay1TitleVar3;

  /// Texto de la invitación de práctica en el recordatorio.
  ///
  /// In en, this message translates to:
  /// **'Notice how you feel, without changing anything.'**
  String get reminderDay1BodyVar3;

  /// Daily reminder day 1 title variant 4
  ///
  /// In en, this message translates to:
  /// **'Make room for calm'**
  String get reminderDay1TitleVar4;

  /// Texto de la invitación de práctica en el recordatorio.
  ///
  /// In en, this message translates to:
  /// **'If you like, sit quietly for a moment.'**
  String get reminderDay1BodyVar4;

  /// Daily reminder day 1 title variant 5
  ///
  /// In en, this message translates to:
  /// **'One breath at a time'**
  String get reminderDay1TitleVar5;

  /// Texto de la invitación de práctica en el recordatorio.
  ///
  /// In en, this message translates to:
  /// **'Start with a single breath, no rush.'**
  String get reminderDay1BodyVar5;

  /// Daily reminder day 2 title variant 1
  ///
  /// In en, this message translates to:
  /// **'Your practice is here for you'**
  String get reminderDay2TitleVar1;

  /// Texto de la invitación de práctica en el recordatorio.
  ///
  /// In en, this message translates to:
  /// **'Coming back is the practice.'**
  String get reminderDay2BodyVar1;

  /// Daily reminder day 2 title variant 2
  ///
  /// In en, this message translates to:
  /// **'A moment to pause'**
  String get reminderDay2TitleVar2;

  /// Texto de la invitación de práctica en el recordatorio.
  ///
  /// In en, this message translates to:
  /// **'A short practice is here whenever you feel like it.'**
  String get reminderDay2BodyVar2;

  /// Daily reminder day 2 title variant 3
  ///
  /// In en, this message translates to:
  /// **'Follow your breath'**
  String get reminderDay2TitleVar3;

  /// Texto de la invitación de práctica en el recordatorio.
  ///
  /// In en, this message translates to:
  /// **'Notice the air coming in and going out.'**
  String get reminderDay2BodyVar3;

  /// Daily reminder day 2 title variant 4
  ///
  /// In en, this message translates to:
  /// **'Some time with yourself'**
  String get reminderDay2TitleVar4;

  /// Texto de la invitación de práctica en el recordatorio.
  ///
  /// In en, this message translates to:
  /// **'A few quiet minutes, at your own pace.'**
  String get reminderDay2BodyVar4;

  /// Daily reminder day 2 title variant 5
  ///
  /// In en, this message translates to:
  /// **'Come as you are'**
  String get reminderDay2TitleVar5;

  /// Texto de la invitación de práctica en el recordatorio.
  ///
  /// In en, this message translates to:
  /// **'You don\'t need anything special to sit.'**
  String get reminderDay2BodyVar5;

  /// Daily reminder day 3 title variant 1
  ///
  /// In en, this message translates to:
  /// **'Anywhere will do'**
  String get reminderDay3TitleVar1;

  /// Daily reminder day 3 body variant 1
  ///
  /// In en, this message translates to:
  /// **'A chair, the cushion or the edge of the bed: your choice.'**
  String get reminderDay3BodyVar1;

  /// Daily reminder day 3 title variant 2
  ///
  /// In en, this message translates to:
  /// **'A small pause'**
  String get reminderDay3TitleVar2;

  /// Daily reminder day 3 body variant 2
  ///
  /// In en, this message translates to:
  /// **'Take a short pause and breathe.'**
  String get reminderDay3BodyVar2;

  /// Daily reminder day 3 title variant 3
  ///
  /// In en, this message translates to:
  /// **'No rush'**
  String get reminderDay3TitleVar3;

  /// Daily reminder day 3 body variant 3
  ///
  /// In en, this message translates to:
  /// **'Start with one minute and see how it goes.'**
  String get reminderDay3BodyVar3;

  /// Daily reminder day 3 title variant 4
  ///
  /// In en, this message translates to:
  /// **'Let your shoulders drop'**
  String get reminderDay3TitleVar4;

  /// Daily reminder day 3 body variant 4
  ///
  /// In en, this message translates to:
  /// **'Feel the weight of your body and breathe calmly.'**
  String get reminderDay3BodyVar4;

  /// Daily reminder day 3 title variant 5
  ///
  /// In en, this message translates to:
  /// **'Here and now'**
  String get reminderDay3TitleVar5;

  /// Daily reminder day 3 body variant 5
  ///
  /// In en, this message translates to:
  /// **'Notice what is here right now, without judging.'**
  String get reminderDay3BodyVar5;

  /// Daily reminder day 4 title
  ///
  /// In en, this message translates to:
  /// **'Small steps'**
  String get reminderDay4Title;

  /// Daily reminder day 4 body
  ///
  /// In en, this message translates to:
  /// **'A short practice is still practice.'**
  String get reminderDay4Body;

  /// Daily reminder day 5 title
  ///
  /// In en, this message translates to:
  /// **'A moment to come back'**
  String get reminderDay5Title;

  /// Daily reminder day 5 body
  ///
  /// In en, this message translates to:
  /// **'Sit down whenever you like and see what\'s there.'**
  String get reminderDay5Body;

  /// Daily reminder day 6 title
  ///
  /// In en, this message translates to:
  /// **'The door is open'**
  String get reminderDay6Title;

  /// Daily reminder day 6 body
  ///
  /// In en, this message translates to:
  /// **'Come back whenever you like. Nothing to catch up on.'**
  String get reminderDay6Body;

  /// Daily reminder day 7 title
  ///
  /// In en, this message translates to:
  /// **'Take a breather'**
  String get reminderDay7Title;

  /// Daily reminder day 7 body
  ///
  /// In en, this message translates to:
  /// **'A quiet moment on your own, just for you.'**
  String get reminderDay7Body;

  /// Daily reminder day 8 title
  ///
  /// In en, this message translates to:
  /// **'Start where you are'**
  String get reminderDay8Title;

  /// Daily reminder day 8 body
  ///
  /// In en, this message translates to:
  /// **'One mindful breath is a good beginning.'**
  String get reminderDay8Body;

  /// Daily reminder day 9 title
  ///
  /// In en, this message translates to:
  /// **'Find your center'**
  String get reminderDay9Title;

  /// Daily reminder day 9 body
  ///
  /// In en, this message translates to:
  /// **'Rest your attention on your breath for a moment.'**
  String get reminderDay9Body;

  /// Daily reminder day 10 title
  ///
  /// In en, this message translates to:
  /// **'Listen to the silence'**
  String get reminderDay10Title;

  /// Daily reminder day 10 body
  ///
  /// In en, this message translates to:
  /// **'Close your eyes and notice the sounds around you.'**
  String get reminderDay10Body;

  /// Daily reminder day 11 title
  ///
  /// In en, this message translates to:
  /// **'A kind pause'**
  String get reminderDay11Title;

  /// Daily reminder day 11 body
  ///
  /// In en, this message translates to:
  /// **'Stop, breathe and notice how you feel.'**
  String get reminderDay11Body;

  /// Daily reminder day 12 title
  ///
  /// In en, this message translates to:
  /// **'A calm moment'**
  String get reminderDay12Title;

  /// Daily reminder day 12 body
  ///
  /// In en, this message translates to:
  /// **'Some quiet time is here, whenever you like.'**
  String get reminderDay12Body;

  /// Daily reminder day 13 title
  ///
  /// In en, this message translates to:
  /// **'Gently'**
  String get reminderDay13Title;

  /// Daily reminder day 13 body
  ///
  /// In en, this message translates to:
  /// **'Sit for a few minutes and let your body rest.'**
  String get reminderDay13Body;

  /// Daily reminder day 14 title
  ///
  /// In en, this message translates to:
  /// **'Your space is still here'**
  String get reminderDay14Title;

  /// Daily reminder day 14 body
  ///
  /// In en, this message translates to:
  /// **'Your practice isn\'t going anywhere.'**
  String get reminderDay14Body;

  /// Daily reminder day 15 title
  ///
  /// In en, this message translates to:
  /// **'Pausing reminders'**
  String get reminderDay15Title;

  /// Daily reminder day 15 body
  ///
  /// In en, this message translates to:
  /// **'We won\'t send more reminders for now. Your practice stays here.'**
  String get reminderDay15Body;

  /// Daily reminder day 30 title
  ///
  /// In en, this message translates to:
  /// **'A quiet invitation'**
  String get reminderDay30Title;

  /// Daily reminder day 30 body
  ///
  /// In en, this message translates to:
  /// **'If you feel like sitting for a moment, we\'re here.'**
  String get reminderDay30Body;

  /// Tooltip text for repeat mode when set to normal (no repeat)
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get repeatModeNormal;

  /// Tooltip text for repeat mode when set to repeat once
  ///
  /// In en, this message translates to:
  /// **'Repeat Once'**
  String get repeatModeOnce;

  /// Tooltip text for repeat mode when set to repeat forever
  ///
  /// In en, this message translates to:
  /// **'Repeat Forever'**
  String get repeatModeForever;

  /// Repeat sheet option: no repeat
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get repeatModeOff;

  /// Repeat sheet: description of no repeat
  ///
  /// In en, this message translates to:
  /// **'Play once, then finish.'**
  String get repeatModeOffDescription;

  /// Repeat sheet: description of repeat once
  ///
  /// In en, this message translates to:
  /// **'Play it twice, then finish.'**
  String get repeatModeOnceDescription;

  /// Repeat sheet: description of repeat forever
  ///
  /// In en, this message translates to:
  /// **'Keep playing until you stop it.'**
  String get repeatModeForeverDescription;

  /// Title for adding a manual meditation session
  ///
  /// In en, this message translates to:
  /// **'Add Session'**
  String get addSession;

  /// Title for the dialog confirming deletion of a tracked session
  ///
  /// In en, this message translates to:
  /// **'Delete Session'**
  String get deleteSessionTitle;

  /// Confirmation message shown when the user long-presses a session to delete it
  ///
  /// In en, this message translates to:
  /// **'Delete this session from your practice history?'**
  String get deleteSessionConfirmation;

  /// Error snackbar shown when deleting a session fails
  ///
  /// In en, this message translates to:
  /// **'Failed to delete session.'**
  String get deleteSessionError;

  /// Label for date selection
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// Label for time selection
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// Placeholder text for date selection
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get selectDate;

  /// Tab label for adding a session on a single day
  ///
  /// In en, this message translates to:
  /// **'Single day'**
  String get singleDay;

  /// Tab label for adding sessions across a range of days
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get dateRange;

  /// Label for the start date in a range picker
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get startDate;

  /// Label for the end date in a range picker
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get endDate;

  /// Validation error when the end date precedes the start date
  ///
  /// In en, this message translates to:
  /// **'End date must be on or after the start date'**
  String get endDateBeforeStartError;

  /// Placeholder text for time selection
  ///
  /// In en, this message translates to:
  /// **'Select time'**
  String get selectTime;

  /// Placeholder text for duration input in minutes
  ///
  /// In en, this message translates to:
  /// **'Duration (minutes)'**
  String get durationInMinutes;

  /// Short placeholder text for duration input
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get minutes;

  /// Text to indicate an optional field
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// Title for morning meditation sessions
  ///
  /// In en, this message translates to:
  /// **'Morning meditation'**
  String get morningMeditation;

  /// Title for afternoon meditation sessions
  ///
  /// In en, this message translates to:
  /// **'Afternoon meditation'**
  String get afternoonMeditation;

  /// Title for evening meditation sessions
  ///
  /// In en, this message translates to:
  /// **'Evening meditation'**
  String get eveningMeditation;

  /// Title for night meditation sessions
  ///
  /// In en, this message translates to:
  /// **'Night meditation'**
  String get nightMeditation;

  /// Button text to add a session
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// Text shown for manually added meditation sessions
  ///
  /// In en, this message translates to:
  /// **'Added manually'**
  String get addedManually;

  /// Placeholder text shown for manually added sessions when no custom title is provided
  ///
  /// In en, this message translates to:
  /// **'Manually added session'**
  String get manuallyAddedSession;

  /// Explanation text for the add session dialog
  ///
  /// In en, this message translates to:
  /// **'If you\'ve done a meditation session outside the app, you can add it here to track it in your stats.'**
  String get addSessionExplanation;

  /// Error message shown when trying to add a session with a future date/time
  ///
  /// In en, this message translates to:
  /// **'Cannot add sessions in the future'**
  String get cannotAddFutureSession;

  /// Label prefix for meditation completion time
  ///
  /// In en, this message translates to:
  /// **'Completed at'**
  String get completedAt;

  /// Eyebrow on the home hero once the pack is under way (CONTINUE · pack), and the section name in Customise Home
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get upNextTitle;

  /// Caption next to the pack progress bar on the Your Path card, e.g. 3 of 7
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total}'**
  String upNextProgress(int completed, int total);

  /// Headline on the Up Next card when every session in the pinned pack is complete
  ///
  /// In en, this message translates to:
  /// **'You finished {packTitle}'**
  String upNextPackCompletedTitle(String packTitle);

  /// Supporting line on the completed Up Next card
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session complete} other{{count} sessions complete}}'**
  String upNextPackCompletedSubtitle(int count);

  /// Fallback button label on the completed Up Next card, used while the next pack's title is still loading
  ///
  /// In en, this message translates to:
  /// **'Start the next pack'**
  String get upNextPackCompletedCta;

  /// Button on the completed Up Next card, naming the next pack it will pin
  ///
  /// In en, this message translates to:
  /// **'Start {packTitle}'**
  String upNextPackCompletedCtaNamed(String packTitle);

  /// Headline shown when the user finishes the final pack in the curated sequence
  ///
  /// In en, this message translates to:
  /// **'You\'ve finished every pack in the series'**
  String get upNextPathCompletedTitle;

  /// Supporting line shown when there is no next pack to offer
  ///
  /// In en, this message translates to:
  /// **'Explore the library to find what\'s next.'**
  String get upNextPathCompletedSubtitle;

  /// Snackbar after the completed hero's button puts the next pack in the series on Home
  ///
  /// In en, this message translates to:
  /// **'{packTitle} is ready on Home'**
  String upNextNextPackPinnedSnack(String packTitle);

  /// Shows the current session number out of total sessions
  ///
  /// In en, this message translates to:
  /// **'Session {current} of {total}'**
  String upNextSessionCount(int current, int total);

  /// Title for the manage defaults screen
  ///
  /// In en, this message translates to:
  /// **'Manage Defaults'**
  String get manageDefaults;

  /// Section title for defaults
  ///
  /// In en, this message translates to:
  /// **'Defaults'**
  String get defaults;

  /// Label for default guide name setting
  ///
  /// In en, this message translates to:
  /// **'Default Guide Name'**
  String get defaultGuideName;

  /// Label for default duration setting
  ///
  /// In en, this message translates to:
  /// **'Default Duration'**
  String get defaultDuration;

  /// Message shown when default guide name is cleared
  ///
  /// In en, this message translates to:
  /// **'Default guide name cleared'**
  String get defaultGuideNameCleared;

  /// Message shown when default duration is cleared
  ///
  /// In en, this message translates to:
  /// **'Default duration cleared'**
  String get defaultDurationCleared;

  /// Text shown when a default value is not set
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// Note explaining how defaults work in Up Next
  ///
  /// In en, this message translates to:
  /// **'These defaults are set from your last selection on any track. Home uses them to skip the selection screen when you continue a pack.'**
  String get defaultsNote;

  /// Singular form of session
  ///
  /// In en, this message translates to:
  /// **'session'**
  String get session;

  /// Plural form of sessions
  ///
  /// In en, this message translates to:
  /// **'sessions'**
  String get sessions;

  /// Accessibility label for the play button in the player
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// Accessibility label for the pause button in the player
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// Accessibility label for the skip-back button in the player
  ///
  /// In en, this message translates to:
  /// **'Skip back 10 seconds'**
  String get skipBackward10Seconds;

  /// Accessibility label for the skip-forward button in the player
  ///
  /// In en, this message translates to:
  /// **'Skip forward 10 seconds'**
  String get skipForward10Seconds;

  /// Accessibility label for the repeat button in the player
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// Accessibility label for the close button in the player
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Accessibility label for the download button in the player
  ///
  /// In en, this message translates to:
  /// **'Download audio'**
  String get downloadAudio;

  /// Accessibility label for the delete-download button in the player
  ///
  /// In en, this message translates to:
  /// **'Delete download'**
  String get deleteDownload;

  /// Accessibility label for the playback speed control in the player
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get playbackSpeed;

  /// Speed sheet: button that sets playback speed back to 1.0x
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get speedReset;

  /// Background sound sheet: label above the list of ambient sounds
  ///
  /// In en, this message translates to:
  /// **'Sounds'**
  String get backgroundSoundsSection;

  /// Accessibility label for the report button in the player
  ///
  /// In en, this message translates to:
  /// **'Report issue'**
  String get reportIssue;

  /// Accessibility label for the retry/refresh button
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// Accessibility label prefix for the home hero card
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get upNext;

  /// Accessibility label for dismiss/close buttons
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// Accessibility label for the donation information button
  ///
  /// In en, this message translates to:
  /// **'Donation info'**
  String get donationInfo;

  /// Accessibility label for the clear search button
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// Accessibility label for the save button in the journal entry screen
  ///
  /// In en, this message translates to:
  /// **'Save journal entry'**
  String get saveJournalEntry;

  /// Accessibility label for the button that clears the saved default guide preference
  ///
  /// In en, this message translates to:
  /// **'Clear default guide'**
  String get clearDefault;

  /// Accessibility label for a locked track item
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get lockedContent;

  /// Stage 1 text in the Your Path explainer strip shown below the card on the home screen
  ///
  /// In en, this message translates to:
  /// **'Learn meditation one minute at a time. Sessions get longer as you learn.'**
  String get yourPathExplainerText;

  /// Stage 2 text in the Your Path explainer strip, shown after the user taps Got it
  ///
  /// In en, this message translates to:
  /// **'Swipe left to skip or open the pack.'**
  String get yourPathExplainerSwipeHint;

  /// Question on onboarding screen 1 — asking about the user's meditation experience
  ///
  /// In en, this message translates to:
  /// **'Have you meditated before?'**
  String get onboardingExperienceQuestion;

  /// Subtext below the question on onboarding screen 1
  ///
  /// In en, this message translates to:
  /// **'This helps us show you the right starting point.'**
  String get onboardingExperienceSubtext;

  /// Option 1 on onboarding screen 1 — user has never meditated
  ///
  /// In en, this message translates to:
  /// **'Never tried it'**
  String get onboardingExperienceNever;

  /// Option 2 on onboarding screen 1 — user has meditated a little
  ///
  /// In en, this message translates to:
  /// **'A little, here and there'**
  String get onboardingExperienceALittle;

  /// Option 3 on onboarding screen 1 — user has a regular meditation practice
  ///
  /// In en, this message translates to:
  /// **'I have a regular practice'**
  String get onboardingExperienceRegular;

  /// Question on onboarding screen 2 — asking about the user's intention
  ///
  /// In en, this message translates to:
  /// **'What are you hoping to get from Intronauts?'**
  String get onboardingIntentQuestion;

  /// Subtext below the question on onboarding screen 2
  ///
  /// In en, this message translates to:
  /// **'Pick whichever feels most true right now.'**
  String get onboardingIntentSubtext;

  /// Option 1 on onboarding screen 2 — user wants to learn to meditate
  ///
  /// In en, this message translates to:
  /// **'Learn how to meditate properly'**
  String get onboardingIntentLearn;

  /// Option 2 on onboarding screen 2 — user wants to build a regular habit
  ///
  /// In en, this message translates to:
  /// **'Build a regular habit'**
  String get onboardingIntentHabit;

  /// Option 3 on onboarding screen 2 — user wants to manage stress, sleep, or emotions
  ///
  /// In en, this message translates to:
  /// **'Manage stress, sleep, or emotions'**
  String get onboardingIntentStress;

  /// Step indicator label on onboarding question screen 1 (of 2)
  ///
  /// In en, this message translates to:
  /// **'1 of 2'**
  String get onboardingStep1of2;

  /// Step indicator label on onboarding question screen 2 (of 2)
  ///
  /// In en, this message translates to:
  /// **'2 of 2'**
  String get onboardingStep2of2;

  /// Question on onboarding attribution screen — asking how the user discovered Medito
  ///
  /// In en, this message translates to:
  /// **'How did you hear about Intronauts?'**
  String get onboardingAttributionQuestion;

  /// Subtext below the attribution question on onboarding
  ///
  /// In en, this message translates to:
  /// **'This helps us reach more people who need it.'**
  String get onboardingAttributionSubtext;

  /// Attribution option — user found Medito via a Google ad
  ///
  /// In en, this message translates to:
  /// **'Google ad'**
  String get onboardingAttributionGoogleAd;

  /// Attribution option — user found Medito via an Instagram or Facebook ad
  ///
  /// In en, this message translates to:
  /// **'Instagram or Facebook ad'**
  String get onboardingAttributionSocialAd;

  /// Attribution option — user heard about Medito from a friend
  ///
  /// In en, this message translates to:
  /// **'A friend told me'**
  String get onboardingAttributionFriend;

  /// Attribution option — user was recommended Medito by a therapist or healthcare professional
  ///
  /// In en, this message translates to:
  /// **'Therapist or healthcare professional'**
  String get onboardingAttributionTherapist;

  /// Attribution option (iOS only) — user found Medito by browsing the App Store
  ///
  /// In en, this message translates to:
  /// **'App Store'**
  String get onboardingAttributionAppStore;

  /// Attribution option (Android only) — user found Medito by browsing the Play Store
  ///
  /// In en, this message translates to:
  /// **'Play Store'**
  String get onboardingAttributionPlayStore;

  /// Attribution option — user found Medito via some other means
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get onboardingAttributionOther;

  /// Label above the free-text field on the attribution question, prompting users to type their own answer
  ///
  /// In en, this message translates to:
  /// **'Something else?'**
  String get onboardingAttributionOtherLabel;

  /// Placeholder text inside the free-text attribution field
  ///
  /// In en, this message translates to:
  /// **'Tell us where you heard about us'**
  String get onboardingAttributionOtherHint;

  /// Heading on the onboarding result screen for users who are new or want to learn (State A)
  ///
  /// In en, this message translates to:
  /// **'You\'re in the right place.'**
  String get onboardingResultLearnHeading;

  /// Body text on the onboarding result screen for State A
  ///
  /// In en, this message translates to:
  /// **'We\'ll start you off with just 1 minute and build from there. No experience needed — just show up.'**
  String get onboardingResultLearnBody;

  /// Heading on the onboarding result screen for users with some experience (State B)
  ///
  /// In en, this message translates to:
  /// **'Good to have you here.'**
  String get onboardingResultEaseInHeading;

  /// Body text on the onboarding result screen for State B
  ///
  /// In en, this message translates to:
  /// **'We\'ll ease you back in with short sessions that build on each other. Go at whatever pace suits you.'**
  String get onboardingResultEaseInBody;

  /// Heading on the onboarding result screen for users with a regular practice (State C)
  ///
  /// In en, this message translates to:
  /// **'Welcome to Intronauts.'**
  String get onboardingResultPracticeHeading;

  /// Body text on the onboarding result screen for State C
  ///
  /// In en, this message translates to:
  /// **'Your Daily is a great place to keep your practice going. A fresh session is waiting for you every day.'**
  String get onboardingResultPracticeBody;

  /// CTA button label on the onboarding result screen
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingResultCta;

  /// Accessibility label for the favorite button when the item is not yet favorited
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get addToFavorites;

  /// Snackbar after the star button adds a pack or track to Favorites
  ///
  /// In en, this message translates to:
  /// **'Added to Favorites'**
  String get addedToFavorites;

  /// Snackbar after the star button removes a pack or track from Favorites
  ///
  /// In en, this message translates to:
  /// **'Removed from Favorites'**
  String get removedFromFavorites;

  /// Accessibility label for the favorite button when the item is already favorited
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFromFavorites;

  /// Swipe action on the home Your Path card that opens the pack
  ///
  /// In en, this message translates to:
  /// **'Open pack'**
  String get openPack;

  /// Pack screen status row subtitle when every session in Your Path is complete
  ///
  /// In en, this message translates to:
  /// **'All sessions done'**
  String get yourPathAllDone;

  /// Title shown when the donation paywall webview fails to load
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load paywall'**
  String get connectionErrorTitle;

  /// Body text shown when the donation paywall webview fails to load
  ///
  /// In en, this message translates to:
  /// **'Please check your connection and try again.'**
  String get connectionErrorMessage;

  /// Retry button on the paywall load-error screen
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgainButton;

  /// Close button on the paywall load-error screen
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeButton;

  /// Button at the bottom of a pack track list that marks every track complete
  ///
  /// In en, this message translates to:
  /// **'Mark all complete'**
  String get markAllComplete;

  /// Button at the bottom of a pack track list that clears completion on every track
  ///
  /// In en, this message translates to:
  /// **'Mark all incomplete'**
  String get markAllIncomplete;

  /// Accessibility label for the per-track toggle when the track is not complete
  ///
  /// In en, this message translates to:
  /// **'Mark complete'**
  String get markTrackComplete;

  /// Accessibility label for the per-track toggle when the track is complete
  ///
  /// In en, this message translates to:
  /// **'Mark incomplete'**
  String get markTrackIncomplete;

  /// Title of the end-screen card that invites an anonymous user to add an email to their account
  ///
  /// In en, this message translates to:
  /// **'Keep your progress safe'**
  String get accountPromptTitle;

  /// Body of the end-screen account-conversion card
  ///
  /// In en, this message translates to:
  /// **'Add your email to take your practice history to a new phone.'**
  String get accountPromptBody;

  /// Primary button on the end-screen account-conversion card
  ///
  /// In en, this message translates to:
  /// **'Save my progress'**
  String get accountPromptCta;

  /// Primary pay button on the inline end-screen donation card
  ///
  /// In en, this message translates to:
  /// **'Donate {amount}/month'**
  String donateAmountPerMonth(String amount);

  /// Text before the Apple Pay mark on the Apple Pay button
  ///
  /// In en, this message translates to:
  /// **'Donate with'**
  String get donateWithApplePayPrefix;

  /// Link on the inline end-screen donation card that opens the full donation page
  ///
  /// In en, this message translates to:
  /// **'Other amount'**
  String get donateOtherAmount;

  /// Badge on the suggested amount chip
  ///
  /// In en, this message translates to:
  /// **'Most popular'**
  String get donateMostPopular;

  /// Small print under the inline pay button
  ///
  /// In en, this message translates to:
  /// **'Monthly, cancel any time. Secure payment via Stripe.'**
  String get donateMonthlyDisclosure;

  /// Content tag chip label (server tag id: sleep)
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get tagSleep;

  /// Content tag chip label (server tag id: stress)
  ///
  /// In en, this message translates to:
  /// **'Stress'**
  String get tagStress;

  /// Content tag chip label (server tag id: anxiety)
  ///
  /// In en, this message translates to:
  /// **'Anxiety'**
  String get tagAnxiety;

  /// Content tag chip label (server tag id: low_mood)
  ///
  /// In en, this message translates to:
  /// **'Low mood'**
  String get tagLowMood;

  /// Content tag chip label (server tag id: focus)
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get tagFocus;

  /// Content tag chip label (server tag id: calm)
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get tagCalm;

  /// Content tag chip label (server tag id: self_compassion)
  ///
  /// In en, this message translates to:
  /// **'Self-compassion'**
  String get tagSelfCompassion;

  /// Content tag chip label (server tag id: gratitude)
  ///
  /// In en, this message translates to:
  /// **'Gratitude'**
  String get tagGratitude;

  /// Content tag chip label (server tag id: emotions)
  ///
  /// In en, this message translates to:
  /// **'Difficult emotions'**
  String get tagEmotions;

  /// Content tag chip label (server tag id: pain)
  ///
  /// In en, this message translates to:
  /// **'Pain'**
  String get tagPain;

  /// Content tag chip label (server tag id: confidence)
  ///
  /// In en, this message translates to:
  /// **'Confidence'**
  String get tagConfidence;

  /// Content tag chip label (server tag id: relationships)
  ///
  /// In en, this message translates to:
  /// **'Relationships'**
  String get tagRelationships;

  /// Content tag chip label (server tag id: grief)
  ///
  /// In en, this message translates to:
  /// **'Grief'**
  String get tagGrief;

  /// Content tag chip label (server tag id: habit_building)
  ///
  /// In en, this message translates to:
  /// **'Habit building'**
  String get tagHabitBuilding;

  /// Content tag chip label (server tag id: breathing)
  ///
  /// In en, this message translates to:
  /// **'Breathing'**
  String get tagBreathing;

  /// Content tag chip label (server tag id: body_scan)
  ///
  /// In en, this message translates to:
  /// **'Body scan'**
  String get tagBodyScan;

  /// Content tag chip label (server tag id: loving_kindness)
  ///
  /// In en, this message translates to:
  /// **'Loving-kindness'**
  String get tagLovingKindness;

  /// Content tag chip label (server tag id: open_awareness)
  ///
  /// In en, this message translates to:
  /// **'Open awareness'**
  String get tagOpenAwareness;

  /// Content tag chip label (server tag id: visualization)
  ///
  /// In en, this message translates to:
  /// **'Visualisation'**
  String get tagVisualization;

  /// Content tag chip label (server tag id: mantra)
  ///
  /// In en, this message translates to:
  /// **'Mantra'**
  String get tagMantra;

  /// Content tag chip label (server tag id: walking)
  ///
  /// In en, this message translates to:
  /// **'Walking'**
  String get tagWalking;

  /// Content tag chip label (server tag id: reflection)
  ///
  /// In en, this message translates to:
  /// **'Reflection'**
  String get tagReflection;

  /// Content tag chip label (server tag id: sound)
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get tagSound;

  /// Content tag chip label (server tag id: guided_meditation)
  ///
  /// In en, this message translates to:
  /// **'Guided meditation'**
  String get tagGuidedMeditation;

  /// Content tag chip label (server tag id: talk)
  ///
  /// In en, this message translates to:
  /// **'Talks'**
  String get tagTalk;

  /// Content tag chip label (server tag id: sleep_story)
  ///
  /// In en, this message translates to:
  /// **'Sleep stories'**
  String get tagSleepStory;

  /// Content tag chip label (server tag id: music)
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get tagMusic;

  /// Content tag chip label (server tag id: nature_sounds)
  ///
  /// In en, this message translates to:
  /// **'Nature sounds'**
  String get tagNatureSounds;

  /// Content tag chip label (server tag id: course_lesson)
  ///
  /// In en, this message translates to:
  /// **'Course lessons'**
  String get tagCourseLesson;

  /// Content tag chip label (server tag id: beginners)
  ///
  /// In en, this message translates to:
  /// **'For beginners'**
  String get tagBeginners;

  /// Content tag chip label (server tag id: experienced)
  ///
  /// In en, this message translates to:
  /// **'Experienced'**
  String get tagExperienced;

  /// Content tag chip label (server tag id: teens_students)
  ///
  /// In en, this message translates to:
  /// **'Teens & students'**
  String get tagTeensStudents;

  /// Content tag chip label (server tag id: teachers)
  ///
  /// In en, this message translates to:
  /// **'Teachers'**
  String get tagTeachers;

  /// Content tag chip label (server tag id: workplace)
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get tagWorkplace;

  /// Content tag chip label (server tag id: kids)
  ///
  /// In en, this message translates to:
  /// **'Kids'**
  String get tagKids;

  /// Content tag chip label (server tag id: morning)
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get tagMorning;

  /// Content tag chip label (server tag id: evening)
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get tagEvening;

  /// Content tag chip label (server tag id: sos)
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get tagSos;

  /// Content tag chip label (server tag id: on_the_go)
  ///
  /// In en, this message translates to:
  /// **'On the go'**
  String get tagOnTheGo;

  /// Content tag chip label (server tag id: crisis)
  ///
  /// In en, this message translates to:
  /// **'Times of crisis'**
  String get tagCrisis;

  /// Content tag chip label (server tag id: spanish)
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get tagSpanish;

  /// Empty state on a tag page
  ///
  /// In en, this message translates to:
  /// **'No sessions with this tag yet'**
  String get tagNoTracks;

  /// No description provided for @sessionBells.
  ///
  /// In en, this message translates to:
  /// **'Session bells'**
  String get sessionBells;

  /// No description provided for @sessionBellsDescription.
  ///
  /// In en, this message translates to:
  /// **'A bell at the beginning, middle and end'**
  String get sessionBellsDescription;

  /// Eyebrow on the home hero when nothing in the pack has been played yet, e.g. START HERE · Getting started
  ///
  /// In en, this message translates to:
  /// **'Start here'**
  String get upNextStartHere;

  /// Short label on the home hero swipe tile for Remove from Home (tiles are narrow)
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeFromHomeShort;

  /// Swipe action on the home hero that stops showing this pack there (Home falls back to Getting started)
  ///
  /// In en, this message translates to:
  /// **'Remove from Home'**
  String get removeFromHome;

  /// Snackbar after removing a pack from the home hero; offers Undo
  ///
  /// In en, this message translates to:
  /// **'Removed from Home.'**
  String get removedFromHome;

  /// Pack screen play button when nothing in the pack has been played; also puts the pack on Home
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get packStart;

  /// Pack screen play button once some sessions are done; also puts the pack on Home
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get packContinue;

  /// Snackbar after the pack screen Start/Continue button puts a new pack on Home; offers Undo
  ///
  /// In en, this message translates to:
  /// **'Added to Home so you can pick up where you left off.'**
  String get packAddedToHome;

  /// Line under the Shop title on the native shop screen
  ///
  /// In en, this message translates to:
  /// **'Every purchase helps keep Medito free for everyone.'**
  String get shopSubtitle;

  /// First filter chip on the shop screen: every product, no collection filter
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get shopAllCollection;

  /// Product card price when sizes cost different amounts; price is already formatted with currency, e.g. 'From $28'
  ///
  /// In en, this message translates to:
  /// **'From {price}'**
  String shopFromPrice(String price);

  /// Badge/label on a product or size that can't be bought right now
  ///
  /// In en, this message translates to:
  /// **'Sold out'**
  String get shopSoldOut;

  /// Primary button on the product page
  ///
  /// In en, this message translates to:
  /// **'Add to bag'**
  String get shopAddToBag;

  /// Product page button label for a moment after adding
  ///
  /// In en, this message translates to:
  /// **'Added to bag'**
  String get shopAddedToBag;

  /// Product page primary button while no size is chosen
  ///
  /// In en, this message translates to:
  /// **'Select a size'**
  String get shopSelectSize;

  /// Label above the colour swatches on the product page
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get shopColour;

  /// Label above the size pills on the product page
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get shopSize;

  /// Label above option pills for products without colour or size, e.g. gift card amounts
  ///
  /// In en, this message translates to:
  /// **'Option'**
  String get shopOption;

  /// Title of the shopping bag sheet
  ///
  /// In en, this message translates to:
  /// **'Your bag'**
  String get shopBagTitle;

  /// Empty state title in the shopping bag sheet
  ///
  /// In en, this message translates to:
  /// **'Your bag is empty'**
  String get shopBagEmpty;

  /// Empty state body in the shopping bag sheet
  ///
  /// In en, this message translates to:
  /// **'Anything you add will wait here until you\'re ready.'**
  String get shopBagEmptyBody;

  /// Button in the empty bag that opens the shop
  ///
  /// In en, this message translates to:
  /// **'Browse the shop'**
  String get shopBrowse;

  /// Bag sheet: sum of item prices before shipping and tax
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get shopSubtotal;

  /// Bag sheet note under the subtotal
  ///
  /// In en, this message translates to:
  /// **'Shipping and taxes are calculated at checkout.'**
  String get shopShippingNote;

  /// Bag sheet button that opens the secure checkout page
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get shopCheckout;

  /// Bag sheet card shown after the user returned from checkout; offers to clear the bag
  ///
  /// In en, this message translates to:
  /// **'Already placed your order?'**
  String get shopCheckoutPrompt;

  /// Button that removes everything from the shopping bag
  ///
  /// In en, this message translates to:
  /// **'Clear bag'**
  String get shopClearBag;

  /// Note near the bottom of a product page
  ///
  /// In en, this message translates to:
  /// **'Medito is a nonprofit. Every purchase supports free meditation for everyone.'**
  String get shopSupportNote;

  /// Error state on the shop and product pages
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load the shop right now.'**
  String get shopLoadError;

  /// Fallback button on shop error states; opens shop.medito.app
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get shopOpenInBrowser;

  /// Bag sheet: remove a line from the bag
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get shopRemoveItem;

  /// Accessibility label for the + button in the bag
  ///
  /// In en, this message translates to:
  /// **'Increase quantity'**
  String get shopIncreaseQuantity;

  /// Accessibility label for the − button in the bag
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity'**
  String get shopDecreaseQuantity;

  /// Accessibility label for the bag icon; also snackbar action after adding an item
  ///
  /// In en, this message translates to:
  /// **'View bag'**
  String get shopViewBag;

  /// Fallback title for a product info section with no title
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get shopMoreDetails;

  /// Count of units in the shopping bag, under the bag title
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String shopBagItemCount(int count);

  /// Last tile of the home shop carousel; opens the full shop
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get shopSeeAll;

  /// Bag sheet: heading over a row of cheap add-on products (stickers)
  ///
  /// In en, this message translates to:
  /// **'Add a little something'**
  String get shopAddOnsTitle;

  /// Product page: link next to the size picker that opens the size chart
  ///
  /// In en, this message translates to:
  /// **'Size guide'**
  String get shopSizeGuide;

  /// Under the size chart on the product page
  ///
  /// In en, this message translates to:
  /// **'Garment measurements laid flat, from the supplier. They can vary by up to 2 in (5 cm), so compare with a tee you own.'**
  String get shopSizeChartNote;

  /// Size chart column: garment length
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get shopMeasureLength;

  /// Size chart column: garment chest width, laid flat
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get shopMeasureWidth;

  /// Size chart column: sleeve length
  ///
  /// In en, this message translates to:
  /// **'Sleeve'**
  String get shopMeasureSleeve;

  /// Size chart unit toggle: inches (abbreviation)
  ///
  /// In en, this message translates to:
  /// **'in'**
  String get shopInches;

  /// Size chart unit toggle: centimetres (abbreviation)
  ///
  /// In en, this message translates to:
  /// **'cm'**
  String get shopCentimetres;

  /// Title of the home Timer screen and of a timer session in the player
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get timerTitle;

  /// Timer screen mode toggle: counts up until the user ends the session
  ///
  /// In en, this message translates to:
  /// **'Stopwatch'**
  String get timerModeStopwatch;

  /// Label under the hours wheel on the Timer screen
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get timerHoursLabel;

  /// Label under the minutes wheel on the Timer screen
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get timerMinutesLabel;

  /// Body of the card explaining Stopwatch mode on the Timer screen
  ///
  /// In en, this message translates to:
  /// **'The clock counts up from zero, for up to 5 hours. Tap “End session” when you\'re done and your session is saved.'**
  String get timerStopwatchCaption;

  /// Timer screen primary button
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get timerStart;

  /// Player button that ends a timer session early (or finishes a stopwatch) and records it
  ///
  /// In en, this message translates to:
  /// **'End session'**
  String get timerEndSession;

  /// Caption under the elapsed time in a stopwatch session
  ///
  /// In en, this message translates to:
  /// **'elapsed'**
  String get timerElapsed;

  /// Snackbar when a timer session is ended before one minute
  ///
  /// In en, this message translates to:
  /// **'Sessions under a minute aren\'t saved'**
  String get timerTooShort;

  /// History row for a timer session, e.g. 'Timer · 20 min'
  ///
  /// In en, this message translates to:
  /// **'Timer · {duration}'**
  String timerHistoryTitle(String duration);

  /// Screen reader label of a duration chip on the Timer screen
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes'**
  String timerPresetSemantics(int minutes);

  /// Background sound row offline when the sound was never downloaded, so it cannot play
  ///
  /// In en, this message translates to:
  /// **'Not downloaded. Connect to play'**
  String get soundNeedsConnection;

  /// Title of the card explaining Stopwatch mode on the Timer screen
  ///
  /// In en, this message translates to:
  /// **'Sit for as long as you like'**
  String get timerStopwatchTitle;

  /// Offline screen link that opens the Timer, which works without a connection
  ///
  /// In en, this message translates to:
  /// **'Open timer'**
  String get openTimer;

  /// Etiqueta del contador de regresos en Inicio.
  ///
  /// In en, this message translates to:
  /// **'You\'ve returned'**
  String get returnsHomeLabel;

  /// Texto debajo del contador de regresos en Inicio.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{time to your practice} other{times to your practice}}'**
  String returnsHomeCaption(int count);

  /// Nombre del total de días de práctica.
  ///
  /// In en, this message translates to:
  /// **'Returns'**
  String get returnsLabel;

  /// Total previsto tras agregar sesiones manuales.
  ///
  /// In en, this message translates to:
  /// **'New returns total'**
  String get projectedReturnsLabel;

  /// Total de regresos al terminar una sesión.
  ///
  /// In en, this message translates to:
  /// **'You\'ve returned {count, plural, =1{once} other{{count} times}}'**
  String returnsCompletion(int count);

  /// Encabezado al terminar una sesión después de una pausa.
  ///
  /// In en, this message translates to:
  /// **'You came back.'**
  String get returnedHeadline;

  /// Duración de la pausa entre dos días de práctica.
  ///
  /// In en, this message translates to:
  /// **'{count} days passed. That\'s okay: coming back is exactly what we\'re practicing.'**
  String returnedAfterPause(int count);

  /// Días de práctica en los últimos siete días, incluido hoy.
  ///
  /// In en, this message translates to:
  /// **'You showed up {count, plural, =1{1 day} other{{count} days}} this week'**
  String practiceDaysThisWeek(int count);

  /// Etiqueta de accesibilidad del botón de estadísticas en modo Zen.
  ///
  /// In en, this message translates to:
  /// **'View practice stats'**
  String get viewPracticeStats;

  /// Título del selector de inicio del día.
  ///
  /// In en, this message translates to:
  /// **'When does your day start?'**
  String get dayBoundaryTitle;

  /// Explica el ajuste de inicio del día de práctica.
  ///
  /// In en, this message translates to:
  /// **'Choose when your practice day starts. If you meditate after midnight, you can count it toward the previous day.'**
  String get dayBoundaryDescription;

  /// Explica cómo se agrupan las sesiones anteriores.
  ///
  /// In en, this message translates to:
  /// **'Changing this setting groups past sessions into days using the new start time.'**
  String get dayBoundaryNote;

  /// Opción predeterminada del selector de inicio del día.
  ///
  /// In en, this message translates to:
  /// **'Midnight (default)'**
  String get dayBoundaryMidnight;

  /// Opción en horas para el inicio del día.
  ///
  /// In en, this message translates to:
  /// **'{hour}:00 AM'**
  String dayBoundaryHour(int hour);

  /// Botón para guardar el inicio del día.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get dayBoundarySave;

  /// No description provided for @timerBells.
  ///
  /// In en, this message translates to:
  /// **'Bells'**
  String get timerBells;

  /// No description provided for @timerStartBell.
  ///
  /// In en, this message translates to:
  /// **'At the start'**
  String get timerStartBell;

  /// No description provided for @timerEndBell.
  ///
  /// In en, this message translates to:
  /// **'At the end'**
  String get timerEndBell;

  /// No description provided for @timerBellRepeats.
  ///
  /// In en, this message translates to:
  /// **'Times it rings'**
  String get timerBellRepeats;

  /// No description provided for @timerBellRepeatCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 time} other{{count} times}}'**
  String timerBellRepeatCount(int count);

  /// No description provided for @timerBellEvery.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{Every 1 minute} other{Every {minutes} minutes}}'**
  String timerBellEvery(int minutes);

  /// No description provided for @timerBellInterval.
  ///
  /// In en, this message translates to:
  /// **'Bell every…'**
  String get timerBellInterval;

  /// No description provided for @timerBellsOff.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get timerBellsOff;

  /// No description provided for @timerRandomBells.
  ///
  /// In en, this message translates to:
  /// **'Random bells'**
  String get timerRandomBells;

  /// No description provided for @timerRandomBellCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bell} other{{count} bells}}'**
  String timerRandomBellCount(int count);

  /// No description provided for @timerExtraTime.
  ///
  /// In en, this message translates to:
  /// **'Extra time'**
  String get timerExtraTime;

  /// No description provided for @timerExtraTimeDescription.
  ///
  /// In en, this message translates to:
  /// **'When the time is up, the clock keeps counting. Tap “End session” to finish.'**
  String get timerExtraTimeDescription;

  /// No description provided for @timerExtraTimeElapsed.
  ///
  /// In en, this message translates to:
  /// **'Extra time +{time}'**
  String timerExtraTimeElapsed(String time);

  /// No description provided for @timerBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Screen'**
  String get timerBackgroundTitle;

  /// No description provided for @timerBackgroundAnimation.
  ///
  /// In en, this message translates to:
  /// **'Animation'**
  String get timerBackgroundAnimation;

  /// No description provided for @timerBackgroundImage.
  ///
  /// In en, this message translates to:
  /// **'Gradients'**
  String get timerBackgroundImage;

  /// No description provided for @timerBackgroundColor.
  ///
  /// In en, this message translates to:
  /// **'Colors'**
  String get timerBackgroundColor;

  /// No description provided for @timerBackgroundNone.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get timerBackgroundNone;

  /// No description provided for @timerBackgroundBreathing.
  ///
  /// In en, this message translates to:
  /// **'Breathing'**
  String get timerBackgroundBreathing;

  /// No description provided for @timerBackgroundWaves.
  ///
  /// In en, this message translates to:
  /// **'Waves'**
  String get timerBackgroundWaves;

  /// No description provided for @timerBackgroundParticles.
  ///
  /// In en, this message translates to:
  /// **'Particles'**
  String get timerBackgroundParticles;

  /// No description provided for @timerBackgroundSunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get timerBackgroundSunrise;

  /// No description provided for @timerBackgroundMist.
  ///
  /// In en, this message translates to:
  /// **'Mist'**
  String get timerBackgroundMist;

  /// No description provided for @timerBackgroundNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get timerBackgroundNight;

  /// No description provided for @timerBackgroundSlate.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get timerBackgroundSlate;

  /// No description provided for @timerBackgroundForest.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get timerBackgroundForest;

  /// No description provided for @timerBackgroundPlum.
  ///
  /// In en, this message translates to:
  /// **'Plum'**
  String get timerBackgroundPlum;

  /// No description provided for @timerBackgroundOcean.
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get timerBackgroundOcean;

  /// No description provided for @timerBackgroundCream.
  ///
  /// In en, this message translates to:
  /// **'Cream'**
  String get timerBackgroundCream;

  /// No description provided for @timerBackgroundIce.
  ///
  /// In en, this message translates to:
  /// **'Ice'**
  String get timerBackgroundIce;

  /// No description provided for @timerBackgroundRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get timerBackgroundRose;

  /// No description provided for @timerBackgroundLavender.
  ///
  /// In en, this message translates to:
  /// **'Lavender'**
  String get timerBackgroundLavender;

  /// No description provided for @timerExtraTimeCount.
  ///
  /// In en, this message translates to:
  /// **'+{time}'**
  String timerExtraTimeCount(String time);

  /// No description provided for @timerSavedPresets.
  ///
  /// In en, this message translates to:
  /// **'Your saved timers'**
  String get timerSavedPresets;

  /// No description provided for @timerSavePreset.
  ///
  /// In en, this message translates to:
  /// **'Save these settings'**
  String get timerSavePreset;

  /// No description provided for @timerPresetName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get timerPresetName;

  /// No description provided for @timerPresetSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get timerPresetSave;

  /// No description provided for @timerPresetCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get timerPresetCancel;

  /// No description provided for @timerDeletePresetQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String timerDeletePresetQuestion(String name);

  /// No description provided for @timerPresetDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get timerPresetDelete;

  /// No description provided for @timerPresetLimit.
  ///
  /// In en, this message translates to:
  /// **'You have 20 timers. Delete one to save another.'**
  String get timerPresetLimit;

  /// No description provided for @timerPresetWriteError.
  ///
  /// In en, this message translates to:
  /// **'Unable to save the change. Try again.'**
  String get timerPresetWriteError;

  /// No description provided for @timerStopError.
  ///
  /// In en, this message translates to:
  /// **'Unable to stop the timer. Try again.'**
  String get timerStopError;

  /// No description provided for @bellSoundActual.
  ///
  /// In en, this message translates to:
  /// **'Classic bell'**
  String get bellSoundActual;

  /// No description provided for @bellSoundTibetanBowl.
  ///
  /// In en, this message translates to:
  /// **'Tibetan bowl'**
  String get bellSoundTibetanBowl;

  /// No description provided for @bellSoundWoodBlock.
  ///
  /// In en, this message translates to:
  /// **'Wood block'**
  String get bellSoundWoodBlock;

  /// No description provided for @bellSoundSmallBell.
  ///
  /// In en, this message translates to:
  /// **'Small bell'**
  String get bellSoundSmallBell;

  /// No description provided for @bellSoundSoftGong.
  ///
  /// In en, this message translates to:
  /// **'Soft gong'**
  String get bellSoundSoftGong;

  /// No description provided for @bellSoundCrystalBowl.
  ///
  /// In en, this message translates to:
  /// **'Crystal bowl'**
  String get bellSoundCrystalBowl;

  /// No description provided for @bellSoundTuningFork.
  ///
  /// In en, this message translates to:
  /// **'Tuning fork'**
  String get bellSoundTuningFork;

  /// No description provided for @bellSoundWindGong.
  ///
  /// In en, this message translates to:
  /// **'Wind gong'**
  String get bellSoundWindGong;

  /// No description provided for @bellSoundFrameDrum.
  ///
  /// In en, this message translates to:
  /// **'Frame drum'**
  String get bellSoundFrameDrum;

  /// No description provided for @bellSoundHandpan.
  ///
  /// In en, this message translates to:
  /// **'Handpan'**
  String get bellSoundHandpan;

  /// No description provided for @bellSoundRainstick.
  ///
  /// In en, this message translates to:
  /// **'Rainstick'**
  String get bellSoundRainstick;

  /// No description provided for @bellSoundTempleBell.
  ///
  /// In en, this message translates to:
  /// **'Temple bell'**
  String get bellSoundTempleBell;

  /// No description provided for @bellSoundLargeBowl.
  ///
  /// In en, this message translates to:
  /// **'Large bowl'**
  String get bellSoundLargeBowl;

  /// No description provided for @bellSoundTingsha.
  ///
  /// In en, this message translates to:
  /// **'Tingsha cymbals'**
  String get bellSoundTingsha;

  /// No description provided for @bellSoundKalimba.
  ///
  /// In en, this message translates to:
  /// **'Kalimba'**
  String get bellSoundKalimba;

  /// No description provided for @bellSoundBambooFlute.
  ///
  /// In en, this message translates to:
  /// **'Bamboo flute'**
  String get bellSoundBambooFlute;

  /// No description provided for @bellSoundWindChimes.
  ///
  /// In en, this message translates to:
  /// **'Wind chimes'**
  String get bellSoundWindChimes;

  /// No description provided for @bellSoundSelection.
  ///
  /// In en, this message translates to:
  /// **'Sound: {name}'**
  String bellSoundSelection(String name);

  /// No description provided for @bellSoundPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview {name}'**
  String bellSoundPreview(String name);

  /// No description provided for @timerExit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get timerExit;

  /// No description provided for @timerEndConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'End the session?'**
  String get timerEndConfirmTitle;

  /// No description provided for @timerEndConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ve meditated {minutes} min.'**
  String timerEndConfirmBody(int minutes);

  /// No description provided for @timerShortSessionWarning.
  ///
  /// In en, this message translates to:
  /// **'You\'ve meditated less than a minute. Sessions under a minute aren\'t saved.'**
  String get timerShortSessionWarning;

  /// No description provided for @timerEndConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get timerEndConfirmAction;

  /// No description provided for @timerKeepMeditating.
  ///
  /// In en, this message translates to:
  /// **'Keep meditating'**
  String get timerKeepMeditating;

  /// No description provided for @timerExitConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the session?'**
  String get timerExitConfirmTitle;

  /// No description provided for @timerExitConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ve meditated {minutes} min. Do you want to save them?'**
  String timerExitConfirmBody(int minutes);

  /// No description provided for @timerSaveAndExit.
  ///
  /// In en, this message translates to:
  /// **'Save and exit'**
  String get timerSaveAndExit;

  /// No description provided for @timerExitWithoutSaving.
  ///
  /// In en, this message translates to:
  /// **'Exit without saving'**
  String get timerExitWithoutSaving;

  /// No description provided for @timerPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get timerPaused;

  /// No description provided for @timerPrepLabel.
  ///
  /// In en, this message translates to:
  /// **'Get ready'**
  String get timerPrepLabel;

  /// Screen reader sentence for the remaining time. form is 'one' when the first unit is 1 (Spanish says «Queda»).
  ///
  /// In en, this message translates to:
  /// **'{form, select, one{{time} left} other{{time} left}}'**
  String timerTimeLeftSemantics(String form, String time);

  /// No description provided for @timerTimeElapsedSemantics.
  ///
  /// In en, this message translates to:
  /// **'{time} so far'**
  String timerTimeElapsedSemantics(String time);

  /// No description provided for @timerSpokenHours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour} other{{hours} hours}}'**
  String timerSpokenHours(int hours);

  /// No description provided for @timerSpokenMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String timerSpokenMinutes(int minutes);

  /// No description provided for @timerSpokenSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, =1{1 second} other{{seconds} seconds}}'**
  String timerSpokenSeconds(int seconds);

  /// No description provided for @timerSpokenTimeLeft.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute left} other{{minutes} minutes left}}'**
  String timerSpokenTimeLeft(int minutes);

  /// No description provided for @timerStageLabel.
  ///
  /// In en, this message translates to:
  /// **'{stage} · part {index} of {total}'**
  String timerStageLabel(String stage, int index, int total);

  /// No description provided for @timerDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get timerDone;

  /// No description provided for @timerHeadphonesPaused.
  ///
  /// In en, this message translates to:
  /// **'Session paused: your headphones were disconnected'**
  String get timerHeadphonesPaused;

  /// No description provided for @timerOtherAudioPaused.
  ///
  /// In en, this message translates to:
  /// **'Session paused: another app started playing'**
  String get timerOtherAudioPaused;

  /// No description provided for @timerAlertsChannel.
  ///
  /// In en, this message translates to:
  /// **'Timer alerts'**
  String get timerAlertsChannel;

  /// No description provided for @timerEndBackupChannel.
  ///
  /// In en, this message translates to:
  /// **'Timer end'**
  String get timerEndBackupChannel;

  /// No description provided for @timerEndBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Your meditation is over'**
  String get timerEndBackupTitle;

  /// No description provided for @timerEndBackupBody.
  ///
  /// In en, this message translates to:
  /// **'Your {minutes} min are up.'**
  String timerEndBackupBody(int minutes);

  /// No description provided for @timerEndBackupSilentChannel.
  ///
  /// In en, this message translates to:
  /// **'Timer end (vibration only)'**
  String get timerEndBackupSilentChannel;

  /// No description provided for @timerLaunchBusy.
  ///
  /// In en, this message translates to:
  /// **'You already have a session in progress. End it to start another.'**
  String get timerLaunchBusy;

  /// No description provided for @timerDndRuleName.
  ///
  /// In en, this message translates to:
  /// **'Meditation timer'**
  String get timerDndRuleName;

  /// No description provided for @timerRecoveredSession.
  ///
  /// In en, this message translates to:
  /// **'We saved your {minutes}-min session.'**
  String timerRecoveredSession(int minutes);

  /// No description provided for @timerPrepTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get timerPrepTitle;

  /// No description provided for @timerPrepDescription.
  ///
  /// In en, this message translates to:
  /// **'A short countdown to settle in. It doesn\'t count as meditation time.'**
  String get timerPrepDescription;

  /// No description provided for @timerPrepOff.
  ///
  /// In en, this message translates to:
  /// **'No wait'**
  String get timerPrepOff;

  /// No description provided for @timerPrepSecondsOption.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String timerPrepSecondsOption(int seconds);

  /// No description provided for @timerPrepMinutesOption.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String timerPrepMinutesOption(int minutes);

  /// No description provided for @timerZeroHint.
  ///
  /// In en, this message translates to:
  /// **'Choose at least 1 minute to start.'**
  String get timerZeroHint;

  /// No description provided for @timerStartError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start the timer. Please try again.'**
  String get timerStartError;

  /// No description provided for @statsBeforeSignIn.
  ///
  /// In en, this message translates to:
  /// **'On this phone, before you signed in: {sessions, plural, =1{1 session} other{{sessions} sessions}}, {minutes} min.'**
  String statsBeforeSignIn(int sessions, int minutes);

  /// No description provided for @timerExitFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t leave the session. Please try again.'**
  String get timerExitFailed;

  /// No description provided for @timerVolumeZeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Your volume is at zero'**
  String get timerVolumeZeroTitle;

  /// No description provided for @timerVolumeZeroBody.
  ///
  /// In en, this message translates to:
  /// **'You won\'t hear the bells. Turn up your media volume.'**
  String get timerVolumeZeroBody;

  /// No description provided for @timerStartAnyway.
  ///
  /// In en, this message translates to:
  /// **'Start anyway'**
  String get timerStartAnyway;

  /// No description provided for @timerExtraTimeBellHint.
  ///
  /// In en, this message translates to:
  /// **'Turn on the end bell so you know when the time is up.'**
  String get timerExtraTimeBellHint;

  /// No description provided for @timerPresetAutoName.
  ///
  /// In en, this message translates to:
  /// **'{duration} · {bell}'**
  String timerPresetAutoName(String duration, String bell);

  /// No description provided for @timerManagePresets.
  ///
  /// In en, this message translates to:
  /// **'Edit saved timers'**
  String get timerManagePresets;

  /// No description provided for @timerPresetRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get timerPresetRename;

  /// No description provided for @timerPresetUpdate.
  ///
  /// In en, this message translates to:
  /// **'Save current settings'**
  String get timerPresetUpdate;

  /// No description provided for @timerPresetUpdated.
  ///
  /// In en, this message translates to:
  /// **'Changes saved'**
  String get timerPresetUpdated;

  /// No description provided for @timerPresetMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get timerPresetMoveUp;

  /// No description provided for @timerPresetMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get timerPresetMoveDown;

  /// No description provided for @timerPresetLoaded.
  ///
  /// In en, this message translates to:
  /// **'Loaded “{name}”. Tap Start when you\'re ready.'**
  String timerPresetLoaded(String name);

  /// No description provided for @timerPresetOptions.
  ///
  /// In en, this message translates to:
  /// **'Options for “{name}”'**
  String timerPresetOptions(String name);

  /// No description provided for @timerBellsSummaryNone.
  ///
  /// In en, this message translates to:
  /// **'No bells'**
  String get timerBellsSummaryNone;

  /// No description provided for @timerSummaryStart.
  ///
  /// In en, this message translates to:
  /// **'at the start'**
  String get timerSummaryStart;

  /// No description provided for @timerSummaryEnd.
  ///
  /// In en, this message translates to:
  /// **'at the end'**
  String get timerSummaryEnd;

  /// No description provided for @timerSummaryInterval.
  ///
  /// In en, this message translates to:
  /// **'every {minutes} min'**
  String timerSummaryInterval(int minutes);

  /// No description provided for @timerSummaryRandom.
  ///
  /// In en, this message translates to:
  /// **'{count} at random'**
  String timerSummaryRandom(int count);

  /// No description provided for @timerSummaryVibration.
  ///
  /// In en, this message translates to:
  /// **'vibration'**
  String get timerSummaryVibration;

  /// No description provided for @timerBellOutputTitle.
  ///
  /// In en, this message translates to:
  /// **'How they alert you'**
  String get timerBellOutputTitle;

  /// No description provided for @timerBellOutputSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get timerBellOutputSound;

  /// No description provided for @timerBellOutputVibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration only'**
  String get timerBellOutputVibration;

  /// No description provided for @timerBellOutputBoth.
  ///
  /// In en, this message translates to:
  /// **'Sound and vibration'**
  String get timerBellOutputBoth;

  /// No description provided for @timerBellOutputVibrationHint.
  ///
  /// In en, this message translates to:
  /// **'Useful when you meditate next to others. Some phones don\'t vibrate while locked.'**
  String get timerBellOutputVibrationHint;

  /// No description provided for @timerSpokenCues.
  ///
  /// In en, this message translates to:
  /// **'Announce the time left'**
  String get timerSpokenCues;

  /// No description provided for @timerSpokenCuesDescription.
  ///
  /// In en, this message translates to:
  /// **'A voice tells you when 10, 5 and 1 minutes are left.'**
  String get timerSpokenCuesDescription;

  /// No description provided for @timerStagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Session in parts'**
  String get timerStagesTitle;

  /// No description provided for @timerStagesDescription.
  ///
  /// In en, this message translates to:
  /// **'For example: sitting, walking, sitting. Each part starts with its own bell.'**
  String get timerStagesDescription;

  /// No description provided for @timerStageSit.
  ///
  /// In en, this message translates to:
  /// **'Sitting'**
  String get timerStageSit;

  /// No description provided for @timerStageWalk.
  ///
  /// In en, this message translates to:
  /// **'Walking'**
  String get timerStageWalk;

  /// No description provided for @timerStageRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get timerStageRest;

  /// No description provided for @timerStageAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a part'**
  String get timerStageAdd;

  /// No description provided for @timerStageRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove part'**
  String get timerStageRemove;

  /// No description provided for @timerStagesTotal.
  ///
  /// In en, this message translates to:
  /// **'Total: {duration}'**
  String timerStagesTotal(String duration);

  /// No description provided for @timerStageLimit.
  ///
  /// In en, this message translates to:
  /// **'You can have up to 6 parts.'**
  String get timerStageLimit;

  /// No description provided for @timerStageMinus.
  ///
  /// In en, this message translates to:
  /// **'One minute less'**
  String get timerStageMinus;

  /// No description provided for @timerStagePlus.
  ///
  /// In en, this message translates to:
  /// **'One minute more'**
  String get timerStagePlus;

  /// No description provided for @timerHoursWheelLabel.
  ///
  /// In en, this message translates to:
  /// **'Hours: {value}'**
  String timerHoursWheelLabel(int value);

  /// No description provided for @timerMinutesWheelLabel.
  ///
  /// In en, this message translates to:
  /// **'Minutes: {value}'**
  String timerMinutesWheelLabel(int value);

  /// No description provided for @timerCompletedTitle.
  ///
  /// In en, this message translates to:
  /// **'You meditated {duration}'**
  String timerCompletedTitle(String duration);

  /// No description provided for @timerSaveNote.
  ///
  /// In en, this message translates to:
  /// **'Save a note'**
  String get timerSaveNote;

  /// No description provided for @timerRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get timerRepeat;

  /// No description provided for @timerNoteHint.
  ///
  /// In en, this message translates to:
  /// **'What did you notice in your practice?'**
  String get timerNoteHint;

  /// No description provided for @timerNoteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get timerNoteSaved;

  /// No description provided for @timerNoteError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your note. Please try again.'**
  String get timerNoteError;

  /// No description provided for @timerClosingFallback.
  ///
  /// In en, this message translates to:
  /// **'Thank you for giving yourself this time.'**
  String get timerClosingFallback;

  /// No description provided for @timerHealthCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Save your minutes to Health'**
  String get timerHealthCardTitle;

  /// No description provided for @timerHealthCardBody.
  ///
  /// In en, this message translates to:
  /// **'Your sessions are saved as mindful minutes. We only write; we never read your data.'**
  String get timerHealthCardBody;

  /// No description provided for @timerHealthCardEnable.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get timerHealthCardEnable;

  /// No description provided for @timerHealthCardLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get timerHealthCardLater;

  /// No description provided for @timerSettingsSection.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get timerSettingsSection;

  /// No description provided for @timerMixWithOthersTitle.
  ///
  /// In en, this message translates to:
  /// **'Music from other apps'**
  String get timerMixWithOthersTitle;

  /// No description provided for @timerMixWithOthersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Let music from other apps keep playing while you use the timer.'**
  String get timerMixWithOthersSubtitle;

  /// No description provided for @timerKeepScreenOnTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep the screen on'**
  String get timerKeepScreenOnTitle;

  /// No description provided for @timerKeepScreenOnSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The screen stays on while you use the timer.'**
  String get timerKeepScreenOnSubtitle;

  /// No description provided for @mindfulnessBellsTitle.
  ///
  /// In en, this message translates to:
  /// **'Bells during the day'**
  String get mindfulnessBellsTitle;

  /// No description provided for @mindfulnessBellsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A gentle reminder to pause and breathe.'**
  String get mindfulnessBellsSubtitle;

  /// No description provided for @mindfulnessBellsFrom.
  ///
  /// In en, this message translates to:
  /// **'From {time}'**
  String mindfulnessBellsFrom(String time);

  /// No description provided for @mindfulnessBellsUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {time}'**
  String mindfulnessBellsUntil(String time);

  /// No description provided for @mindfulnessBellsEvery.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{Every hour} other{Every {hours} hours}}'**
  String mindfulnessBellsEvery(int hours);

  /// No description provided for @mindfulnessBellNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Mindfulness bell'**
  String get mindfulnessBellNotificationTitle;

  /// No description provided for @mindfulnessBellNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Pause and take a breath.'**
  String get mindfulnessBellNotificationBody;

  /// No description provided for @mindfulnessBellsPermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications to get the bells.'**
  String get mindfulnessBellsPermissionNeeded;

  /// No description provided for @timerShortcutMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes}-min timer'**
  String timerShortcutMinutes(int minutes);

  /// No description provided for @timerShortcutLast.
  ///
  /// In en, this message translates to:
  /// **'Repeat last timer'**
  String get timerShortcutLast;

  /// No description provided for @timerHousePracticesTitle.
  ///
  /// In en, this message translates to:
  /// **'House practices'**
  String get timerHousePracticesTitle;

  /// No description provided for @mantraCounterTitle.
  ///
  /// In en, this message translates to:
  /// **'Mantra counter'**
  String get mantraCounterTitle;

  /// No description provided for @mantraCounterHint.
  ///
  /// In en, this message translates to:
  /// **'Tap anywhere on the screen to count.'**
  String get mantraCounterHint;

  /// No description provided for @mantraCounterBeads.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total}'**
  String mantraCounterBeads(int count, int total);

  /// No description provided for @mantraCounterRounds.
  ///
  /// In en, this message translates to:
  /// **'{rounds, plural, =0{No rounds yet} =1{1 round} other{{rounds} rounds}}'**
  String mantraCounterRounds(int rounds);

  /// No description provided for @mantraCounterTapAction.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get mantraCounterTapAction;

  /// No description provided for @mantraCounterMenu.
  ///
  /// In en, this message translates to:
  /// **'Counter options'**
  String get mantraCounterMenu;

  /// No description provided for @mantraCounterReset.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get mantraCounterReset;

  /// No description provided for @mantraCounterResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Start the count over? Your total stays the same.'**
  String get mantraCounterResetConfirm;

  /// No description provided for @mantraTotalSwitch.
  ///
  /// In en, this message translates to:
  /// **'Keep my total'**
  String get mantraTotalSwitch;

  /// No description provided for @mantraTotalValue.
  ///
  /// In en, this message translates to:
  /// **'Total: {total}'**
  String mantraTotalValue(int total);

  /// No description provided for @mantraTotalAdd.
  ///
  /// In en, this message translates to:
  /// **'Add counts'**
  String get mantraTotalAdd;

  /// No description provided for @mantraTotalAddHint.
  ///
  /// In en, this message translates to:
  /// **'Counts done outside the app'**
  String get mantraTotalAddHint;

  /// No description provided for @mantraTotalAddConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get mantraTotalAddConfirm;

  /// No description provided for @mantraTotalClear.
  ///
  /// In en, this message translates to:
  /// **'Delete my total'**
  String get mantraTotalClear;

  /// No description provided for @mantraTotalClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete your total? This can\'t be undone.'**
  String get mantraTotalClearConfirm;

  /// No description provided for @mantraPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Your counts are saved only on this phone.'**
  String get mantraPrivacyNote;

  /// No description provided for @reminderActionSit3.
  ///
  /// In en, this message translates to:
  /// **'Sit for 3 min'**
  String get reminderActionSit3;

  /// No description provided for @reminderActionNotToday.
  ///
  /// In en, this message translates to:
  /// **'Not today'**
  String get reminderActionNotToday;

  /// No description provided for @timerSessionNounDefault.
  ///
  /// In en, this message translates to:
  /// **'session'**
  String get timerSessionNounDefault;

  /// No description provided for @timerSavedSessionNoun.
  ///
  /// In en, this message translates to:
  /// **'We saved your {noun} of {minutes} min.'**
  String timerSavedSessionNoun(String noun, int minutes);

  /// No description provided for @settingsTimerOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Just the timer'**
  String get settingsTimerOnlyTitle;

  /// No description provided for @settingsTimerOnlyOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the app on the timer'**
  String get settingsTimerOnlyOpen;

  /// No description provided for @settingsTimerOnlySkipEnd.
  ///
  /// In en, this message translates to:
  /// **'Skip the end screen'**
  String get settingsTimerOnlySkipEnd;

  /// No description provided for @settingsExportPractice.
  ///
  /// In en, this message translates to:
  /// **'Export my practice'**
  String get settingsExportPractice;

  /// No description provided for @settingsExportPracticeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'CSV file with the sessions saved on this phone.'**
  String get settingsExportPracticeSubtitle;

  /// No description provided for @exportCsvHeader.
  ///
  /// In en, this message translates to:
  /// **'date,time,kind,minutes,content,source'**
  String get exportCsvHeader;

  /// No description provided for @exportKindTimer.
  ///
  /// In en, this message translates to:
  /// **'timer'**
  String get exportKindTimer;

  /// No description provided for @exportKindGuided.
  ///
  /// In en, this message translates to:
  /// **'guided'**
  String get exportKindGuided;

  /// No description provided for @exportKindManual.
  ///
  /// In en, this message translates to:
  /// **'manual'**
  String get exportKindManual;

  /// No description provided for @exportSourceAccount.
  ///
  /// In en, this message translates to:
  /// **'account'**
  String get exportSourceAccount;

  /// No description provided for @exportSourceDevice.
  ///
  /// In en, this message translates to:
  /// **'this phone'**
  String get exportSourceDevice;

  /// No description provided for @exportEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no sessions to export yet.'**
  String get exportEmpty;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the file. Please try again.'**
  String get exportFailed;

  /// No description provided for @exportShareSubject.
  ///
  /// In en, this message translates to:
  /// **'My practice'**
  String get exportShareSubject;

  /// No description provided for @timerNoteConflict.
  ///
  /// In en, this message translates to:
  /// **'You already saved another note for this session. Your text is still here so you can copy it.'**
  String get timerNoteConflict;

  /// No description provided for @timerNoteUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t confirm your note. Try again.'**
  String get timerNoteUnconfirmed;

  /// No description provided for @shareStory.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get shareStory;

  /// No description provided for @shareSquare.
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get shareSquare;

  /// No description provided for @shareShowMeditationName.
  ///
  /// In en, this message translates to:
  /// **'Show meditation name'**
  String get shareShowMeditationName;

  /// No description provided for @shareUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The image could not be shared.'**
  String get shareUnavailable;

  /// No description provided for @shareQuoteMidnight.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get shareQuoteMidnight;

  /// No description provided for @shareQuoteIndigo.
  ///
  /// In en, this message translates to:
  /// **'Indigo'**
  String get shareQuoteIndigo;

  /// No description provided for @shareQuoteOcean.
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get shareQuoteOcean;

  /// No description provided for @shareQuoteForest.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get shareQuoteForest;

  /// No description provided for @shareQuoteSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get shareQuoteSunset;

  /// No description provided for @shareQuoteRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get shareQuoteRose;

  /// No description provided for @shareQuoteCream.
  ///
  /// In en, this message translates to:
  /// **'Cream'**
  String get shareQuoteCream;

  /// No description provided for @shareQuoteSlate.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get shareQuoteSlate;

  /// No description provided for @shareQuoteBackground.
  ///
  /// In en, this message translates to:
  /// **'{palette} background'**
  String shareQuoteBackground(String palette);

  /// No description provided for @shareQuoteAttribution.
  ///
  /// In en, this message translates to:
  /// **'— {author}'**
  String shareQuoteAttribution(String author);

  /// No description provided for @shareBrand.
  ///
  /// In en, this message translates to:
  /// **'Intronauts'**
  String get shareBrand;

  /// No description provided for @milestoneNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get milestoneNotNow;

  /// No description provided for @milestoneStreak.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{You’ve practiced 1 day in a row!} other{You’ve practiced {days} days in a row!}}'**
  String milestoneStreak(int days);

  /// No description provided for @milestoneSessions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 practice session!} other{{count} practice sessions!}}'**
  String milestoneSessions(int count);

  /// No description provided for @milestoneJourney.
  ///
  /// In en, this message translates to:
  /// **'You finished “{journey}”'**
  String milestoneJourney(String journey);

  /// No description provided for @shareMeditatedMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{You meditated for 1 minute} other{You meditated for {minutes} minutes}}'**
  String shareMeditatedMinutes(int minutes);

  /// No description provided for @shareStatsTotals.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute} other{{minutes} minutes}} · {sessions, plural, =1{1 session} other{{sessions} sessions}} · {days, plural, =1{1 day in a row} other{{days} days in a row}}'**
  String shareStatsTotals(int minutes, int sessions, int days);

  /// No description provided for @shareRecapYear.
  ///
  /// In en, this message translates to:
  /// **'Your year in Intronauts {year}'**
  String shareRecapYear(int year);

  /// No description provided for @shareApproximateMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} approx.'**
  String shareApproximateMinutes(int minutes);

  /// No description provided for @shareRecapMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{You meditated for 1 minute this year} other{You meditated for {minutes} minutes this year}}'**
  String shareRecapMinutes(int minutes);

  /// No description provided for @shareRecapSessions.
  ///
  /// In en, this message translates to:
  /// **'{sessions, plural, =1{1 session} other{{sessions} sessions}}'**
  String shareRecapSessions(int sessions);

  /// No description provided for @shareRecapActiveDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{You practiced 1 day} other{You practiced {days} days}}'**
  String shareRecapActiveDays(int days);

  /// No description provided for @shareRecapLongestStreak.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Your longest streak: 1 day} other{Your longest streak: {days} days}}'**
  String shareRecapLongestStreak(int days);

  /// No description provided for @recapTitle.
  ///
  /// In en, this message translates to:
  /// **'Your year in Intronauts {year}'**
  String recapTitle(int year);

  /// No description provided for @recapStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your year {year}'**
  String recapStatsTitle(int year);

  /// No description provided for @recapHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get recapHide;

  /// No description provided for @recapMinutes.
  ///
  /// In en, this message translates to:
  /// **'You meditated {minutes, plural, =1{1 minute} other{{minutes} minutes}} this year'**
  String recapMinutes(int minutes);

  /// No description provided for @recapApproxMinutes.
  ///
  /// In en, this message translates to:
  /// **'You meditated {minutes, plural, =1{1 (approx.) minute} other{{minutes} (approx.) minutes}} this year'**
  String recapApproxMinutes(int minutes);

  /// No description provided for @recapActiveDays.
  ///
  /// In en, this message translates to:
  /// **'You practiced {days, plural, =1{1 day} other{{days} days}}'**
  String recapActiveDays(int days);

  /// No description provided for @recapLongestStreak.
  ///
  /// In en, this message translates to:
  /// **'Your longest streak: {days, plural, =1{1 day} other{{days} days}}'**
  String recapLongestStreak(int days);

  /// No description provided for @recapSessions.
  ///
  /// In en, this message translates to:
  /// **'{sessions, plural, =1{1 practice session} other{{sessions} practice sessions}}'**
  String recapSessions(int sessions);

  /// No description provided for @recapFavorite.
  ///
  /// In en, this message translates to:
  /// **'Your favorite meditation'**
  String get recapFavorite;

  /// No description provided for @recapActiveMonth.
  ///
  /// In en, this message translates to:
  /// **'Your most active month'**
  String get recapActiveMonth;

  /// No description provided for @recapProportions.
  ///
  /// In en, this message translates to:
  /// **'Guided {guided}% · Timer {timer}% · Other {other}%'**
  String recapProportions(int guided, int timer, int other);

  /// No description provided for @recapProgress.
  ///
  /// In en, this message translates to:
  /// **'Slide {slide} of {total}'**
  String recapProgress(int slide, int total);

  /// No description provided for @recapPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get recapPrevious;

  /// No description provided for @communitySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get communitySectionTitle;

  /// No description provided for @communityCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Teachings calendar'**
  String get communityCalendarTitle;

  /// No description provided for @communityCalendarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Events from every sangha'**
  String get communityCalendarSubtitle;

  /// No description provided for @communityNewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get communityNewsTitle;

  /// No description provided for @communityNewsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'News for the community'**
  String get communityNewsSubtitle;

  /// No description provided for @communityTextsTitle.
  ///
  /// In en, this message translates to:
  /// **'Texts and prayers'**
  String get communityTextsTitle;

  /// No description provided for @communityTextsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read, practice and print'**
  String get communityTextsSubtitle;

  /// No description provided for @communityDonate.
  ///
  /// In en, this message translates to:
  /// **'Donate'**
  String get communityDonate;

  /// No description provided for @communityDonateThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you for your donation.'**
  String get communityDonateThanks;

  /// No description provided for @communityFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get communityFilterAll;

  /// No description provided for @communityGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get communityGeneral;

  /// No description provided for @communityCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get communityCancelled;

  /// No description provided for @communityJoinOnline.
  ///
  /// In en, this message translates to:
  /// **'Join online'**
  String get communityJoinOnline;

  /// No description provided for @communityUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming events'**
  String get communityUpcoming;

  /// No description provided for @communityNoEventsDay.
  ///
  /// In en, this message translates to:
  /// **'No events on this day.'**
  String get communityNoEventsDay;

  /// No description provided for @communityNoUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No upcoming events.'**
  String get communityNoUpcoming;

  /// No description provided for @communityNoNews.
  ///
  /// In en, this message translates to:
  /// **'No announcements yet.'**
  String get communityNoNews;

  /// No description provided for @communityLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get communityLoadMore;

  /// No description provided for @communityLoadMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load more. Tap to try again.'**
  String get communityLoadMoreFailed;

  /// No description provided for @communityNoTexts.
  ///
  /// In en, this message translates to:
  /// **'No texts yet.'**
  String get communityNoTexts;

  /// No description provided for @communityShowTibetan.
  ///
  /// In en, this message translates to:
  /// **'Tibetan'**
  String get communityShowTibetan;

  /// No description provided for @communityShowPhonetics.
  ///
  /// In en, this message translates to:
  /// **'Phonetics'**
  String get communityShowPhonetics;

  /// No description provided for @communityShowTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get communityShowTranslation;

  /// No description provided for @communityGuidedPractices.
  ///
  /// In en, this message translates to:
  /// **'Guided practices'**
  String get communityGuidedPractices;

  /// No description provided for @communityPrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get communityPrint;

  /// No description provided for @communityPrintHint.
  ///
  /// In en, this message translates to:
  /// **'It opens in your browser so you can print it or save it as a PDF.'**
  String get communityPrintHint;

  /// No description provided for @communityIncludePhonetics.
  ///
  /// In en, this message translates to:
  /// **'Include phonetics'**
  String get communityIncludePhonetics;

  /// No description provided for @communityIncludeTibetan.
  ///
  /// In en, this message translates to:
  /// **'Include Tibetan'**
  String get communityIncludeTibetan;

  /// No description provided for @communityIncludeTranslation.
  ///
  /// In en, this message translates to:
  /// **'Include translation'**
  String get communityIncludeTranslation;

  /// No description provided for @communityPrintOpen.
  ///
  /// In en, this message translates to:
  /// **'Open to print'**
  String get communityPrintOpen;

  /// No description provided for @communityPrintError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t prepare the printable version. Try again.'**
  String get communityPrintError;

  /// No description provided for @communityLinkError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the link.'**
  String get communityLinkError;

  /// No description provided for @communityNewsExpired.
  ///
  /// In en, this message translates to:
  /// **'This announcement has expired.'**
  String get communityNewsExpired;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get socialEntryTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Wall, groups, questions and more'**
  String get socialEntrySubtitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'There is something new'**
  String get socialEntryNews;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get socialHubTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Wall'**
  String get socialWallTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'What the community shares'**
  String get socialWallSubtitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get socialGroupsTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Course and sangha chats'**
  String get socialGroupsSubtitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Meditate together'**
  String get socialSessionsTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Sessions at the same time as the community'**
  String get socialSessionsSubtitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get socialQuestionsTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Ask and the team answers'**
  String get socialQuestionsSubtitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Intentions and dedications'**
  String get socialIntentionsTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Accompany others in their practice'**
  String get socialIntentionsSubtitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'My community profile'**
  String get socialProfileTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Choose your name to take part'**
  String get socialProfileSubtitleUnregistered;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'This section will be available soon.'**
  String get socialComingSoon;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Your name in the community'**
  String get socialNameSetupTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'To read and write in the community, sign up once.'**
  String get socialNameSetupIntro;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get socialNameLabel;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Your name will be shown to other members. Use your real name.'**
  String get socialNameNotice;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Entry code'**
  String get socialEntryCodeLabel;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Your community team gives it to you'**
  String get socialEntryCodeHint;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Community rules'**
  String get socialRulesTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'I accept the rules'**
  String get socialAcceptRules;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Join the community'**
  String get socialRegister;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Change my name'**
  String get socialRenameTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Save name'**
  String get socialRenameSave;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You can change your name once every 30 days.'**
  String get socialRenameNotice;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Use between 2 and 60 characters.'**
  String get socialNameProblemLength;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Use only letters, spaces, periods, apostrophes and hyphens.'**
  String get socialNameProblemCharacters;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Write your first name and at least one last name.'**
  String get socialNameProblemWords;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You can\'t write in the community for now.'**
  String get socialErrorMuted;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You can no longer take part in this community.'**
  String get socialErrorBanned;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You are not part of this group.'**
  String get socialErrorNotGroupMember;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to do this.'**
  String get socialErrorNotAllowed;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You can\'t report what you wrote.'**
  String get socialErrorOwnContent;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'This is no longer available.'**
  String get socialErrorNotFound;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'This post is no longer available.'**
  String get socialErrorPostGone;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'First choose your community name.'**
  String get socialErrorNameRequired;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'To continue, accept the rules.'**
  String get socialErrorRulesRequired;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Your name was locked by moderation. Write to the team.'**
  String get socialErrorNameLocked;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You can change your name once every 30 days.'**
  String get socialErrorNameChangeTooSoon;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'This is already closed.'**
  String get socialErrorClosed;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'That name is not valid. Write your first and last name with letters.'**
  String get socialErrorNameInvalid;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'That name is not allowed. Use your real name.'**
  String get socialErrorNameNotAllowed;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'The code is not correct.'**
  String get socialErrorInvalidCode;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Your text has words this community does not allow.'**
  String get socialErrorBlockedWord;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You tried many times in a row. Wait a little.'**
  String get socialErrorRateLimited;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You tried many times in a row. Try again in {count, plural, =1{1 minute} other{{count} minutes}}.'**
  String socialErrorRateLimitedMinutes(int count);

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get socialErrorGeneric;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load.'**
  String get socialLoadError;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get socialTryAgain;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get socialLoadMore;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load more. Tap to retry.'**
  String get socialLoadMoreFailed;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'No posts yet. Share something with the community.'**
  String get socialWallEmpty;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'New post'**
  String get socialComposePostTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'What would you like to share with the community?'**
  String get socialComposePostHint;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get socialPublish;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Thanks'**
  String get socialThanks;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No thanks yet} =1{1 person said thanks} other{{count} people said thanks}}'**
  String socialThanksCount(int count);

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No comments} =1{1 comment} other{{count} comments}}'**
  String socialCommentsCount(int count);

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get socialPostTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get socialCommentsTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Write a comment'**
  String get socialCommentHint;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get socialSend;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'No comments yet.'**
  String get socialNoComments;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get socialStaffBadge;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Verified name'**
  String get socialVerifiedBadge;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get socialMenuTooltip;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get socialReport;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Block this person'**
  String get socialBlock;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get socialDelete;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Delete?'**
  String get socialDeleteConfirmTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'It will be deleted forever.'**
  String get socialDeleteConfirmBody;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get socialCancel;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Deleted.'**
  String get socialDeleted;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Block {name}?'**
  String socialBlockConfirmTitle(String name);

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You will stop seeing their posts, comments, intentions and named questions. Their chat messages will be hidden. We won\'t tell them.'**
  String get socialBlockConfirmBody;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get socialBlockConfirm;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You blocked {name}.'**
  String socialBlocked(String name);

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get socialUnblock;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You unblocked {name}.'**
  String socialUnblocked(String name);

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get socialReportTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'What is wrong with this? The moderation team will review it.'**
  String get socialReportIntro;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Spam or advertising'**
  String get socialReportReasonSpam;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Offensive or abusive'**
  String get socialReportReasonAbuse;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Pretends to be someone else'**
  String get socialReportReasonImpersonation;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Personal or sensitive information'**
  String get socialReportReasonSensitive;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get socialReportReasonOther;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Add a detail (optional)'**
  String get socialReportNoteHint;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get socialReportSend;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Thank you. The moderation team will review it.'**
  String get socialReported;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send.'**
  String get socialPendingNotSent;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'It can no longer be retried. Copy your text if you want to write it again.'**
  String get socialPendingExpired;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get socialRetry;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get socialDiscard;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get socialCopyText;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Text copied.'**
  String get socialCopied;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send. It was saved so you can retry.'**
  String get socialSentPending;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You had already deleted that.'**
  String get socialReplayDeleted;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Intentions'**
  String get socialIntentionsTab;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Dedications'**
  String get socialDedicationsTab;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'My intentions'**
  String get socialMyIntentions;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'No intentions yet.'**
  String get socialIntentionsEmpty;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'No dedications yet.'**
  String get socialDedicationsEmpty;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You haven\'t shared any yet.'**
  String get socialMyIntentionsEmpty;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'New intention or dedication'**
  String get socialComposeIntentionTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Intention'**
  String get socialKindIntention;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Dedication'**
  String get socialKindDedication;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Write your intention or dedication'**
  String get socialIntentionHint;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Post without my name'**
  String get socialPublishAnonymously;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'The moderation team can see who wrote it.'**
  String get socialAnonymousNote;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'No name'**
  String get socialAnonymousAuthor;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Accompany'**
  String get socialAccompany;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Accompanying'**
  String get socialAccompanying;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nobody accompanies yet} =1{1 person accompanies} other{{count} people accompany}}'**
  String socialAccompanyCount(int count);

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get socialQuestionsAnsweredTab;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'My questions'**
  String get socialQuestionsMineTab;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'No answered questions yet.'**
  String get socialQuestionsEmpty;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You haven\'t asked anything yet.'**
  String get socialMyQuestionsEmpty;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Ask a question'**
  String get socialAskQuestion;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'New question'**
  String get socialAskQuestionTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Write your question for the team'**
  String get socialQuestionHint;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Write at least 10 characters.'**
  String get socialQuestionMinLength;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Send question'**
  String get socialAsk;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'If the team answers it:'**
  String get socialShareModeTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Publish it without my name'**
  String get socialSharePublicAnonymous;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'The team may choose to publish your question and its answer, without your name. Only the answering team can see who wrote it.'**
  String get socialSharePublicAnonymousHelp;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Publish it with my name'**
  String get socialSharePublicNamed;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'The team may choose to publish your question and its answer, with your name.'**
  String get socialSharePublicNamedHelp;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Only for me'**
  String get socialSharePrivate;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Only you and the answering team will see it. It is never published.'**
  String get socialSharePrivateHelp;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Until the team answers it, only you and the answering team can see it.'**
  String get socialQuestionPrivacyNote;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get socialQuestionPending;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get socialQuestionAnswered;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Not answered'**
  String get socialQuestionDeclined;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get socialQuestionPublished;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get socialAnswerLabel;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Note from the team'**
  String get socialDeclineNoteLabel;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Your member code: {code}'**
  String socialMemberCode(String code);

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Only you and the team see it. It helps them identify you.'**
  String get socialMemberCodeHelp;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Name verified by the team'**
  String get socialVerified;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You can change your name from {date}.'**
  String socialCanChangeNameOn(String date);

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Blocked people'**
  String get socialBlockedPeople;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You haven\'t blocked anyone.'**
  String get socialNoBlockedPeople;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Leave the community'**
  String get socialLeave;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Leave the community?'**
  String get socialLeaveConfirmTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Everything you wrote will be deleted: posts, comments, intentions and questions. Your chat messages will show as deleted. This cannot be undone.'**
  String get socialLeaveConfirmBody;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Leave and delete'**
  String get socialLeaveConfirm;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You left the community.'**
  String get socialLeft;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Because of moderation, you can\'t write until {date}. You can still read.'**
  String socialMutedBanner(String date);

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'Because of moderation, you can\'t write for now. You can still read.'**
  String get socialMutedBannerNoDate;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'You can\'t take part in this community.'**
  String get socialBannedTitle;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'The moderation team closed your access. If you think this is a mistake, write to the team.'**
  String get socialBannedBody;

  /// Comunidad social
  ///
  /// In en, this message translates to:
  /// **'The moderation team can read group chats.'**
  String get socialChatsVisibleNotice;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'No sessions scheduled.'**
  String get socialLiveSessionsEmpty;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Sit at the same time as the community. When the session starts, your timer opens by itself.'**
  String get socialLiveSessionsIntro;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person waiting} other{{count} people waiting}}'**
  String socialLiveSessionWaiting(int count);

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person meditating} other{{count} people meditating}}'**
  String socialLiveSessionSitting(int count);

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person meditated} other{{count} people meditated together}}'**
  String socialLiveSessionMeditated(int count);

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Starts in {time}'**
  String socialLiveSessionStartsIn(String time);

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'The session started {minutes} min ago'**
  String socialLiveSessionStartedAgo(int minutes);

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'The session just started'**
  String get socialLiveSessionJustStarted;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Join now'**
  String get socialLiveSessionJoinNow;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'The session was cancelled'**
  String get socialLiveSessionCancelled;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'The session already ended.'**
  String get socialLiveSessionEnded;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'The session is about to end.'**
  String get socialLiveSessionEnding;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'The room opens 15 minutes before the start.'**
  String get socialLiveSessionNotOpen;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String socialLiveSessionMinutes(int minutes);

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get socialLiveSessionPhaseLive;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Room open'**
  String get socialLiveSessionPhaseLobby;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Preparing the session…'**
  String get socialLiveSessionPreparing;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Stay on this screen. Your timer opens by itself and everyone starts at the same time.'**
  String get socialLiveSessionLobbyHint;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start the session. Try again.'**
  String get socialLiveSessionStartFailed;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'No connection. Retrying…'**
  String get socialLiveSessionConnectionLost;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get socialLiveSessionBack;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'There are no groups yet.'**
  String get socialLiveGroupsEmpty;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'My groups'**
  String get socialLiveGroupMine;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Other groups'**
  String get socialLiveGroupOthers;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get socialLiveGroupJoin;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'You joined the group.'**
  String get socialLiveGroupJoined;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get socialLiveGroupLeave;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Leave the group?'**
  String get socialLiveGroupLeaveConfirmTitle;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'You will stop seeing this chat. The messages you wrote stay in the group.'**
  String get socialLiveGroupLeaveConfirmBody;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get socialLiveGroupLeaveConfirm;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'You left the group.'**
  String get socialLiveGroupLeft;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Group code'**
  String get socialLiveGroupCodeTitle;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'This group asks for a code. Type the one the team gave you.'**
  String get socialLiveGroupCodeBody;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get socialLiveGroupCodeHint;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'With code'**
  String get socialLiveGroupNeedsCode;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get socialLiveGroupKindCourse;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Sangha'**
  String get socialLiveGroupKindSangha;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person} other{{count} people}}'**
  String socialLiveGroupMembers(int count);

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unread message} other{{count} unread messages}}'**
  String socialLiveGroupUnread(int count);

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Write the first one.'**
  String get socialLiveChatEmpty;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Write a message'**
  String get socialLiveChatHint;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get socialLiveChatSend;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get socialLiveChatSending;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Message removed by moderation.'**
  String get socialLiveChatRemoved;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Message deleted.'**
  String get socialLiveChatDeleted;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Message from a person you blocked.'**
  String get socialLiveChatBlocked;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'See earlier messages'**
  String get socialLiveChatLoadOlder;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load earlier messages. Tap to retry.'**
  String get socialLiveChatLoadOlderFailed;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'No connection. Retrying…'**
  String get socialLiveChatReconnecting;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the chat. Retrying…'**
  String get socialLiveChatLoadFailed;

  /// Comunidad en vivo
  ///
  /// In en, this message translates to:
  /// **'Message options'**
  String get socialLiveChatMessageActions;

  /// Ajustes > Diseño de Inicio: instrucción para reordenar
  ///
  /// In en, this message translates to:
  /// **'Tap and hold to drag items into your preferred order'**
  String get homeLayoutReorderHint;

  /// No description provided for @announcementUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This announcement is no longer available.'**
  String get announcementUnavailable;

  /// No description provided for @announcementOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the announcement. Check your connection and try again.'**
  String get announcementOpenFailed;

  /// 5th navigation tab label
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreTab;

  /// No description provided for @moreTabTitle.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreTabTitle;

  /// No description provided for @moreSectionPractice.
  ///
  /// In en, this message translates to:
  /// **'Practice & Community'**
  String get moreSectionPractice;

  /// No description provided for @moreSectionAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get moreSectionAccount;

  /// No description provided for @moreSectionSupport.
  ///
  /// In en, this message translates to:
  /// **'Support & Legal'**
  String get moreSectionSupport;

  /// No description provided for @moreSadhanasTitle.
  ///
  /// In en, this message translates to:
  /// **'Sadhanas & texts'**
  String get moreSadhanasTitle;

  /// No description provided for @moreSadhanasSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Study texts and prayers'**
  String get moreSadhanasSubtitle;

  /// No description provided for @moreSanghasTitle.
  ///
  /// In en, this message translates to:
  /// **'Sanghas & community'**
  String get moreSanghasTitle;

  /// No description provided for @moreSanghasSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Groups, sessions and spaces'**
  String get moreSanghasSubtitle;

  /// No description provided for @moreEmailLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Link email / Recover account'**
  String get moreEmailLinkTitle;

  /// No description provided for @moreEmailLinkSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep your practice synced across devices'**
  String get moreEmailLinkSubtitle;

  /// No description provided for @moreEmailLinkedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Linked: {email}'**
  String moreEmailLinkedSubtitle(String email);

  /// No description provided for @moreVoluntarySupportTitle.
  ///
  /// In en, this message translates to:
  /// **'Voluntary donations'**
  String get moreVoluntarySupportTitle;

  /// No description provided for @moreVoluntarySupportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Voluntary support for the organization'**
  String get moreVoluntarySupportSubtitle;

  /// No description provided for @moreHelpContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & contact'**
  String get moreHelpContactTitle;

  /// No description provided for @moreHelpContactSubtitle.
  ///
  /// In en, this message translates to:
  /// **'General support and contact channels'**
  String get moreHelpContactSubtitle;

  /// No description provided for @morePrivacyTermsTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & terms'**
  String get morePrivacyTermsTitle;

  /// No description provided for @morePrivacyTermsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy notice and terms of use'**
  String get morePrivacyTermsSubtitle;

  /// No description provided for @moreSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Preferences, reminders and device options'**
  String get moreSettingsSubtitle;

  /// No description provided for @pausedMembershipTitle.
  ///
  /// In en, this message translates to:
  /// **'Student access paused'**
  String get pausedMembershipTitle;

  /// No description provided for @pausedMembershipBody.
  ///
  /// In en, this message translates to:
  /// **'Your student access is paused. Contact your sangha coordination team to review your status.'**
  String get pausedMembershipBody;

  /// No description provided for @pausedMembershipContactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sangha coordination'**
  String get pausedMembershipContactsTitle;

  /// No description provided for @pausedMembershipPublicToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Open tools still available'**
  String get pausedMembershipPublicToolsTitle;

  /// No description provided for @pausedMembershipOpenTimer.
  ///
  /// In en, this message translates to:
  /// **'Meditation timer'**
  String get pausedMembershipOpenTimer;

  /// No description provided for @pausedMembershipOpenCalendar.
  ///
  /// In en, this message translates to:
  /// **'Public teachings calendar'**
  String get pausedMembershipOpenCalendar;

  /// No description provided for @pausedMembershipOpenSadhanas.
  ///
  /// In en, this message translates to:
  /// **'Sadhanas & texts'**
  String get pausedMembershipOpenSadhanas;

  /// No description provided for @pausedMembershipContactCoordinator.
  ///
  /// In en, this message translates to:
  /// **'Coordinator'**
  String get pausedMembershipContactCoordinator;

  /// No description provided for @emailLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Link email or recover account'**
  String get emailLinkTitle;

  /// No description provided for @emailLinkIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address. We will send you a one-time code to link this device or recover your existing account.'**
  String get emailLinkIntro;

  /// No description provided for @emailLinkEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get emailLinkEmailLabel;

  /// No description provided for @emailLinkEmailHint.
  ///
  /// In en, this message translates to:
  /// **'name@example.com'**
  String get emailLinkEmailHint;

  /// No description provided for @emailLinkSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get emailLinkSendCode;

  /// No description provided for @emailLinkCodeSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a verification code to {email}.'**
  String emailLinkCodeSent(String email);

  /// No description provided for @emailLinkCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get emailLinkCodeLabel;

  /// No description provided for @emailLinkCodeHint.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get emailLinkCodeHint;

  /// No description provided for @emailLinkConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm code'**
  String get emailLinkConfirm;

  /// No description provided for @emailLinkChangeEmail.
  ///
  /// In en, this message translates to:
  /// **'Use another email'**
  String get emailLinkChangeEmail;

  /// No description provided for @emailLinkSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your email is now linked.'**
  String get emailLinkSuccess;

  /// No description provided for @emailLinkSuccessRecovered.
  ///
  /// In en, this message translates to:
  /// **'Account recovered. Syncing your latest state…'**
  String get emailLinkSuccessRecovered;

  /// No description provided for @emailLinkErrorInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get emailLinkErrorInvalidEmail;

  /// No description provided for @emailLinkErrorInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'The code is not valid or has expired.'**
  String get emailLinkErrorInvalidCode;

  /// No description provided for @emailLinkErrorMergeBlocked.
  ///
  /// In en, this message translates to:
  /// **'This device already has active content or history that cannot be merged automatically. Contact support for help.'**
  String get emailLinkErrorMergeBlocked;

  /// No description provided for @emailLinkErrorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a few minutes and try again.'**
  String get emailLinkErrorRateLimited;

  /// No description provided for @emailLinkErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t complete this step. Check your connection and try again.'**
  String get emailLinkErrorGeneric;

  /// No description provided for @casaTibetOnboardingWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Casa Tíbet'**
  String get casaTibetOnboardingWelcomeTitle;

  /// No description provided for @casaTibetOnboardingWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'A calm space to accompany your daily meditation practice, studies, and sangha community.'**
  String get casaTibetOnboardingWelcomeBody;

  /// No description provided for @casaTibetOnboardingToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Open tools for your practice'**
  String get casaTibetOnboardingToolsTitle;

  /// No description provided for @casaTibetOnboardingToolsBody.
  ///
  /// In en, this message translates to:
  /// **'Everything you need to sit and study is ready from day one.'**
  String get casaTibetOnboardingToolsBody;

  /// No description provided for @casaTibetOnboardingToolTimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Contemplative timer'**
  String get casaTibetOnboardingToolTimerTitle;

  /// No description provided for @casaTibetOnboardingToolTimerDesc.
  ///
  /// In en, this message translates to:
  /// **'Bell intervals, preparation and mantra counter.'**
  String get casaTibetOnboardingToolTimerDesc;

  /// No description provided for @casaTibetOnboardingToolCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Public teachings calendar'**
  String get casaTibetOnboardingToolCalendarTitle;

  /// No description provided for @casaTibetOnboardingToolCalendarDesc.
  ///
  /// In en, this message translates to:
  /// **'Follow upcoming classes, talks and community events.'**
  String get casaTibetOnboardingToolCalendarDesc;

  /// No description provided for @casaTibetOnboardingToolSadhanasTitle.
  ///
  /// In en, this message translates to:
  /// **'Sadhanas & study texts'**
  String get casaTibetOnboardingToolSadhanasTitle;

  /// No description provided for @casaTibetOnboardingToolSadhanasDesc.
  ///
  /// In en, this message translates to:
  /// **'Read practice texts calmly with adjustable typography.'**
  String get casaTibetOnboardingToolSadhanasDesc;

  /// No description provided for @casaTibetOnboardingRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Optional practice reminders'**
  String get casaTibetOnboardingRemindersTitle;

  /// No description provided for @casaTibetOnboardingRemindersBody.
  ///
  /// In en, this message translates to:
  /// **'If you wish, we can send a gentle reminder for your daily practice. You can change or turn it off anytime in Settings.'**
  String get casaTibetOnboardingRemindersBody;

  /// No description provided for @casaTibetOnboardingEnableReminders.
  ///
  /// In en, this message translates to:
  /// **'Enable reminders'**
  String get casaTibetOnboardingEnableReminders;

  /// No description provided for @casaTibetOnboardingSkipReminders.
  ///
  /// In en, this message translates to:
  /// **'Not now, get started'**
  String get casaTibetOnboardingSkipReminders;

  /// No description provided for @casaTibetOnboardingContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get casaTibetOnboardingContinue;

  /// No description provided for @policyViewerTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & terms'**
  String get policyViewerTitle;

  /// No description provided for @policyTabPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get policyTabPrivacy;

  /// No description provided for @policyTabTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get policyTabTerms;

  /// No description provided for @policyOfflineNotice.
  ///
  /// In en, this message translates to:
  /// **'Showing local summary because the latest published document could not be loaded.'**
  String get policyOfflineNotice;

  /// No description provided for @policyFallbackPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy notice'**
  String get policyFallbackPrivacyTitle;

  /// No description provided for @policyFallbackPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Your meditation logs, journals and account preferences are treated as sensitive personal data and belong exclusively to this installation. You may request account deletion at any time from Settings or the public web deletion page.'**
  String get policyFallbackPrivacyBody;

  /// No description provided for @policyFallbackTermsTitle.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get policyFallbackTermsTitle;

  /// No description provided for @policyFallbackTermsBody.
  ///
  /// In en, this message translates to:
  /// **'This application accompanies personal contemplation and community study. Open tools are provided without obligation, and community spaces follow shared norms of respect and confidentiality.'**
  String get policyFallbackTermsBody;

  /// No description provided for @policyRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get policyRetry;

  /// No description provided for @policyVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String policyVersionLabel(int version);

  /// No description provided for @helpContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & contact'**
  String get helpContactTitle;

  /// No description provided for @helpContactIntro.
  ///
  /// In en, this message translates to:
  /// **'If you have questions about the app, your account or your sangha, write to our support team.'**
  String get helpContactIntro;

  /// No description provided for @helpContactEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'General support'**
  String get helpContactEmailLabel;

  /// No description provided for @helpContactSendEmail.
  ///
  /// In en, this message translates to:
  /// **'Write by email'**
  String get helpContactSendEmail;

  /// No description provided for @helpContactAccountSection.
  ///
  /// In en, this message translates to:
  /// **'Account & privacy'**
  String get helpContactAccountSection;

  /// No description provided for @helpContactVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get helpContactVersionLabel;

  /// No description provided for @contextualDonationTitle.
  ///
  /// In en, this message translates to:
  /// **'Voluntary support'**
  String get contextualDonationTitle;

  /// No description provided for @contextualDonationHeading.
  ///
  /// In en, this message translates to:
  /// **'Generosity (dana)'**
  String get contextualDonationHeading;

  /// No description provided for @contextualDonationBody.
  ///
  /// In en, this message translates to:
  /// **'If you wish to sustain the teachings, activities and community work of {brandName}, you can make a completely voluntary donation on our external site.'**
  String contextualDonationBody(String brandName);

  /// No description provided for @contextualDonationNote.
  ///
  /// In en, this message translates to:
  /// **'Every contribution is a free expression of generosity toward the organization.'**
  String get contextualDonationNote;

  /// No description provided for @contextualDonationOpenButton.
  ///
  /// In en, this message translates to:
  /// **'Open voluntary support page'**
  String get contextualDonationOpenButton;

  /// No description provided for @contextualDonationNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'No external support page is configured right now.'**
  String get contextualDonationNotConfigured;

  /// No description provided for @webDeletionCodeMenuTitle.
  ///
  /// In en, this message translates to:
  /// **'Web deletion code'**
  String get webDeletionCodeMenuTitle;

  /// No description provided for @generateWebDeletionCode.
  ///
  /// In en, this message translates to:
  /// **'Generate web deletion code'**
  String get generateWebDeletionCode;

  /// No description provided for @webDeletionCodeDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Web deletion code'**
  String get webDeletionCodeDialogTitle;

  /// No description provided for @webDeletionCodeDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Use this temporary code on our public account deletion page. It expires in {minutes} minutes.'**
  String webDeletionCodeDialogBody(int minutes);

  /// No description provided for @webDeletionCodeCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get webDeletionCodeCopy;

  /// No description provided for @webDeletionCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied to clipboard'**
  String get webDeletionCodeCopied;

  /// No description provided for @webDeletionCodeFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t generate a code right now. Check your connection and try again.'**
  String get webDeletionCodeFailed;

  /// No description provided for @modularCustomizeParts.
  ///
  /// In en, this message translates to:
  /// **'Customize parts'**
  String get modularCustomizeParts;

  /// No description provided for @modularSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Customize parts'**
  String get modularSheetTitle;

  /// No description provided for @modularPresetFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get modularPresetFull;

  /// No description provided for @modularPresetPracticeOnly.
  ///
  /// In en, this message translates to:
  /// **'Practice only'**
  String get modularPresetPracticeOnly;

  /// No description provided for @modularSavePreset.
  ///
  /// In en, this message translates to:
  /// **'Save setup'**
  String get modularSavePreset;

  /// No description provided for @modularPresetNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name for this setup'**
  String get modularPresetNameHint;

  /// No description provided for @modularPresetSaved.
  ///
  /// In en, this message translates to:
  /// **'Setup saved'**
  String get modularPresetSaved;

  /// No description provided for @modularVariantFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get modularVariantFull;

  /// No description provided for @modularVariantShort.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get modularVariantShort;

  /// No description provided for @modularVariantSilence.
  ///
  /// In en, this message translates to:
  /// **'Silence'**
  String get modularVariantSilence;

  /// No description provided for @modularVariantSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get modularVariantSkip;

  /// No description provided for @modularGroupPreliminaries.
  ///
  /// In en, this message translates to:
  /// **'Preliminaries'**
  String get modularGroupPreliminaries;

  /// No description provided for @modularGroupPractice.
  ///
  /// In en, this message translates to:
  /// **'Main practice'**
  String get modularGroupPractice;

  /// No description provided for @modularGroupDedication.
  ///
  /// In en, this message translates to:
  /// **'Dedication'**
  String get modularGroupDedication;

  /// No description provided for @modularGroupOther.
  ///
  /// In en, this message translates to:
  /// **'Practice blocks'**
  String get modularGroupOther;

  /// No description provided for @modularEntitlementNotice.
  ///
  /// In en, this message translates to:
  /// **'Customizing parts and pauses requires an active membership. You can still start the full meditation as recommended.'**
  String get modularEntitlementNotice;

  /// No description provided for @modularRememberLastChoice.
  ///
  /// In en, this message translates to:
  /// **'Remember my last choice'**
  String get modularRememberLastChoice;

  /// No description provided for @bardoTitle.
  ///
  /// In en, this message translates to:
  /// **'Bardo prayers'**
  String get bardoTitle;

  /// No description provided for @bardoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Dedicated merit for loved ones and animals in transition'**
  String get bardoSubtitle;

  /// No description provided for @bardoEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no active Bardo prayers right now.'**
  String get bardoEmpty;

  /// No description provided for @bardoAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add prayer'**
  String get bardoAddButton;

  /// No description provided for @bardoCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New Bardo prayer'**
  String get bardoCreateTitle;

  /// No description provided for @bardoSubjectPerson.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get bardoSubjectPerson;

  /// No description provided for @bardoSubjectPet.
  ///
  /// In en, this message translates to:
  /// **'Animal / Pet'**
  String get bardoSubjectPet;

  /// No description provided for @bardoNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get bardoNameLabel;

  /// No description provided for @bardoRelationLabel.
  ///
  /// In en, this message translates to:
  /// **'Relation or note (optional)'**
  String get bardoRelationLabel;

  /// No description provided for @bardoDeathDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date of passing'**
  String get bardoDeathDateLabel;

  /// No description provided for @bardoDeathTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time of passing (optional)'**
  String get bardoDeathTimeLabel;

  /// No description provided for @bardoSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Publish prayer'**
  String get bardoSaveButton;

  /// No description provided for @bardoErrorFutureDate.
  ///
  /// In en, this message translates to:
  /// **'Date and time cannot be in the future.'**
  String get bardoErrorFutureDate;

  /// No description provided for @bardoErrorInvalidTime.
  ///
  /// In en, this message translates to:
  /// **'That local time does not exist on the selected date.'**
  String get bardoErrorInvalidTime;

  /// No description provided for @bardoStageImmediate.
  ///
  /// In en, this message translates to:
  /// **'First 45 minutes'**
  String get bardoStageImmediate;

  /// No description provided for @bardoStageUnconscious.
  ///
  /// In en, this message translates to:
  /// **'Days 1 to 3 — Initial transition'**
  String get bardoStageUnconscious;

  /// No description provided for @bardoStageCycle.
  ///
  /// In en, this message translates to:
  /// **'Cycle {cycle} of 7 · Day {day} of 52'**
  String bardoStageCycle(int cycle, int day);

  /// No description provided for @bardoTransitionDayBadge.
  ///
  /// In en, this message translates to:
  /// **'Cycle transition day'**
  String get bardoTransitionDayBadge;

  /// No description provided for @bardoMeritCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No dedications yet} =1{1 meditation dedicated} other{{count} meditations dedicated}}'**
  String bardoMeritCount(int count);

  /// No description provided for @bardoDedicateButton.
  ///
  /// In en, this message translates to:
  /// **'Dedicate merit'**
  String get bardoDedicateButton;

  /// No description provided for @bardoDedicatedDone.
  ///
  /// In en, this message translates to:
  /// **'Merit dedicated'**
  String get bardoDedicatedDone;

  /// No description provided for @bardoEndScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Dedicate the merit of this practice'**
  String get bardoEndScreenTitle;

  /// No description provided for @bardoEndScreenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap once to dedicate your session to someone in the Bardo.'**
  String get bardoEndScreenSubtitle;

  /// No description provided for @moreJourneysTitle.
  ///
  /// In en, this message translates to:
  /// **'Guided journeys'**
  String get moreJourneysTitle;

  /// No description provided for @moreJourneysSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Step-by-step programs to deepen your practice'**
  String get moreJourneysSubtitle;

  /// No description provided for @moreJournalTitle.
  ///
  /// In en, this message translates to:
  /// **'Practice journal'**
  String get moreJournalTitle;

  /// No description provided for @moreJournalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Private meditation and dream notes'**
  String get moreJournalSubtitle;

  /// No description provided for @moreAttentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Attention check-in'**
  String get moreAttentionTitle;

  /// No description provided for @moreAttentionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture a brief moment of clarity and presence'**
  String get moreAttentionSubtitle;

  /// No description provided for @moreMembershipTitle.
  ///
  /// In en, this message translates to:
  /// **'Membership'**
  String get moreMembershipTitle;

  /// No description provided for @moreMembershipSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock modular meditations and the full library'**
  String get moreMembershipSubtitle;

  /// No description provided for @moreMembershipActiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Active membership'**
  String get moreMembershipActiveSubtitle;

  /// No description provided for @paywallTitle.
  ///
  /// In en, this message translates to:
  /// **'Intronauts Membership'**
  String get paywallTitle;

  /// No description provided for @paywallHeadline.
  ///
  /// In en, this message translates to:
  /// **'Deepen your practice at your own pace'**
  String get paywallHeadline;

  /// No description provided for @paywallSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock customizable modular meditations, guided journeys, and member recordings.'**
  String get paywallSubtitle;

  /// No description provided for @paywallBenefitModular.
  ///
  /// In en, this message translates to:
  /// **'Customize parts, silence pauses, and presets in modular meditations'**
  String get paywallBenefitModular;

  /// No description provided for @paywallBenefitJourneys.
  ///
  /// In en, this message translates to:
  /// **'Full access to guided journeys and member library'**
  String get paywallBenefitJourneys;

  /// No description provided for @paywallBenefitSync.
  ///
  /// In en, this message translates to:
  /// **'Keep your presets and progress synced across devices'**
  String get paywallBenefitSync;

  /// No description provided for @paywallActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Your membership is active'**
  String get paywallActiveTitle;

  /// No description provided for @paywallActiveBody.
  ///
  /// In en, this message translates to:
  /// **'Thank you for supporting this space. You have full access.'**
  String get paywallActiveBody;

  /// No description provided for @paywallCtaSubscribe.
  ///
  /// In en, this message translates to:
  /// **'Continue with this plan'**
  String get paywallCtaSubscribe;

  /// No description provided for @paywallRestoreButton.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get paywallRestoreButton;

  /// No description provided for @paywallRestoring.
  ///
  /// In en, this message translates to:
  /// **'Checking previous purchases...'**
  String get paywallRestoring;

  /// No description provided for @paywallRestoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Membership restored successfully.'**
  String get paywallRestoreSuccess;

  /// No description provided for @paywallRestoreNone.
  ///
  /// In en, this message translates to:
  /// **'No active purchases found to restore.'**
  String get paywallRestoreNone;

  /// No description provided for @paywallPurchaseSuccess.
  ///
  /// In en, this message translates to:
  /// **'Membership activated. Refreshing access...'**
  String get paywallPurchaseSuccess;

  /// No description provided for @paywallPurchaseCancelled.
  ///
  /// In en, this message translates to:
  /// **'Purchase cancelled.'**
  String get paywallPurchaseCancelled;

  /// No description provided for @paywallPurchasePending.
  ///
  /// In en, this message translates to:
  /// **'Your purchase is pending confirmation from the store.'**
  String get paywallPurchasePending;

  /// No description provided for @paywallPurchaseError.
  ///
  /// In en, this message translates to:
  /// **'We could not complete your purchase. Please try again.'**
  String get paywallPurchaseError;

  /// No description provided for @paywallNoPlans.
  ///
  /// In en, this message translates to:
  /// **'No subscription plans are available right now.'**
  String get paywallNoPlans;

  /// No description provided for @paywallSandboxNotice.
  ///
  /// In en, this message translates to:
  /// **'Sandbox preview mode: no real charge will be made.'**
  String get paywallSandboxNotice;

  /// No description provided for @paywallLegalNote.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions auto-renew unless cancelled in your store account settings.'**
  String get paywallLegalNote;

  /// No description provided for @paywallTermsLink.
  ///
  /// In en, this message translates to:
  /// **'Terms & privacy'**
  String get paywallTermsLink;

  /// No description provided for @journeysTitle.
  ///
  /// In en, this message translates to:
  /// **'Guided journeys'**
  String get journeysTitle;

  /// No description provided for @journeysEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No journeys available yet'**
  String get journeysEmptyTitle;

  /// No description provided for @journeysEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'When your organization publishes guided programs they will appear here.'**
  String get journeysEmptyBody;

  /// No description provided for @journeysEnrollButton.
  ///
  /// In en, this message translates to:
  /// **'Start journey'**
  String get journeysEnrollButton;

  /// No description provided for @journeysEnrolledBadge.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get journeysEnrolledBadge;

  /// No description provided for @journeysCompletedBadge.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get journeysCompletedBadge;

  /// No description provided for @journeysStepCompleteButton.
  ///
  /// In en, this message translates to:
  /// **'Mark step complete'**
  String get journeysStepCompleteButton;

  /// No description provided for @journeysStepCompletedLabel.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get journeysStepCompletedLabel;

  /// No description provided for @journeysOpenPracticeButton.
  ///
  /// In en, this message translates to:
  /// **'Open practice'**
  String get journeysOpenPracticeButton;

  /// No description provided for @journeysProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total} steps completed'**
  String journeysProgressLabel(int completed, int total);

  /// No description provided for @journeysLoadError.
  ///
  /// In en, this message translates to:
  /// **'We could not load guided journeys.'**
  String get journeysLoadError;

  /// No description provided for @journalTitle.
  ///
  /// In en, this message translates to:
  /// **'Practice journal'**
  String get journalTitle;

  /// No description provided for @journalNewEntry.
  ///
  /// In en, this message translates to:
  /// **'New entry'**
  String get journalNewEntry;

  /// No description provided for @journalEditEntry.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get journalEditEntry;

  /// No description provided for @journalEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your journal is empty'**
  String get journalEmptyTitle;

  /// No description provided for @journalEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Save short reflections after meditating or record dream notes privately.'**
  String get journalEmptyBody;

  /// No description provided for @journalEntryTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title (optional)'**
  String get journalEntryTitleLabel;

  /// No description provided for @journalEntryBodyLabel.
  ///
  /// In en, this message translates to:
  /// **'Reflection or note'**
  String get journalEntryBodyLabel;

  /// No description provided for @journalEntryTypePractice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get journalEntryTypePractice;

  /// No description provided for @journalEntryTypeDream.
  ///
  /// In en, this message translates to:
  /// **'Dream'**
  String get journalEntryTypeDream;

  /// No description provided for @journalEntryTypeReflection.
  ///
  /// In en, this message translates to:
  /// **'Reflection'**
  String get journalEntryTypeReflection;

  /// No description provided for @journalSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save entry'**
  String get journalSaveButton;

  /// No description provided for @journalSavedToast.
  ///
  /// In en, this message translates to:
  /// **'Entry saved to your journal.'**
  String get journalSavedToast;

  /// No description provided for @journalLoadError.
  ///
  /// In en, this message translates to:
  /// **'We could not load your practice journal.'**
  String get journalLoadError;

  /// No description provided for @journalSummaryTotal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No entries} =1{1 entry} other{{count} entries}}'**
  String journalSummaryTotal(int count);

  /// No description provided for @attentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Attention check-in'**
  String get attentionTitle;

  /// No description provided for @attentionPrompt.
  ///
  /// In en, this message translates to:
  /// **'How is your attention right now?'**
  String get attentionPrompt;

  /// No description provided for @attentionClarityLabel.
  ///
  /// In en, this message translates to:
  /// **'Clarity and presence'**
  String get attentionClarityLabel;

  /// No description provided for @attentionLevelLow.
  ///
  /// In en, this message translates to:
  /// **'Scattered'**
  String get attentionLevelLow;

  /// No description provided for @attentionLevelMedium.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get attentionLevelMedium;

  /// No description provided for @attentionLevelHigh.
  ///
  /// In en, this message translates to:
  /// **'Very clear'**
  String get attentionLevelHigh;

  /// No description provided for @attentionNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Short note (optional)'**
  String get attentionNoteLabel;

  /// No description provided for @attentionNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. steady breath, restless mind...'**
  String get attentionNoteHint;

  /// No description provided for @attentionSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Record check-in'**
  String get attentionSubmitButton;

  /// No description provided for @attentionSubmittedToast.
  ///
  /// In en, this message translates to:
  /// **'Check-in recorded.'**
  String get attentionSubmittedToast;

  /// No description provided for @attentionHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent check-ins'**
  String get attentionHistoryTitle;

  /// No description provided for @attentionHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No attention check-ins recorded yet.'**
  String get attentionHistoryEmpty;

  /// No description provided for @attentionLoadError.
  ///
  /// In en, this message translates to:
  /// **'We could not load attention check-ins.'**
  String get attentionLoadError;

  /// No description provided for @settingsHealthTitle.
  ///
  /// In en, this message translates to:
  /// **'Health (Apple Health / Health Connect)'**
  String get settingsHealthTitle;

  /// No description provided for @settingsHealthSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sync your meditation minutes with your device health app'**
  String get settingsHealthSubtitle;

  /// No description provided for @moreDreamYogaTitle.
  ///
  /// In en, this message translates to:
  /// **'Dream Yoga'**
  String get moreDreamYogaTitle;

  /// No description provided for @moreDreamYogaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Dream journal, daytime awareness & night ritual'**
  String get moreDreamYogaSubtitle;

  /// No description provided for @dreamYogaTitle.
  ///
  /// In en, this message translates to:
  /// **'Dream Yoga'**
  String get dreamYogaTitle;

  /// No description provided for @dreamYogaUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Dream Yoga is not available for this account right now.'**
  String get dreamYogaUnavailable;

  /// No description provided for @dreamYogaLaunchUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This Dream Yoga reminder is no longer active or available.'**
  String get dreamYogaLaunchUnavailable;

  /// No description provided for @dreamYogaSettingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Dream Yoga settings'**
  String get dreamYogaSettingsTooltip;

  /// No description provided for @dreamYogaTabWake.
  ///
  /// In en, this message translates to:
  /// **'Wake'**
  String get dreamYogaTabWake;

  /// No description provided for @dreamYogaTabDaytime.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get dreamYogaTabDaytime;

  /// No description provided for @dreamYogaTabNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get dreamYogaTabNight;

  /// No description provided for @dreamYogaTabPatterns.
  ///
  /// In en, this message translates to:
  /// **'Patterns'**
  String get dreamYogaTabPatterns;

  /// No description provided for @dreamYogaHeroWakeTitle.
  ///
  /// In en, this message translates to:
  /// **'Wake — Record your dream before moving'**
  String get dreamYogaHeroWakeTitle;

  /// No description provided for @dreamYogaHeroWakeBody.
  ///
  /// In en, this message translates to:
  /// **'Stay still for a few breaths and capture images, feelings, or dream signs while they are fresh.'**
  String get dreamYogaHeroWakeBody;

  /// No description provided for @dreamYogaHeroWakeCta.
  ///
  /// In en, this message translates to:
  /// **'Record dream'**
  String get dreamYogaHeroWakeCta;

  /// No description provided for @dreamYogaHeroDaytimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Day — Prospective memory & illusory nature'**
  String get dreamYogaHeroDaytimeTitle;

  /// No description provided for @dreamYogaHeroDaytimeBody.
  ///
  /// In en, this message translates to:
  /// **'Pause through the day to recognize your 4 daily targets and notice the dreamlike quality of experience.'**
  String get dreamYogaHeroDaytimeBody;

  /// No description provided for @dreamYogaHeroDaytimeCta.
  ///
  /// In en, this message translates to:
  /// **'Open daytime practice'**
  String get dreamYogaHeroDaytimeCta;

  /// No description provided for @dreamYogaHeroNightTitle.
  ///
  /// In en, this message translates to:
  /// **'Night — Prepare your evening ritual'**
  String get dreamYogaHeroNightTitle;

  /// No description provided for @dreamYogaHeroNightBody.
  ///
  /// In en, this message translates to:
  /// **'Settle your posture, visualize clarity at the throat, and carry a calm lucid intention into sleep.'**
  String get dreamYogaHeroNightBody;

  /// No description provided for @dreamYogaHeroNightCta.
  ///
  /// In en, this message translates to:
  /// **'Start night ritual'**
  String get dreamYogaHeroNightCta;

  /// No description provided for @dreamYogaRecordDreamCta.
  ///
  /// In en, this message translates to:
  /// **'Record dream'**
  String get dreamYogaRecordDreamCta;

  /// No description provided for @dreamYogaLoadError.
  ///
  /// In en, this message translates to:
  /// **'We could not load Dream Yoga right now.'**
  String get dreamYogaLoadError;

  /// No description provided for @dreamYogaEmptyJournalTitle.
  ///
  /// In en, this message translates to:
  /// **'Your dream journal is empty'**
  String get dreamYogaEmptyJournalTitle;

  /// No description provided for @dreamYogaEmptyJournalBody.
  ///
  /// In en, this message translates to:
  /// **'Record even a brief fragment or note “No recall” each morning to build dream memory.'**
  String get dreamYogaEmptyJournalBody;

  /// No description provided for @dreamYogaUntitledEntry.
  ///
  /// In en, this message translates to:
  /// **'Untitled dream'**
  String get dreamYogaUntitledEntry;

  /// No description provided for @dreamYogaFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get dreamYogaFilterAll;

  /// No description provided for @dreamYogaFilterLucidityLabel.
  ///
  /// In en, this message translates to:
  /// **'Lucidity'**
  String get dreamYogaFilterLucidityLabel;

  /// No description provided for @dreamYogaFilterCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Dream sign'**
  String get dreamYogaFilterCategoryLabel;

  /// No description provided for @dreamYogaLocalAudioBadge.
  ///
  /// In en, this message translates to:
  /// **'Local voice note'**
  String get dreamYogaLocalAudioBadge;

  /// No description provided for @dreamYogaLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get dreamYogaLoadMore;

  /// No description provided for @dreamYogaDeleteEntryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete dream entry'**
  String get dreamYogaDeleteEntryTooltip;

  /// No description provided for @dreamYogaDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete dream entry?'**
  String get dreamYogaDeleteConfirmTitle;

  /// No description provided for @dreamYogaDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This will permanently delete the entry and any local voice note linked to it on this device.'**
  String get dreamYogaDeleteConfirmBody;

  /// No description provided for @dreamYogaDeleteConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get dreamYogaDeleteConfirmAction;

  /// No description provided for @dreamYogaEntryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Dream entry deleted.'**
  String get dreamYogaEntryDeleted;

  /// No description provided for @dreamYogaDeleteError.
  ///
  /// In en, this message translates to:
  /// **'We could not delete this entry. Your local note was kept.'**
  String get dreamYogaDeleteError;

  /// No description provided for @dreamYogaSessionSyncing.
  ///
  /// In en, this message translates to:
  /// **'Confirming your account session. Try again in a moment.'**
  String get dreamYogaSessionSyncing;

  /// No description provided for @dreamYogaRecallNone.
  ///
  /// In en, this message translates to:
  /// **'No recall'**
  String get dreamYogaRecallNone;

  /// No description provided for @dreamYogaRecallFragment.
  ///
  /// In en, this message translates to:
  /// **'Fragment'**
  String get dreamYogaRecallFragment;

  /// No description provided for @dreamYogaRecallPartial.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get dreamYogaRecallPartial;

  /// No description provided for @dreamYogaRecallVivid.
  ///
  /// In en, this message translates to:
  /// **'Vivid'**
  String get dreamYogaRecallVivid;

  /// No description provided for @dreamYogaLucidityNonLucid.
  ///
  /// In en, this message translates to:
  /// **'Non-lucid'**
  String get dreamYogaLucidityNonLucid;

  /// No description provided for @dreamYogaLucidityPreLucid.
  ///
  /// In en, this message translates to:
  /// **'Pre-lucid'**
  String get dreamYogaLucidityPreLucid;

  /// No description provided for @dreamYogaLucidityLucid.
  ///
  /// In en, this message translates to:
  /// **'Lucid'**
  String get dreamYogaLucidityLucid;

  /// No description provided for @dreamYogaLucidityClearLight.
  ///
  /// In en, this message translates to:
  /// **'Clear light'**
  String get dreamYogaLucidityClearLight;

  /// No description provided for @dreamYogaSignCatInnerAwareness.
  ///
  /// In en, this message translates to:
  /// **'Inner awareness'**
  String get dreamYogaSignCatInnerAwareness;

  /// No description provided for @dreamYogaSignCatAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get dreamYogaSignCatAction;

  /// No description provided for @dreamYogaSignCatForm.
  ///
  /// In en, this message translates to:
  /// **'Form'**
  String get dreamYogaSignCatForm;

  /// No description provided for @dreamYogaSignCatContext.
  ///
  /// In en, this message translates to:
  /// **'Context'**
  String get dreamYogaSignCatContext;

  /// No description provided for @dreamYogaStageRecall.
  ///
  /// In en, this message translates to:
  /// **'Recall'**
  String get dreamYogaStageRecall;

  /// No description provided for @dreamYogaStageRecognition.
  ///
  /// In en, this message translates to:
  /// **'Recognition'**
  String get dreamYogaStageRecognition;

  /// No description provided for @dreamYogaStageStabilization.
  ///
  /// In en, this message translates to:
  /// **'Stabilization'**
  String get dreamYogaStageStabilization;

  /// No description provided for @dreamYogaStageTransformation.
  ///
  /// In en, this message translates to:
  /// **'Transformation'**
  String get dreamYogaStageTransformation;

  /// No description provided for @dreamYogaStageIllusoryEmptiness.
  ///
  /// In en, this message translates to:
  /// **'Illusory nature'**
  String get dreamYogaStageIllusoryEmptiness;

  /// No description provided for @dreamYogaStageClearLightSleep.
  ///
  /// In en, this message translates to:
  /// **'Clear light in deep sleep'**
  String get dreamYogaStageClearLightSleep;

  /// No description provided for @dreamYogaCaptureModeText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get dreamYogaCaptureModeText;

  /// No description provided for @dreamYogaCaptureModeDictation.
  ///
  /// In en, this message translates to:
  /// **'On-device dictation'**
  String get dreamYogaCaptureModeDictation;

  /// No description provided for @dreamYogaCaptureModeAudioLocal.
  ///
  /// In en, this message translates to:
  /// **'Local voice note'**
  String get dreamYogaCaptureModeAudioLocal;

  /// No description provided for @dreamYogaCaptureTitleNew.
  ///
  /// In en, this message translates to:
  /// **'Wake dream capture'**
  String get dreamYogaCaptureTitleNew;

  /// No description provided for @dreamYogaCaptureTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit dream entry'**
  String get dreamYogaCaptureTitleEdit;

  /// No description provided for @dreamYogaCapturePrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Private to you. Voice memos stay only on this device and are never uploaded.'**
  String get dreamYogaCapturePrivacyNote;

  /// No description provided for @dreamYogaDictateOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Dictate (on device)'**
  String get dreamYogaDictateOnDevice;

  /// No description provided for @dreamYogaDictateStop.
  ///
  /// In en, this message translates to:
  /// **'Stop dictation'**
  String get dreamYogaDictateStop;

  /// No description provided for @dreamYogaSttUnavailableNotice.
  ///
  /// In en, this message translates to:
  /// **'Local dictation is not available on this device; use the keyboard or a local voice note.'**
  String get dreamYogaSttUnavailableNotice;

  /// No description provided for @dreamYogaMicPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone access to use local voice capture.'**
  String get dreamYogaMicPermissionDenied;

  /// No description provided for @dreamYogaVoiceNoteStart.
  ///
  /// In en, this message translates to:
  /// **'Local voice note'**
  String get dreamYogaVoiceNoteStart;

  /// No description provided for @dreamYogaVoiceNoteStop.
  ///
  /// In en, this message translates to:
  /// **'Stop ({seconds} s)'**
  String dreamYogaVoiceNoteStop(int seconds);

  /// No description provided for @dreamYogaVoiceNoteReady.
  ///
  /// In en, this message translates to:
  /// **'Local voice note attached'**
  String get dreamYogaVoiceNoteReady;

  /// No description provided for @dreamYogaVoiceNotePlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get dreamYogaVoiceNotePlay;

  /// No description provided for @dreamYogaVoiceNotePause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get dreamYogaVoiceNotePause;

  /// No description provided for @dreamYogaVoiceNoteRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove audio'**
  String get dreamYogaVoiceNoteRemove;

  /// No description provided for @dreamYogaFieldTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title (optional)'**
  String get dreamYogaFieldTitleLabel;

  /// No description provided for @dreamYogaFieldTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Short anchor phrase...'**
  String get dreamYogaFieldTitleHint;

  /// No description provided for @dreamYogaFieldNarrativeLabel.
  ///
  /// In en, this message translates to:
  /// **'Dream narrative (optional)'**
  String get dreamYogaFieldNarrativeLabel;

  /// No description provided for @dreamYogaFieldNarrativeHint.
  ///
  /// In en, this message translates to:
  /// **'Write images, sensations, or fragments...'**
  String get dreamYogaFieldNarrativeHint;

  /// No description provided for @dreamYogaSectionRecall.
  ///
  /// In en, this message translates to:
  /// **'Recall level'**
  String get dreamYogaSectionRecall;

  /// No description provided for @dreamYogaSectionLucidity.
  ///
  /// In en, this message translates to:
  /// **'Lucidity'**
  String get dreamYogaSectionLucidity;

  /// No description provided for @dreamYogaSectionDreamSigns.
  ///
  /// In en, this message translates to:
  /// **'Dream signs (LaBerge)'**
  String get dreamYogaSectionDreamSigns;

  /// No description provided for @dreamYogaDreamSignHint.
  ///
  /// In en, this message translates to:
  /// **'Add a recurring sign...'**
  String get dreamYogaDreamSignHint;

  /// No description provided for @dreamYogaDreamSignAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get dreamYogaDreamSignAdd;

  /// No description provided for @dreamYogaDreamSignSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Your frequent signs'**
  String get dreamYogaDreamSignSuggestions;

  /// No description provided for @dreamYogaSectionPracticeStage.
  ///
  /// In en, this message translates to:
  /// **'Contemplative stage (Wallace)'**
  String get dreamYogaSectionPracticeStage;

  /// No description provided for @dreamYogaSectionContextToggles.
  ///
  /// In en, this message translates to:
  /// **'Practice context'**
  String get dreamYogaSectionContextToggles;

  /// No description provided for @dreamYogaToggleNightRitual.
  ///
  /// In en, this message translates to:
  /// **'Night ritual'**
  String get dreamYogaToggleNightRitual;

  /// No description provided for @dreamYogaToggleMild.
  ///
  /// In en, this message translates to:
  /// **'MILD intention'**
  String get dreamYogaToggleMild;

  /// No description provided for @dreamYogaToggleWbtb.
  ///
  /// In en, this message translates to:
  /// **'WBTB'**
  String get dreamYogaToggleWbtb;

  /// No description provided for @dreamYogaSaveEntryCta.
  ///
  /// In en, this message translates to:
  /// **'Save dream'**
  String get dreamYogaSaveEntryCta;

  /// No description provided for @dreamYogaEntrySaved.
  ///
  /// In en, this message translates to:
  /// **'Dream saved privately.'**
  String get dreamYogaEntrySaved;

  /// No description provided for @dreamYogaSaveError.
  ///
  /// In en, this message translates to:
  /// **'We could not save right now. Try again.'**
  String get dreamYogaSaveError;

  /// No description provided for @dreamYogaDaytimeCounterTitle.
  ///
  /// In en, this message translates to:
  /// **'Illusory nature'**
  String get dreamYogaDaytimeCounterTitle;

  /// No description provided for @dreamYogaDaytimeChecksToday.
  ///
  /// In en, this message translates to:
  /// **'Illusory-nature pauses today: {count}'**
  String dreamYogaDaytimeChecksToday(int count);

  /// No description provided for @dreamYogaDaytimeCheckCta.
  ///
  /// In en, this message translates to:
  /// **'Is this a dream? (+1)'**
  String get dreamYogaDaytimeCheckCta;

  /// No description provided for @dreamYogaDaytimePauseTitle.
  ///
  /// In en, this message translates to:
  /// **'15-second contemplation pause'**
  String get dreamYogaDaytimePauseTitle;

  /// No description provided for @dreamYogaDaytimePauseStart.
  ///
  /// In en, this message translates to:
  /// **'Start 15 s pause'**
  String get dreamYogaDaytimePauseStart;

  /// No description provided for @dreamYogaDaytimePauseRemaining.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s remaining — rest in open awareness'**
  String dreamYogaDaytimePauseRemaining(int seconds);

  /// No description provided for @dreamYogaDaytimePauseDone.
  ///
  /// In en, this message translates to:
  /// **'Pause complete. Carry this clarity forward.'**
  String get dreamYogaDaytimePauseDone;

  /// No description provided for @dreamYogaDaytimeNextPrompt.
  ///
  /// In en, this message translates to:
  /// **'Another cue'**
  String get dreamYogaDaytimeNextPrompt;

  /// No description provided for @dreamYogaProspectiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Prospective memory — 4 daily targets'**
  String get dreamYogaProspectiveTitle;

  /// No description provided for @dreamYogaProspectiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Each time you notice one of today’s events, pause and ask whether you are dreaming.'**
  String get dreamYogaProspectiveSubtitle;

  /// No description provided for @dreamYogaTargetPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get dreamYogaTargetPending;

  /// No description provided for @dreamYogaTargetHit.
  ///
  /// In en, this message translates to:
  /// **'Noticed it!'**
  String get dreamYogaTargetHit;

  /// No description provided for @dreamYogaTargetMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get dreamYogaTargetMissed;

  /// No description provided for @dreamYogaDaytimeRemindersCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Daytime reminder window'**
  String get dreamYogaDaytimeRemindersCardTitle;

  /// No description provided for @dreamYogaDaytimeRemindersSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} cues/day · {start}:00–{end}:00'**
  String dreamYogaDaytimeRemindersSummary(int count, int start, int end);

  /// No description provided for @dreamYogaDaytimeRemindersOff.
  ///
  /// In en, this message translates to:
  /// **'Daytime reminders are turned off'**
  String get dreamYogaDaytimeRemindersOff;

  /// No description provided for @dreamYogaAdjustSettings.
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get dreamYogaAdjustSettings;

  /// No description provided for @dreamYogaNightTabSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Tonight’s contemplative ritual'**
  String get dreamYogaNightTabSummaryTitle;

  /// No description provided for @dreamYogaNightTabSummaryBody.
  ///
  /// In en, this message translates to:
  /// **'Prepare sleeping-lion posture, throat visualization, MILD intention, and dedication in an ultra-dark amber view.'**
  String get dreamYogaNightTabSummaryBody;

  /// No description provided for @dreamYogaNightTabCompletedBadge.
  ///
  /// In en, this message translates to:
  /// **'Completed tonight'**
  String get dreamYogaNightTabCompletedBadge;

  /// No description provided for @dreamYogaNightTabOpenCta.
  ///
  /// In en, this message translates to:
  /// **'Open night ritual'**
  String get dreamYogaNightTabOpenCta;

  /// No description provided for @dreamYogaLinkedContentTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked teachings & practices'**
  String get dreamYogaLinkedContentTitle;

  /// No description provided for @dreamYogaLinkedAudiosLabel.
  ///
  /// In en, this message translates to:
  /// **'Guided audios'**
  String get dreamYogaLinkedAudiosLabel;

  /// No description provided for @dreamYogaLinkedTextsLabel.
  ///
  /// In en, this message translates to:
  /// **'Sadhanas & study texts'**
  String get dreamYogaLinkedTextsLabel;

  /// No description provided for @dreamYogaLinkedJourneysLabel.
  ///
  /// In en, this message translates to:
  /// **'Guided journeys'**
  String get dreamYogaLinkedJourneysLabel;

  /// No description provided for @dreamYogaNightScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Night ritual'**
  String get dreamYogaNightScreenTitle;

  /// No description provided for @dreamYogaNightWbtbBanner.
  ///
  /// In en, this message translates to:
  /// **'Optional WBTB awakening — stay calm, renew your lucid intention, and return gently to sleep.'**
  String get dreamYogaNightWbtbBanner;

  /// No description provided for @dreamYogaNightStepTimerStart.
  ///
  /// In en, this message translates to:
  /// **'Soft timer ({seconds} s)'**
  String dreamYogaNightStepTimerStart(int seconds);

  /// No description provided for @dreamYogaNightStepTimerRunning.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s remaining'**
  String dreamYogaNightStepTimerRunning(int seconds);

  /// No description provided for @dreamYogaNightStepTimerStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get dreamYogaNightStepTimerStop;

  /// No description provided for @dreamYogaNightMildFocusLabel.
  ///
  /// In en, this message translates to:
  /// **'Dream sign for tonight’s MILD'**
  String get dreamYogaNightMildFocusLabel;

  /// No description provided for @dreamYogaNightMildFocusHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. flying, familiar room, sudden emotion...'**
  String get dreamYogaNightMildFocusHint;

  /// No description provided for @dreamYogaNightMildSuggestedHint.
  ///
  /// In en, this message translates to:
  /// **'Suggested from your recurring dream signs'**
  String get dreamYogaNightMildSuggestedHint;

  /// No description provided for @dreamYogaNightMildAffirmationToggle.
  ///
  /// In en, this message translates to:
  /// **'MILD intention set: “Next time I am dreaming, I will remember I am dreaming.”'**
  String get dreamYogaNightMildAffirmationToggle;

  /// No description provided for @dreamYogaNightDedicationToggle.
  ///
  /// In en, this message translates to:
  /// **'Dedication of merit completed for the benefit of all beings'**
  String get dreamYogaNightDedicationToggle;

  /// No description provided for @dreamYogaNightWbtbToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Optional WBTB wake-up tonight'**
  String get dreamYogaNightWbtbToggleTitle;

  /// No description provided for @dreamYogaNightWbtbToggleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Single-night local reminder on this device after {hours} h {minutes} min.'**
  String dreamYogaNightWbtbToggleSubtitle(int hours, int minutes);

  /// No description provided for @dreamYogaNightSaveCta.
  ///
  /// In en, this message translates to:
  /// **'Save tonight’s ritual'**
  String get dreamYogaNightSaveCta;

  /// No description provided for @dreamYogaNightSaved.
  ///
  /// In en, this message translates to:
  /// **'Tonight’s ritual saved.'**
  String get dreamYogaNightSaved;

  /// No description provided for @dreamYogaNightSavedWbtbArmed.
  ///
  /// In en, this message translates to:
  /// **'Ritual saved and tonight’s local WBTB reminder armed.'**
  String get dreamYogaNightSavedWbtbArmed;

  /// No description provided for @dreamYogaWbtbConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep care & optional WBTB'**
  String get dreamYogaWbtbConsentTitle;

  /// No description provided for @dreamYogaWbtbConsentDisclosure.
  ///
  /// In en, this message translates to:
  /// **'This schedules a single-night, device-local reminder only. It does not detect sleep stages or REM. You can turn it off at any time.'**
  String get dreamYogaWbtbConsentDisclosure;

  /// No description provided for @dreamYogaWbtbConsentAccept.
  ///
  /// In en, this message translates to:
  /// **'I understand and opt in'**
  String get dreamYogaWbtbConsentAccept;

  /// No description provided for @dreamYogaPatternsPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'100% private — only you can see your dream patterns and statistics.'**
  String get dreamYogaPatternsPrivacyNote;

  /// No description provided for @dreamYogaPatternsWindowDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String dreamYogaPatternsWindowDays(int days);

  /// No description provided for @dreamYogaMetricRecallRate.
  ///
  /// In en, this message translates to:
  /// **'Recall rate'**
  String get dreamYogaMetricRecallRate;

  /// No description provided for @dreamYogaMetricRecallDetail.
  ///
  /// In en, this message translates to:
  /// **'{recalled} of {total} entries'**
  String dreamYogaMetricRecallDetail(int recalled, int total);

  /// No description provided for @dreamYogaMetricStreak.
  ///
  /// In en, this message translates to:
  /// **'Recall streak'**
  String get dreamYogaMetricStreak;

  /// No description provided for @dreamYogaMetricStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}'**
  String dreamYogaMetricStreakDays(int days);

  /// No description provided for @dreamYogaMetricLucid.
  ///
  /// In en, this message translates to:
  /// **'Lucid & clear light'**
  String get dreamYogaMetricLucid;

  /// No description provided for @dreamYogaMetricPreLucidDetail.
  ///
  /// In en, this message translates to:
  /// **'{count} pre-lucid'**
  String dreamYogaMetricPreLucidDetail(int count);

  /// No description provided for @dreamYogaMetricProspective.
  ///
  /// In en, this message translates to:
  /// **'Prospective memory'**
  String get dreamYogaMetricProspective;

  /// No description provided for @dreamYogaMetricProspectiveDetail.
  ///
  /// In en, this message translates to:
  /// **'{hits} of {total} targets'**
  String dreamYogaMetricProspectiveDetail(int hits, int total);

  /// No description provided for @dreamYogaMetricDaytimeChecks.
  ///
  /// In en, this message translates to:
  /// **'Illusory pauses'**
  String get dreamYogaMetricDaytimeChecks;

  /// No description provided for @dreamYogaPatternsCategoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Dream sign categories (LaBerge)'**
  String get dreamYogaPatternsCategoriesTitle;

  /// No description provided for @dreamYogaPatternsTopSignsTitle.
  ///
  /// In en, this message translates to:
  /// **'Most frequent dream signs'**
  String get dreamYogaPatternsTopSignsTitle;

  /// No description provided for @dreamYogaPatternsTopSignsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add dream signs to your entries to discover recurring patterns.'**
  String get dreamYogaPatternsTopSignsEmpty;

  /// No description provided for @dreamYogaPatternsUseForMild.
  ///
  /// In en, this message translates to:
  /// **'Use for my MILD'**
  String get dreamYogaPatternsUseForMild;

  /// No description provided for @dreamYogaPatternsStagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Contemplative stages (Wallace)'**
  String get dreamYogaPatternsStagesTitle;

  /// No description provided for @dreamYogaSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Dream Yoga settings'**
  String get dreamYogaSettingsTitle;

  /// No description provided for @dreamYogaSettingsDaytimeSection.
  ///
  /// In en, this message translates to:
  /// **'Daytime awareness reminders'**
  String get dreamYogaSettingsDaytimeSection;

  /// No description provided for @dreamYogaSettingsDaytimeEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enable daytime illusory-nature cues'**
  String get dreamYogaSettingsDaytimeEnabled;

  /// No description provided for @dreamYogaSettingsFrequency.
  ///
  /// In en, this message translates to:
  /// **'Daily cues: {count}'**
  String dreamYogaSettingsFrequency(int count);

  /// No description provided for @dreamYogaSettingsStartHour.
  ///
  /// In en, this message translates to:
  /// **'Window start'**
  String get dreamYogaSettingsStartHour;

  /// No description provided for @dreamYogaSettingsEndHour.
  ///
  /// In en, this message translates to:
  /// **'Window end'**
  String get dreamYogaSettingsEndHour;

  /// No description provided for @dreamYogaSettingsDailyRemindersSection.
  ///
  /// In en, this message translates to:
  /// **'Wake & evening reminders'**
  String get dreamYogaSettingsDailyRemindersSection;

  /// No description provided for @dreamYogaSettingsMorningReminder.
  ///
  /// In en, this message translates to:
  /// **'Morning capture reminder'**
  String get dreamYogaSettingsMorningReminder;

  /// No description provided for @dreamYogaSettingsNightReminder.
  ///
  /// In en, this message translates to:
  /// **'Night ritual reminder'**
  String get dreamYogaSettingsNightReminder;

  /// No description provided for @dreamYogaSettingsNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get dreamYogaSettingsNotSet;

  /// No description provided for @dreamYogaSettingsClearTime.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get dreamYogaSettingsClearTime;

  /// No description provided for @dreamYogaSettingsExperienceSection.
  ///
  /// In en, this message translates to:
  /// **'Night comfort & capture'**
  String get dreamYogaSettingsExperienceSection;

  /// No description provided for @dreamYogaSettingsUltraDarkTitle.
  ///
  /// In en, this message translates to:
  /// **'Ultra-dark amber mode'**
  String get dreamYogaSettingsUltraDarkTitle;

  /// No description provided for @dreamYogaSettingsUltraDarkSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Uses deep amber tones for wake capture and night ritual to protect your rest.'**
  String get dreamYogaSettingsUltraDarkSubtitle;

  /// No description provided for @dreamYogaSettingsPreferredCapture.
  ///
  /// In en, this message translates to:
  /// **'Preferred capture mode'**
  String get dreamYogaSettingsPreferredCapture;

  /// No description provided for @dreamYogaSettingsWbtbSection.
  ///
  /// In en, this message translates to:
  /// **'Optional WBTB awakening'**
  String get dreamYogaSettingsWbtbSection;

  /// No description provided for @dreamYogaSettingsWbtbOptIn.
  ///
  /// In en, this message translates to:
  /// **'Allow optional WBTB reminder'**
  String get dreamYogaSettingsWbtbOptIn;

  /// No description provided for @dreamYogaSettingsWbtbOptInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Armed only per night from the night ritual.'**
  String get dreamYogaSettingsWbtbOptInSubtitle;

  /// No description provided for @dreamYogaSettingsWbtbDelay.
  ///
  /// In en, this message translates to:
  /// **'Delay after bedtime: {hours} h {minutes} min'**
  String dreamYogaSettingsWbtbDelay(int hours, int minutes);

  /// No description provided for @dreamYogaSettingsSaveCta.
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get dreamYogaSettingsSaveCta;

  /// No description provided for @dreamYogaSettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Dream Yoga settings saved.'**
  String get dreamYogaSettingsSaved;

  /// No description provided for @dreamYogaSettingsWindowError.
  ///
  /// In en, this message translates to:
  /// **'End hour must be later than start hour.'**
  String get dreamYogaSettingsWindowError;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
