import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../nx_ui.dart' show NxBackground;

import '../main.dart' show gold;

/// Anmelden / Registrieren / Passwort vergessen – dieselben Konten wie auf der Webseite
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _mail = TextEditingController();
  final _pw = TextEditingController();
  final _pwFocus = FocusNode();

  @override
  void dispose() {
    _mail.dispose();
    _pw.dispose();
    _pwFocus.dispose();
    super.dispose();
  }
  bool _reg = false, _busy = false;
  String? _err, _info;

  String _msg(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Diese E-Mail-Adresse ist ungültig.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-Mail oder Passwort stimmt nicht.';
      case 'email-already-in-use':
        return 'Mit dieser E-Mail gibt es schon ein Konto. Bitte anmelden.';
      case 'weak-password':
        return 'Das Passwort ist zu kurz (mindestens 6 Zeichen).';
      case 'too-many-requests':
        return 'Zu viele Versuche. Bitte kurz warten.';
      case 'network-request-failed':
        return 'Keine Internetverbindung.';
      case 'operation-not-allowed':
      case 'admin-restricted-operation':
        return 'Registrieren ist gerade nicht möglich.';
      default:
        return 'Das hat nicht geklappt (${e.code}).';
    }
  }

  Future<void> _go() async {
    setState(() {
      _busy = true;
      _err = null;
      _info = null;
    });
    try {
      final a = FirebaseAuth.instance;
      if (_reg) {
        await a.createUserWithEmailAndPassword(email: _mail.text.trim(), password: _pw.text);
      } else {
        await a.signInWithEmailAndPassword(email: _mail.text.trim(), password: _pw.text);
      }
      if (mounted && Navigator.canPop(context)) Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      setState(() => _err = _msg(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    if (_mail.text.trim().isEmpty) {
      setState(() => _err = 'Gib zuerst deine E-Mail-Adresse ein.');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: _mail.text.trim());
      setState(() {
        _err = null;
        _info = 'Wir haben dir eine E-Mail zum Zurücksetzen geschickt.';
      });
    } on FirebaseAuthException catch (e) {
      setState(() => _err = _msg(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return NxBackground(
      cat: 'alle',
      scrim: .45,
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(24, 8, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: 20),
                Text('NEXUS', textAlign: TextAlign.center, style: TextStyle(fontSize: 46, fontWeight: FontWeight.w800, letterSpacing: 6, color: gold)),
                const Text("The Collector's App", textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.white70)),
                const SizedBox(height: 36),
                SegmentedButton<bool>(
                  segments: const [ButtonSegment(value: false, label: Text('Anmelden')), ButtonSegment(value: true, label: Text('Registrieren'))],
                  selected: {_reg},
                  onSelectionChanged: (s) => setState(() {
                    _reg = s.first;
                    _err = null;
                  }),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _mail,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.username, AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'E-Mail'),
                  onSubmitted: (_) => _pwFocus.requestFocus(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pw,
                  focusNode: _pwFocus,
                  obscureText: true,
                  textInputAction: TextInputAction.go,
                  autocorrect: false,
                  enableSuggestions: false,
                  onTap: () => _pwFocus.requestFocus(),
                  autofillHints: [_reg ? AutofillHints.newPassword : AutofillHints.password],
                  decoration: const InputDecoration(labelText: 'Passwort'),
                  onSubmitted: (_) => _go(),
                ),
                if (_err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_err!, style: const TextStyle(color: Color(0xFFFF7A6E)))),
                if (_info != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_info!, style: const TextStyle(color: Color(0xFF7FE0A0)))),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _busy ? null : _go,
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), backgroundColor: gold, foregroundColor: Colors.black),
                  child: Text(_busy ? 'Einen Moment …' : (_reg ? 'Konto erstellen' : 'Anmelden'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                if (!_reg) TextButton(onPressed: _reset, child: const Text('Passwort vergessen?')),
                if (_reg)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('Mit einem Konto wird deine Sammlung auf allen Geräten synchronisiert. Eigene Einträge brauchen ein Premium-Abo.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
                  ),
                const SizedBox(height: 18),
                const Text('Nexus App · V2.2.1', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12)),
              ]),
              ),
            ),
          ),
        ),
      ),
    ));
  }
}
