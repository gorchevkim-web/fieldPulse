# R8 rules for the release build.
# Flutter's own rules are added automatically by the Flutter Gradle plugin.

# Keep line numbers so stack traces in Sentry point to the right line.
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# WorkManager background sync: workers are created by reflection.
-keep class * extends androidx.work.ListenableWorker { <init>(...); }
-keep class dev.fluttercommunity.workmanager.** { *; }

# flutter_secure_storage uses the Android Keystore through reflection-free APIs, but keep its
# cipher classes stable across versions so stored tokens stay readable after an update.
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# Sentry: keep names it needs to symbolicate.
-keep class io.sentry.** { *; }
-dontwarn io.sentry.**

# Play Core (deferred components) is referenced by Flutter but not used by this app.
-dontwarn com.google.android.play.core.**
