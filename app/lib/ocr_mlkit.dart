import 'package:nx_icon/nx_icon.dart';

/// Texterkennung direkt auf dem iPhone (Apple Vision, ohne Internet)
Future<String> ocrFile(String path) => NxIcon.ocr(path);

const ocrAvailable = true;
