import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'app_state.dart';

/// Premium-Abo über Apple (in_app_purchase). Produkte in App Store Connect, eine Abo-Gruppe „Nexus Premium“:
///   de.hunterofskill.nexus.monthly (0,99 € / Monat) · de.hunterofskill.nexus.yearly (9,99 € / Jahr)
/// Der Abo-Stand wird auf dem Gerät gemerkt; mit Nexus-Konto zusätzlich in der Sammlung (cats/nx_prem).
class Iap extends ChangeNotifier {
  static const monthly = 'de.hunterofskill.nexus.monthly';
  static const yearly = 'de.hunterofskill.nexus.yearly';
  InAppPurchase get _iap => InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  AppState? app;
  Map<String, ProductDetails> products = {};
  bool available = false;
  bool busy = false;
  String? message;

  Future<void> init() async {
    if (kIsWeb) return; // Web-Vorschau: Käufe gibt es nur in der iPhone-App
    _sub ??= _iap.purchaseStream.listen(_onPurchases, onError: (e) {
      busy = false;
      message = 'Kauf fehlgeschlagen: $e';
      notifyListeners();
    });
    try {
      available = await _iap.isAvailable();
      if (available) {
        final r = await _iap.queryProductDetails({monthly, yearly});
        products = {for (final p in r.productDetails) p.id: p};
      }
    } catch (_) {}
    notifyListeners();
    // Abo läuft bald ab oder ist abgelaufen → still bei Apple nachfragen, ob es sich verlängert hat
    final a = app;
    if (available && a != null && a.aboProduct.isNotEmpty && a.aboUntil < DateTime.now().millisecondsSinceEpoch + 3 * 86400000) {
      _silent = true;
      try {
        await _iap.restorePurchases();
      } catch (_) {}
      Future.delayed(const Duration(seconds: 8), () => _silent = false);
    }
  }

  bool _silent = false;

  String price(String id) => products[id]?.price ?? (id == monthly ? '0,99 €' : '9,99 €');

  Future<void> buy(String id) async {
    message = null;
    final p = products[id];
    if (p == null) {
      message = 'Das Abo ist gerade nicht verfügbar. Bitte später nochmal versuchen.';
      notifyListeners();
      return;
    }
    busy = true;
    notifyListeners();
    try {
      await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: p));
    } catch (e) {
      busy = false;
      message = 'Kauf fehlgeschlagen: $e';
      notifyListeners();
    }
  }

  Future<void> restore() async {
    message = null;
    busy = true;
    notifyListeners();
    try {
      await _iap.restorePurchases();
    } catch (_) {}
    Future.delayed(const Duration(seconds: 6), () {
      if (busy) {
        busy = false;
        message ??= 'Kein aktives Abo gefunden.';
        notifyListeners();
      }
    });
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.status == PurchaseStatus.pending) continue;
      if (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored) {
        // Laufzeit grob aus dem Kaufdatum (Verlängerungen kommen als neue Käufe an)
        final t = int.tryParse(p.transactionDate ?? '') ?? DateTime.now().millisecondsSinceEpoch;
        final days = p.productID == yearly ? 366 : 32;
        final until = t + days * 86400000;
        if (until > DateTime.now().millisecondsSinceEpoch) {
          await app?.setAbo(until: until, product: p.productID);
          if (!_silent) message = 'Danke! Premium ist jetzt aktiv.';
        }
      } else if (p.status == PurchaseStatus.error) {
        message = 'Kauf fehlgeschlagen: ${p.error?.message ?? ''}';
      }
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
      busy = false;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
