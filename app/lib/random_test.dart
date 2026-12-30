// Random test: an ayah is shown, and the student carries on from it.
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'layout.dart';

/// Pops with (page index, ayah index on that page).
class RandomTestScreen extends StatefulWidget {
  final Mushaf mushaf;
  const RandomTestScreen({super.key, required this.mushaf});

  @override
  State<RandomTestScreen> createState() => _RandomTestScreenState();
}

class _RandomTestScreenState extends State<RandomTestScreen> {
  int _from = 0, _to = 0;

  @override
  void initState() {
    super.initState();
    _from = _to = widget.mushaf.surahs.last.number;
  }

  void _start() {
    final low = min(_from, _to), high = max(_from, _to);
    // not the last ayah of a page: there must be something to carry on with
    final choices = <(int, int)>[
      for (final page in widget.mushaf.pages)
        for (var i = 0; i + 1 < page.ayahs.length; i++)
          if (page.ayahs[i].surah >= low && page.ayahs[i].surah <= high)
            (page.index, i),
    ];
    if (choices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر مجالًا أوسع من السور')),
      );
      return;
    }
    Navigator.of(context).pop(choices[Random().nextInt(choices.length)]);
  }

  Widget _pick(String label, int value, ValueChanged<int> set) => ListTile(
    title: Text(label),
    trailing: DropdownButton<int>(
      value: value,
      items: [
        for (final s in widget.mushaf.surahs)
          DropdownMenuItem(value: s.number, child: Text(s.nameAr)),
      ],
      onChanged: (v) => setState(() => set(v!)),
    ),
  );

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text('اختبار عشوائي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _pick('من سورة', _from, (v) => _from = v),
          _pick('إلى سورة', _to, (v) => _to = v),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'ستظهر لك آية من محفوظك، فاضغط الميكروفون وأكمل من بعدها.',
            ),
          ),
          FilledButton.icon(
            onPressed: _start,
            icon: const Icon(Icons.shuffle),
            label: const Text('ابدأ الاختبار'),
          ),
        ],
      ),
    ),
  );
}
