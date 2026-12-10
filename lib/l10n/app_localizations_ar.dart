// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'فيلد بلس';

  @override
  String get loginTitle => 'تسجيل الدخول';

  @override
  String get loginSubtitle => 'استخدم حساب المندوب في فيلد بلس';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get login => 'دخول';

  @override
  String get loginFailed => 'البريد الإلكتروني أو كلمة المرور غير صحيحة';

  @override
  String get loginNoNetwork => 'لا يوجد إنترنت. تسجيل الدخول يحتاج إلى اتصال.';

  @override
  String get invalidEmail => 'أدخل بريدًا إلكترونيًا صحيحًا';

  @override
  String get passwordTooShort => '6 أحرف على الأقل';

  @override
  String get tabStores => 'المتاجر';

  @override
  String get tabToday => 'اليوم';

  @override
  String get tabIncentives => 'الحوافز';

  @override
  String get tabSettings => 'الإعدادات';

  @override
  String get nearbyStores => 'المتاجر القريبة';

  @override
  String get offlineSavedData => 'غير متصل. يتم عرض البيانات المحفوظة.';

  @override
  String get checkIn => 'تسجيل حضور';

  @override
  String checkInAt(String store) {
    return 'تسجيل حضور في $store';
  }

  @override
  String get checkingIn => 'جارٍ تحديد موقعك…';

  @override
  String get checkedIn => 'تم تسجيل الحضور';

  @override
  String alreadyCheckedInAt(String store) {
    return 'تم تسجيل الحضور اليوم في $store';
  }

  @override
  String metersAway(int distance) {
    return 'على بعد $distance م';
  }

  @override
  String kmAway(String distance) {
    return 'على بعد $distance كم';
  }

  @override
  String get checkInSynced => 'تم تسجيل الحضور وإرساله';

  @override
  String get checkInQueued =>
      'تم الحفظ على الهاتف. سيتم الإرسال تلقائيًا عند الاتصال.';

  @override
  String blockTooFar(int distance) {
    return 'أنت على بعد $distance م من المتجر. يُسمح بتسجيل الحضور ضمن 200 م.';
  }

  @override
  String get blockMocked => 'تم اكتشاف موقع مزيف. أوقف تطبيقات الموقع الوهمي.';

  @override
  String get blockAlreadyCheckedIn => 'لقد سجلت حضورك في هذا المتجر اليوم.';

  @override
  String get blockLocationOff => 'خدمة الموقع متوقفة. شغّلها لتسجيل الحضور.';

  @override
  String get blockPermissionDenied => 'يلزم إذن الموقع لتسجيل الحضور.';

  @override
  String get blockGpsTimeout =>
      'تعذر تحديد الموقع. انتقل إلى مكان مفتوح وحاول مرة أخرى.';

  @override
  String get todayVisits => 'زيارات اليوم';

  @override
  String get noVisitsToday => 'لا توجد زيارات اليوم بعد';

  @override
  String get statusPending => 'بانتظار الإرسال';

  @override
  String get statusSyncing => 'جارٍ الإرسال…';

  @override
  String get statusSynced => 'تم الإرسال';

  @override
  String get statusFailed => 'لم يُرسل، ستتم إعادة المحاولة';

  @override
  String get statusRejected => 'رفضه الخادم';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get syncNow => 'مزامنة الآن';

  @override
  String unsynced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count زيارة لم تُرسل بعد',
      many: '$count زيارة لم تُرسل بعد',
      few: '$count زيارات لم تُرسل بعد',
      two: 'زيارتان لم تُرسلا بعد',
      one: 'زيارة واحدة لم تُرسل بعد',
      zero: 'تم إرسال جميع الزيارات',
    );
    return '$_temp0';
  }

  @override
  String syncDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم إرسال $count زيارة',
      many: 'تم إرسال $count زيارة',
      few: 'تم إرسال $count زيارات',
      two: 'تم إرسال زيارتين',
      one: 'تم إرسال زيارة واحدة',
      zero: 'لا يوجد شيء للإرسال',
    );
    return '$_temp0';
  }

  @override
  String get incentivesTitle => 'هذا الشهر';

  @override
  String checkInsOfTarget(int achieved, int target) {
    return '$achieved من $target زيارة';
  }

  @override
  String earned(String amount) {
    return 'المكتسب: $amount';
  }

  @override
  String potential(String amount) {
    return 'الممكن هذا الشهر: $amount';
  }

  @override
  String progressPercent(int percent) {
    return '$percent٪ من الهدف';
  }

  @override
  String get updateRequiredTitle => 'التحديث مطلوب';

  @override
  String updateRequiredBody(String installed, String minimum) {
    return 'هذا الإصدار ($installed) لم يعد مدعومًا. يرجى تثبيت الإصدار $minimum أو أحدث لمتابعة تسجيل الحضور.';
  }

  @override
  String get updateNow => 'حدّث الآن';

  @override
  String get updateUnsyncedNote =>
      'زياراتك المحفوظة باقية وسيتم إرسالها بعد التحديث.';

  @override
  String get language => 'اللغة';

  @override
  String get english => 'English';

  @override
  String get arabic => 'العربية';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String logoutUnsyncedWarning(int count) {
    return '$count زيارات لم تُرسل بعد. ستبقى على هذا الهاتف وتُرسل بعد تسجيل الدخول مرة أخرى.';
  }

  @override
  String get cancel => 'إلغاء';

  @override
  String signedInAs(String name) {
    return 'مسجل الدخول باسم $name';
  }

  @override
  String get demoLocation => 'موقع تجريبي (ليس في الإنتاج)';

  @override
  String get locationRealGps => 'GPS حقيقي';

  @override
  String get locationAtStore => 'افترض أنني في المتجر';

  @override
  String get locationFarAway => 'افترض أنني على بعد 550 م';

  @override
  String get demoStoresHint =>
      'مع GPS الحقيقي، توضع المتاجر التجريبية حول موقعك.';

  @override
  String get demoStoresHere => 'انقل المتاجر التجريبية إلى موقعي';

  @override
  String get demoStoresMoved => 'تم نقل المتاجر التجريبية إلى موقعك.';

  @override
  String get testCrash => 'إرسال تقرير عطل تجريبي';

  @override
  String get testCrashSent =>
      'تم إرسال العطل التجريبي. سيظهر في Sentry خلال دقيقة.';

  @override
  String get crashKeyMissing =>
      'مفتاح تقارير الأعطال (Sentry DSN) غير مضبوط في هذا الإصدار.';

  @override
  String appVersion(String version, String env) {
    return 'الإصدار $version ($env)';
  }

  @override
  String get errorGeneric => 'حدث خطأ ما. اسحب للأسفل للمحاولة مرة أخرى.';

  @override
  String get sessionExpired => 'انتهت جلستك. يرجى تسجيل الدخول مرة أخرى.';

  @override
  String get tryAgain => 'حاول مرة أخرى';
}
