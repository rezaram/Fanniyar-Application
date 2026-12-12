# Flutter
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Firebase
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }

# flutter_local_notifications
-keep class com.dexterous.** { *; }

# Gson (اگه استفاده می‌کنی)
-keep class com.google.gson.** { *; }
-keepattributes Signature
-keepattributes *Annotation*

# ⚡ نادیده گرفتن کلاس‌های Play Core (لازم نیستن)
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }