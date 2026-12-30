import 'dart:js_interop';

@JS('location.reload')
external void _reload();

/// Im Browser die Seite neu laden, damit auch eine neue Version der Testseite geladen wird.
void reloadPage() => _reload();
