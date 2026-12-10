import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'FieldPulse'**
  String get appTitle;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use your FieldPulse rep account'**
  String get loginSubtitle;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get login;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Email or password is wrong'**
  String get loginFailed;

  /// No description provided for @loginNoNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet. Sign in needs a connection.'**
  String get loginNoNetwork;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get invalidEmail;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get passwordTooShort;

  /// No description provided for @tabStores.
  ///
  /// In en, this message translates to:
  /// **'Stores'**
  String get tabStores;

  /// No description provided for @tabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tabToday;

  /// No description provided for @tabIncentives.
  ///
  /// In en, this message translates to:
  /// **'Incentives'**
  String get tabIncentives;

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// No description provided for @nearbyStores.
  ///
  /// In en, this message translates to:
  /// **'Nearby stores'**
  String get nearbyStores;

  /// No description provided for @offlineSavedData.
  ///
  /// In en, this message translates to:
  /// **'Offline. Showing saved data.'**
  String get offlineSavedData;

  /// No description provided for @checkIn.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get checkIn;

  /// No description provided for @checkInAt.
  ///
  /// In en, this message translates to:
  /// **'Check in at {store}'**
  String checkInAt(String store);

  /// No description provided for @checkingIn.
  ///
  /// In en, this message translates to:
  /// **'Getting your location…'**
  String get checkingIn;

  /// No description provided for @checkedIn.
  ///
  /// In en, this message translates to:
  /// **'Checked in'**
  String get checkedIn;

  /// No description provided for @alreadyCheckedInAt.
  ///
  /// In en, this message translates to:
  /// **'Already checked in today at {store}'**
  String alreadyCheckedInAt(String store);

  /// No description provided for @metersAway.
  ///
  /// In en, this message translates to:
  /// **'{distance} m away'**
  String metersAway(int distance);

  /// No description provided for @kmAway.
  ///
  /// In en, this message translates to:
  /// **'{distance} km away'**
  String kmAway(String distance);

  /// No description provided for @checkInSynced.
  ///
  /// In en, this message translates to:
  /// **'Checked in and sent'**
  String get checkInSynced;

  /// No description provided for @checkInQueued.
  ///
  /// In en, this message translates to:
  /// **'Saved on phone. It will be sent automatically when online.'**
  String get checkInQueued;

  /// No description provided for @blockTooFar.
  ///
  /// In en, this message translates to:
  /// **'You are {distance} m from the store. Check-in is allowed within 200 m.'**
  String blockTooFar(int distance);

  /// No description provided for @blockMocked.
  ///
  /// In en, this message translates to:
  /// **'Fake GPS detected. Turn off mock location apps.'**
  String get blockMocked;

  /// No description provided for @blockAlreadyCheckedIn.
  ///
  /// In en, this message translates to:
  /// **'You already checked in at this store today.'**
  String get blockAlreadyCheckedIn;

  /// No description provided for @blockLocationOff.
  ///
  /// In en, this message translates to:
  /// **'Location is off. Turn it on to check in.'**
  String get blockLocationOff;

  /// No description provided for @blockPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission is needed to check in.'**
  String get blockPermissionDenied;

  /// No description provided for @blockGpsTimeout.
  ///
  /// In en, this message translates to:
  /// **'Could not get GPS. Move to an open area and try again.'**
  String get blockGpsTimeout;

  /// No description provided for @todayVisits.
  ///
  /// In en, this message translates to:
  /// **'Today\'s visits'**
  String get todayVisits;

  /// No description provided for @noVisitsToday.
  ///
  /// In en, this message translates to:
  /// **'No visits yet today'**
  String get noVisitsToday;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get statusPending;

  /// No description provided for @statusSyncing.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get statusSyncing;

  /// No description provided for @statusSynced.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get statusSynced;

  /// No description provided for @statusFailed.
  ///
  /// In en, this message translates to:
  /// **'Not sent, will retry'**
  String get statusFailed;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected by server'**
  String get statusRejected;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @unsynced.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{All check-ins sent} =1{1 check-in not sent yet} other{{count} check-ins not sent yet}}'**
  String unsynced(int count);

  /// No description provided for @syncDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to send} =1{1 check-in sent} other{{count} check-ins sent}}'**
  String syncDone(int count);

  /// No description provided for @incentivesTitle.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get incentivesTitle;

  /// No description provided for @checkInsOfTarget.
  ///
  /// In en, this message translates to:
  /// **'{achieved} of {target} check-ins'**
  String checkInsOfTarget(int achieved, int target);

  /// No description provided for @earned.
  ///
  /// In en, this message translates to:
  /// **'Earned: {amount}'**
  String earned(String amount);

  /// No description provided for @potential.
  ///
  /// In en, this message translates to:
  /// **'Possible this month: {amount}'**
  String potential(String amount);

  /// No description provided for @progressPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of target'**
  String progressPercent(int percent);

  /// No description provided for @updateRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredBody.
  ///
  /// In en, this message translates to:
  /// **'This version ({installed}) is no longer supported. Please install version {minimum} or newer to keep checking in.'**
  String updateRequiredBody(String installed, String minimum);

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get updateNow;

  /// No description provided for @updateUnsyncedNote.
  ///
  /// In en, this message translates to:
  /// **'Your saved check-ins are kept and will be sent after the update.'**
  String get updateUnsyncedNote;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get logout;

  /// No description provided for @logoutUnsyncedWarning.
  ///
  /// In en, this message translates to:
  /// **'{count} check-ins are not sent yet. They stay on this phone and are sent after you sign in again.'**
  String logoutUnsyncedWarning(int count);

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @signedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {name}'**
  String signedInAs(String name);

  /// No description provided for @demoLocation.
  ///
  /// In en, this message translates to:
  /// **'Demo location (not in prod)'**
  String get demoLocation;

  /// No description provided for @locationRealGps.
  ///
  /// In en, this message translates to:
  /// **'Real GPS'**
  String get locationRealGps;

  /// No description provided for @locationAtStore.
  ///
  /// In en, this message translates to:
  /// **'Pretend I am at the store'**
  String get locationAtStore;

  /// No description provided for @locationFarAway.
  ///
  /// In en, this message translates to:
  /// **'Pretend I am 550 m away'**
  String get locationFarAway;

  /// No description provided for @demoStoresHint.
  ///
  /// In en, this message translates to:
  /// **'With real GPS, the demo stores are placed around your location.'**
  String get demoStoresHint;

  /// No description provided for @demoStoresHere.
  ///
  /// In en, this message translates to:
  /// **'Move demo stores to my location'**
  String get demoStoresHere;

  /// No description provided for @demoStoresMoved.
  ///
  /// In en, this message translates to:
  /// **'Demo stores moved to your location.'**
  String get demoStoresMoved;

  /// No description provided for @testCrash.
  ///
  /// In en, this message translates to:
  /// **'Send a test crash report'**
  String get testCrash;

  /// No description provided for @testCrashSent.
  ///
  /// In en, this message translates to:
  /// **'Test crash sent. It appears in Sentry within a minute.'**
  String get testCrashSent;

  /// No description provided for @crashKeyMissing.
  ///
  /// In en, this message translates to:
  /// **'Crash reporting key (Sentry DSN) is not set in this build.'**
  String get crashKeyMissing;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version} ({env})'**
  String appVersion(String version, String env);

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Pull down to try again.'**
  String get errorGeneric;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Please sign in again.'**
  String get sessionExpired;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;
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
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
