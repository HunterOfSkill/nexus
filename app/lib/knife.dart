/// § 42a WaffG – dieselbe Regel wie auf der Webseite (nx42a): leitet aus den Angaben ab, ob ein Messer
/// geführt werden darf. Ergebnis: 'ja' (konform), 'nein' (Führverbot), 'verbot' (verbotener Gegenstand) oder null (unklar).
String katNorm(String? s) {
  var t = (s ?? '').toLowerCase();
  const map = {
    'ä': 'a', 'ö': 'o', 'ü': 'u', 'ß': 'ss', 'é': 'e', 'è': 'e', 'ê': 'e', 'á': 'a', 'à': 'a', 'â': 'a',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'í': 'i', 'ì': 'i', 'î': 'i', 'ú': 'u', 'ù': 'u', 'û': 'u', 'ç': 'c', 'ñ': 'n',
  };
  map.forEach((k, v) => t = t.replaceAll(k, v));
  return t.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

String? nx42a(String name, Map<String, String> d, {String typText = ''}) {
  final all = katNorm([name, typText, d['oeff'] ?? '', d['arret'] ?? ''].join(' '));
  if (RegExp(r'springmesser|switchblade|\botf\b|out the front|automatikmesser|fallmesser|butterfly|balisong|faustmesser|push dagger').hasMatch(all)) {
    return 'verbot';
  }
  if (RegExp(r'\b(dolch|dagger|bajonett|bayonet|schwert|sword|sabel|sabre|saber|katana)\b').hasMatch(all)) return 'nein';
  final l = double.tryParse((d['laenge'] ?? '').replaceAll(',', '.'));
  final bauart = d['bauart'] ?? '';
  final typ = d['typ'] ?? '';
  final fixed = bauart.isNotEmpty ? RegExp(r'^(fest|full|steck)$').hasMatch(bauart) : (typ == 'fest' || typ == 'kueche');
  final fold = bauart.isNotEmpty ? bauart == 'klapp' : typ == 'tasche';
  if (fixed) return (l != null && l > 0) ? (l > 120 ? 'nein' : 'ja') : null;
  if (!fold) return null;
  final oe = katNorm(d['oeff']);
  final ar = katNorm(d['arret']);
  bool? one;
  bool? lock;
  if (RegExp(r'einhandmesser').hasMatch(all)) {
    one = true;
  } else if (RegExp(r'zweihandmesser').hasMatch(all)) {
    one = false;
  }
  if (one == null && oe.isNotEmpty) {
    if (RegExp(r'daumen|thumb|flipper|einhand|one ?hand|hole|scheibe|disc|stud|wave|assist|feder').hasMatch(oe)) {
      one = true;
    } else if (RegExp(r'nagel|nail|zweihand|two ?hand').hasMatch(oe)) {
      one = false;
    }
  }
  if (ar.isNotEmpty) {
    lock = !RegExp(r'^(kein|keine|ohne|none|no|nein)\b|slip ?joint|friction|reibung|ruckenfeder|back ?spring').hasMatch(ar);
  }
  if (one == false || lock == false) return 'ja';
  if (one == true && lock == true) return 'nein';
  return null;
}
