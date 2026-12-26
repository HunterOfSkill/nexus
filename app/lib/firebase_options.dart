import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// Zugang zu Firebase (dasselbe Projekt wie die Webseite – gleiche Konten, gleiche Sammlung).
/// Die iOS-Werte stammen aus der Datei GoogleService-Info.plist der in Firebase registrierten iPhone-App.
/// Diese Werte sind nicht geheim.
class NexusFirebase {
  static const projectId = 'nexus-the-collectors-app';
  static const senderId = '214744434502';
  static const bucket = 'nexus-the-collectors-app.firebasestorage.app';

  // aus GoogleService-Info.plist (iOS-App „Nexus App“, de.hunterofskill.nexus)
  static const iosApiKey = 'AIzaSyDh2oiKRG1oRrB09BqgCefp3hQMZvSPb2k';
  static const iosAppId = '1:214744434502:ios:e8b4cec77cea1ab3b6c747';

  /// Erst wenn die echten Werte eingetragen sind, gibt es die (freiwillige) Anmeldung mit Nexus-Konto
  /// true, sobald Firebase wirklich gestartet ist (ohne Internet in der Web-Vorschau evtl. nicht)
  static bool ready = false;

  static bool get configured => !iosApiKey.startsWith('IOS_') && !iosAppId.startsWith('IOS_');

  /// Für die Web-Vorschau (hunterofskill.github.io/nexus/preview/) – dieselbe Web-App wie die Webseite
  static FirebaseOptions get web => const FirebaseOptions(
        apiKey: 'AIzaSyB0C0S3tDQpxhcIK9PBxsclQHjzkxmifoU',
        appId: '1:214744434502:web:d544d9ab99c18f08b6c747',
        messagingSenderId: senderId,
        projectId: projectId,
        authDomain: 'nexus-the-collectors-app.firebaseapp.com',
        storageBucket: bucket,
      );

  static FirebaseOptions get current => kIsWeb ? web : ios;

  static FirebaseOptions get ios => const FirebaseOptions(
        apiKey: iosApiKey,
        appId: iosAppId,
        messagingSenderId: senderId,
        projectId: projectId,
        storageBucket: bucket,
        iosBundleId: 'de.hunterofskill.nexus',
      );
}
