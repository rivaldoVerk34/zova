# ============================================================
# ZOVA — ProGuard / R8 Rules pour Release Android
# ============================================================

# ------------------------------------------------------------
# 1. Flutter Framework Keep Rules
# ------------------------------------------------------------
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.provider.** { *; }
-keep class io.flutter.plugins.** { *; }

# ------------------------------------------------------------
# 2. Agora RTC Engine & Live Streaming
# ------------------------------------------------------------
-keep class io.agora.** { *; }
-dontwarn io.agora.**

# ------------------------------------------------------------
# 3. FFmpeg Kit Flutter
# ------------------------------------------------------------
-keep class com.arthenica.ffmpegkit.** { *; }
-dontwarn com.arthenica.ffmpegkit.**

# ------------------------------------------------------------
# 4. Google MLKit & Face Detection
# ------------------------------------------------------------
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.vision.** { *; }
-dontwarn com.google.mlkit.**

# ------------------------------------------------------------
# 5. Firebase & Push Notifications
# ------------------------------------------------------------
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# ------------------------------------------------------------
# 6. Socket.IO & OkHttp
# ------------------------------------------------------------
-keep class io.socket.** { *; }
-keep class io.engineio.** { *; }
-dontwarn io.socket.**
-dontwarn io.engineio.**

# ------------------------------------------------------------
# 7. Serialisation JSON
# ------------------------------------------------------------
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}
