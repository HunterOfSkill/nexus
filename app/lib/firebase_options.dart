import 'package:firebase_core/firebase_core.dart';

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
  static bool get configured => !iosApiKey.startsWith('IOS_') && !iosAppId.startsWith('IOS_');

  static FirebaseOptions get ios => const FirebaseOptions(
        apiKey: iosApiKey,
        appId: iosAppId,
        messagingSenderId: senderId,
        projectId: projectId,
        storageBucket: bucket,
        iosBundleId: 'de.hunterofskill.nexus',
      );
}
