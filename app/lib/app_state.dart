import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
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
  Store _store = DemoStore();
  final DemoStore _demo = DemoStore();
  User? user;

  /// Besitzer (Admin): Konto, das die Besucherzahlen lesen darf – wie auf der Webseite
  bool owner = false;
  String? _ownerChecked;

  /// Admin-Demo: zeigt die App so wie bei Leuten ohne Abo (frisch heruntergeladen)
  bool demoPref = false;
  bool get adminDemo => owner && demoPref;

  /// Was gerade angezeigt wird (im Admin-Demo die Beispiel-Sammlung)
  Store get store => adminDemo ? _demo : _store;

  /// Die echte Sammlung (auch während des Admin-Demos)
  Store get realStore => _store;
  int aboUntil = 0;
  String aboProduct = '';
  bool ready = false;
  StreamSubscription<User?>? _auth;

  bool get cloudAvailable => NexusFirebase.configured;
  bool get aboActive => aboUntil > DateTime.now().millisecondsSinceEpoch;

  bool get premium {
    final s = _store;
    if (s is CloudStore) return s.early || s.premAbo || aboActive;
    return aboActive;
  }

  /// Darf etwas angelegt / geändert werden?
  bool get canEdit => premium && store is! DemoStore;

  Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    aboUntil = p.getInt('abo_until') ?? 0;
    aboProduct = p.getString('abo_product') ?? '';
    demoPref = p.getBool('own_demo') ?? false;
    _store.addListener(notifyListeners);
    _demo.addListener(notifyListeners);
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
    final old = _store;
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
      _store = next;
      _store.addListener(notifyListeners);
    }
    if (u == null) {
      owner = false;
      _ownerChecked = null;
    } else if (_ownerChecked != u.uid) {
      _ownerChecked = u.uid;
      _checkOwner();
    }
    notifyListeners();
  }

  /// Besitzer erkennen: nur das Besitzer-Konto darf die Besucherzahlen (visits) lesen
  Future<void> _checkOwner() async {
    try {
      await FirebaseFirestore.instance.collection('visits').limit(1).get(const GetOptions(source: Source.server));
      owner = true;
    } catch (_) {
      owner = false;
    }
    notifyListeners();
  }

  Future<void> setDemo(bool on) async {
    demoPref = on;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('own_demo', on);
  }

  /// Abo aus der App (Apple) – gilt auf diesem Gerät, mit Konto auch in der Cloud
  Future<void> setAbo({required int until, required String product}) async {
    aboUntil = until;
    aboProduct = product;
    final p = await SharedPreferences.getInstance();
    await p.setInt('abo_until', until);
    await p.setString('abo_product', product);
    final s = _store;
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
