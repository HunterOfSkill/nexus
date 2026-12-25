import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cloud_store.dart';
import 'demo_store.dart';
import 'firebase_options.dart';
import 'local_store.dart';
import 'store.dart';

/// Wer sieht was:
///  - ohne Abo: Demo mit erfundenen Beispielen (nur ansehen)
///  - mit Abo, ohne Konto: eigene Sammlung nur auf diesem Gerät (keine Synchronisierung)
///  - mit Nexus-Konto (freiwillig): Sammlung in der Cloud, auf allen Geräten gleich.
///    Konten von vor dem Store-Start sind dauerhaft Premium, sonst braucht auch das Konto ein Abo.
class AppState extends ChangeNotifier {
  Store store = DemoStore();
  User? user;
  int aboUntil = 0;
  String aboProduct = '';
  bool ready = false;
  StreamSubscription<User?>? _auth;

  bool get cloudAvailable => NexusFirebase.configured;
  bool get aboActive => aboUntil > DateTime.now().millisecondsSinceEpoch;

  bool get premium {
    final s = store;
    if (s is CloudStore) return s.early || s.premAbo || aboActive;
    return aboActive;
  }

  /// Darf etwas angelegt / geändert werden?
  bool get canEdit => premium && store is! DemoStore;

  Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    aboUntil = p.getInt('abo_until') ?? 0;
    aboProduct = p.getString('abo_product') ?? '';
    store.addListener(notifyListeners);
    if (cloudAvailable) {
      _auth = FirebaseAuth.instance.authStateChanges().listen((u) {
        user = u;
        _pick();
      });
    }
    _pick();
    ready = true;
    notifyListeners();
  }

  void _pick() {
    final old = store;
    Store next;
    final u = user;
    if (u != null) {
      next = (old is CloudStore && old.user.uid == u.uid) ? old : CloudStore(u);
    } else if (aboActive) {
      next = old is LocalStore ? old : LocalStore();
    } else {
      next = old is DemoStore ? old : DemoStore();
    }
    if (!identical(next, old)) {
      old.removeListener(notifyListeners);
      old.dispose();
      store = next;
      store.addListener(notifyListeners);
    }
    notifyListeners();
  }

  /// Abo aus der App (Apple) – gilt auf diesem Gerät, mit Konto auch in der Cloud
  Future<void> setAbo({required int until, required String product}) async {
    aboUntil = until;
    aboProduct = product;
    final p = await SharedPreferences.getInstance();
    await p.setInt('abo_until', until);
    await p.setString('abo_product', product);
    final s = store;
    if (s is CloudStore) await s.savePremium(active: until > DateTime.now().millisecondsSinceEpoch, until: until, product: product);
    _pick();
  }

  Future<void> signOut() async {
    if (cloudAvailable) await FirebaseAuth.instance.signOut();
  }

  @override
  void dispose() {
    _auth?.cancel();
    super.dispose();
  }
}
