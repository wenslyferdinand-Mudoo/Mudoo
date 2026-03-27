# Mudoo ProGuard Rules
# Keep audio service and media classes

# Flutter plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.google.firebase.** { *; }

# Audio Service
-keep class com.ryanheise.audioservice.** { *; }
-keep class com.ryanheise.just_audio.** { *; }

# Just Audio
-keep class com.ryanheise.just_audio.** { *; }
-dontwarn com.ryanheise.just_audio.**

# Audio Session
-keep class com.ryanheise.audio_session.** { *; }

# Media Metadata
-keep class com.mtechsoftware.media_metadata.** { *; }

# On Audio Query
-keep class com.lucasjosino.on_audio_query.** { *; }

# Permission Handler
-keep class com.baseflow.permissionhandler.** { *; }

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep constructors
-keepclassmembers class * {
    public <init>(...);
}

# Keep model classes
-keepclassmembers class ** {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Remove logging
-assumenosideeffects class android.util.Log {
    public static boolean isLoggable(java.lang.String, int);
    public static int v(...);
    public static int i(...);
    public static int w(...);
    public static int d(...);
    public static int e(...);
}

# Keep R classes
-keep class **.R$* { *; }
-keep class **.R { *; }
