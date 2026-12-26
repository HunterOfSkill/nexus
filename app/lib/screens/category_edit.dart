import 'package:flutter/material.dart';

import '../catalog.dart';
import '../store.dart';
import '../nx_ui.dart' show NxBackground;

/// Eigene Kategorie anlegen oder ändern (Premium) – gleiches Format wie die Webseite
class CategoryEdit extends StatefulWidget {
  const CategoryEdit({super.key, required this.store, this.edit});
  final Store store;
  final NxCategory? edit;
  @override
  State<CategoryEdit> createState() => _CategoryEditState();
}

class _CategoryEditState extends State<CategoryEdit> {
  late final TextEditingController name = TextEditingController(text: widget.edit?.name ?? '');
  late final TextEditingController single = TextEditingController(text: '${widget.edit?.doc?['s'] ?? ''}');
  late Color color = widget.edit?.color ?? hexColor(palette.first);
  late final List<TextEditingController> fields = [
    for (final f in widget.edit?.fields.where((f) => f.key != 'preis') ?? const <Field>[]) TextEditingController(text: f.label),
    TextEditingController(),
  ];
  bool busy = false;

  Future<void> _save() async {
    if (name.text.trim().isEmpty) return;
    setState(() => busy = true);
    try {
      await widget.store.saveCustomCat(id: widget.edit?.key, name: name.text, singular: single.text, color: color, fieldLabels: fields.map((f) => f.text).toList());
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Speichern fehlgeschlagen: $e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return NxBackground(
      cat: 'alle',
      scrim: .45,
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(widget.edit == null ? 'Neue Kategorie' : 'Kategorie bearbeiten'),
        actions: [TextButton(onPressed: busy ? null : _save, child: const Text('Speichern'))],
      ),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Name (Mehrzahl), z. B. Vögel')),
        const SizedBox(height: 12),
        TextField(controller: single, decoration: const InputDecoration(labelText: 'Einzahl für „… hinzufügen“, z. B. Vogel')),
        const SizedBox(height: 16),
        const Text('Farbe', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 8),
        Wrap(spacing: 10, children: [
          for (final p in palette)
            GestureDetector(
              onTap: () => setState(() => color = hexColor(p)),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(shape: BoxShape.circle, color: hexColor(p), border: Border.all(color: colorHex(color) == p ? Colors.white : Colors.transparent, width: 3)),
              ),
            ),
        ]),
        const SizedBox(height: 18),
        const Text('Eigenschaften (z. B. Art, Herkunft, Größe)', style: TextStyle(color: Colors.white70)),
        for (var i = 0; i < fields.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: TextField(
              controller: fields[i],
              decoration: InputDecoration(labelText: 'Eigenschaft ${i + 1}'),
              onChanged: (_) {
                if (i == fields.length - 1 && fields[i].text.isNotEmpty && fields.length < 12) setState(() => fields.add(TextEditingController()));
              },
            ),
          ),
        const SizedBox(height: 8),
        const Text('„Preis (€)“ ist immer dabei.', style: TextStyle(color: Colors.white54, fontSize: 12)),
      ]),
    ));
  }
}
