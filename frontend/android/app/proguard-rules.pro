# google_mlkit_text_recognition references the Chinese, Devanagari, Japanese and
# Korean recognizers; CekDulu bundles only the Latin one (Indonesian text), so
# those classes are absent on purpose. Without these lines R8 fails the release build.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
