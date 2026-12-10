// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'FieldPulse';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginSubtitle => 'Use your FieldPulse rep account';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get login => 'Sign in';

  @override
  String get loginFailed => 'Email or password is wrong';

  @override
  String get loginNoNetwork => 'No internet. Sign in needs a connection.';

  @override
  String get invalidEmail => 'Enter a valid email';

  @override
  String get passwordTooShort => 'At least 6 characters';

  @override
  String get tabStores => 'Stores';

  @override
  String get tabToday => 'Today';

  @override
  String get tabIncentives => 'Incentives';

  @override
  String get tabSettings => 'Settings';

  @override
  String get nearbyStores => 'Nearby stores';

  @override
  String get offlineSavedData => 'Offline. Showing saved data.';

  @override
  String get checkIn => 'Check in';

  @override
  String checkInAt(String store) {
    return 'Check in at $store';
  }

  @override
  String get checkingIn => 'Getting your location…';

  @override
  String get checkedIn => 'Checked in';

  @override
  String alreadyCheckedInAt(String store) {
    return 'Already checked in today at $store';
  }

  @override
  String metersAway(int distance) {
    return '$distance m away';
  }

  @override
  String kmAway(String distance) {
    return '$distance km away';
  }

  @override
  String get checkInSynced => 'Checked in and sent';

  @override
  String get checkInQueued =>
      'Saved on phone. It will be sent automatically when online.';

  @override
  String blockTooFar(int distance) {
    return 'You are $distance m from the store. Check-in is allowed within 200 m.';
  }

  @override
  String get blockMocked => 'Fake GPS detected. Turn off mock location apps.';

  @override
  String get blockAlreadyCheckedIn =>
      'You already checked in at this store today.';

  @override
  String get blockLocationOff => 'Location is off. Turn it on to check in.';

  @override
  String get blockPermissionDenied =>
      'Location permission is needed to check in.';

  @override
  String get blockGpsTimeout =>
      'Could not get GPS. Move to an open area and try again.';

  @override
  String get todayVisits => 'Today\'s visits';

  @override
  String get noVisitsToday => 'No visits yet today';

  @override
  String get statusPending => 'Waiting to send';

  @override
  String get statusSyncing => 'Sending…';

  @override
  String get statusSynced => 'Sent';

  @override
  String get statusFailed => 'Not sent, will retry';

  @override
  String get statusRejected => 'Rejected by server';

  @override
  String get retry => 'Retry';

  @override
  String get syncNow => 'Sync now';

  @override
  String unsynced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count check-ins not sent yet',
      one: '1 check-in not sent yet',
      zero: 'All check-ins sent',
    );
    return '$_temp0';
  }

  @override
  String syncDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count check-ins sent',
      one: '1 check-in sent',
      zero: 'Nothing to send',
    );
    return '$_temp0';
  }

  @override
  String get incentivesTitle => 'This month';

  @override
  String checkInsOfTarget(int achieved, int target) {
    return '$achieved of $target check-ins';
  }

  @override
  String earned(String amount) {
    return 'Earned: $amount';
  }

  @override
  String potential(String amount) {
    return 'Possible this month: $amount';
  }

  @override
  String progressPercent(int percent) {
    return '$percent% of target';
  }

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String updateRequiredBody(String installed, String minimum) {
    return 'This version ($installed) is no longer supported. Please install version $minimum or newer to keep checking in.';
  }

  @override
  String get updateNow => 'Update now';

  @override
  String get updateUnsyncedNote =>
      'Your saved check-ins are kept and will be sent after the update.';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get arabic => 'العربية';

  @override
  String get logout => 'Sign out';

  @override
  String logoutUnsyncedWarning(int count) {
    return '$count check-ins are not sent yet. They stay on this phone and are sent after you sign in again.';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String signedInAs(String name) {
    return 'Signed in as $name';
  }

  @override
  String get demoLocation => 'Demo location (not in prod)';

  @override
  String get locationRealGps => 'Real GPS';

  @override
  String get locationAtStore => 'Pretend I am at the store';

  @override
  String get locationFarAway => 'Pretend I am 550 m away';

  @override
  String get demoStoresHint =>
      'With real GPS, the demo stores are placed around your location.';

  @override
  String get demoStoresHere => 'Move demo stores to my location';

  @override
  String get demoStoresMoved => 'Demo stores moved to your location.';

  @override
  String get testCrash => 'Send a test crash report';

  @override
  String get testCrashSent =>
      'Test crash sent. It appears in Sentry within a minute.';

  @override
  String get crashKeyMissing =>
      'Crash reporting key (Sentry DSN) is not set in this build.';

  @override
  String appVersion(String version, String env) {
    return 'Version $version ($env)';
  }

  @override
  String get errorGeneric => 'Something went wrong. Pull down to try again.';

  @override
  String get sessionExpired => 'Your session expired. Please sign in again.';

  @override
  String get tryAgain => 'Try again';
}
