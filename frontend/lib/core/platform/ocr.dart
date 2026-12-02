import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// On-device OCR with ML Kit, Latin script (PRD F-06 AC1). Images never leave the phone.
abstract final class Ocr {
  static Future<String> readText(List<String> paths) async {
    final recognizer = TextRecognizer();
    try {
      final parts = <String>[];
      for (final p in paths) {
        parts.add(
          (await recognizer.processImage(InputImage.fromFilePath(p))).text,
        );
      }
      return parts.where((t) => t.trim().isNotEmpty).join('\n\n');
    } finally {
      await recognizer.close();
    }
  }
}
