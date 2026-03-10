# Flutter recommends keeping these rules when enabling minify/shrink.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.**

# Keep model classes used by JSON serialization if reflection is used.
-keepclassmembers class ** {
    @com.google.gson.annotations.SerializedName <fields>;
}
