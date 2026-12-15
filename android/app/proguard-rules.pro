# Flutter Wrapper & Engine
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**
-ignorewarnings

# flutter_local_notifications (Gson reflection for scheduled notifications)
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken

# local_auth / AndroidX Biometric
-keep class androidx.biometric.** { *; }
-keep class io.flutter.plugins.localauth.** { *; }

# Media / Audio / Video (ExoPlayer, Media3, just_audio, video_player, record)
-keep class com.ryanheise.** { *; }
-keep class androidx.media3.** { *; }
-keep class com.google.android.exoplayer2.** { *; }
-keep class com.llfbandit.record.** { *; }

# SQLite, File Picker, Share, Open File, Gal
-keep class com.tekartik.sqflite.** { *; }
-keep class com.mr.flutter.plugin.filepicker.** { *; }
-keep class dev.fluttercommunity.plus.** { *; }
-keep class com.crazecoder.openfile.** { *; }
-keep class studio.midoridesign.gal.** { *; }

# Google Sign-In v7 & AndroidX Credential Manager
-keep class io.flutter.plugins.googlesignin.** { *; }
-keep class androidx.credentials.** { *; }
-keep class com.google.android.libraries.identity.googleid.** { *; }

# Daeri Home Screen Widget
-keep class com.dimsseung.daeri.** { *; }
