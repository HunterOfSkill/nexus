import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Texterkennung direkt auf dem iPhone (Apple/Google ML Kit, ohne Internet)
Future<String> ocrFile(String path) async {
  final r = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final t = await r.processImage(InputImage.fromFilePath(path));
    return t.text;
  } finally {
    await r.close();
  }
}

const ocrAvailable = true;
