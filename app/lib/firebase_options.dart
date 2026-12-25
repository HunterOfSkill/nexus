import 'package:firebase_core/firebase_core.dart';

/// Zugang zu Firebase (dasselbe Projekt wie die Webseite – gleiche Konten, gleiche Sammlung).
/// Die iOS-Werte stammen aus der Datei GoogleService-Info.plist der in Firebase registrierten iPhone-App.
/// Diese Werte sind nicht geheim.
class NexusFirebase {
  static const projectId = 'nexus-the-collectors-app';
  static const senderId = '214744434502';
  static const bucket = 'nexus-the-collectors-app.firebasestorage.app';

  // TODO(Tj): aus GoogleService-Info.plist übernehmen (API_KEY und GOOGLE_APP_ID)
  static const iosApiKey = 'IOS_API_KEY';
  static const iosAppId = 'IOS_APP_ID';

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
