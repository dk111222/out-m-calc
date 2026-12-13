# MyScript loads recognition classes and resources by name.
-keep class com.myscript.** { *; }
-dontwarn com.myscript.**

# The restore-credential bridge and backup agent are reached from the manifest
# and a method channel, which R8 does not follow on its own.
-keep class com.ga.math.RestoreCredentials { *; }
-keep class com.ga.math.RestoreBackupAgent { *; }
