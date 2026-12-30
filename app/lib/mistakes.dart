// The mistakes log: every word said wrong, kept on the phone.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layout.dart';

const _key = 'mistakeLog';

Map<String, dynamic> _load(SharedPreferences p) =>
    jsonDecode(p.getString(_key) ?? '{}') as Map<String, dynamic>;

Future<void> logMistake(Ayah ayah, int word, String text, int page) async {
  final p = await SharedPreferences.getInstance();
  final log = _load(p);
  final k = '${ayah.surah}:${ayah.number}:$word';
  log[k] = {
    's': ayah.surah,
    'a': ayah.number,
    't': text,
    'p': page,
    'n': ((log[k]?['n'] ?? 0) as int) + 1,
    'd': DateTime.now().toIso8601String().substring(0, 10),
  };
  await p.setString(_key, jsonEncode(log));
}

/// Pops with the page index of the mistake that was tapped.
class MistakesScreen extends StatefulWidget {
  final Mushaf mushaf;
  final SharedPreferences prefs;
  const MistakesScreen({super.key, required this.mushaf, required this.prefs});

  @override
  State<MistakesScreen> createState() => _MistakesScreenState();
}

class _MistakesScreenState extends State<MistakesScreen> {
  Future<void> _mastered(String k) async {
    final log = _load(widget.prefs)..remove(k);
    await widget.prefs.setString(_key, jsonEncode(log));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final items = _load(widget.prefs).entries.toList()
      ..sort((x, y) => (y.value['n'] as int).compareTo(x.value['n'] as int));
    final names = {for (final s in widget.mushaf.surahs) s.number: s.nameAr};
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('سجل الأخطاء')),
        body: items.isEmpty
            ? const Center(child: Text('لا توجد أخطاء مسجلة'))
            : ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final m = items[i].value;
                  return ListTile(
                    title: Text(
                      '${m['t']}',
                      style: const TextStyle(fontSize: 22),
                    ),
                    subtitle: Text(
                      'سورة ${names[m['s']]} • الآية ${m['a']} • '
                      '${m['n']} مرة • ${m['d']}',
                    ),
                    trailing: IconButton(
                      tooltip: 'أتقنته',
                      icon: const Icon(Icons.check_circle_outline),
                      onPressed: () => _mastered(items[i].key),
                    ),
                    onTap: () => Navigator.of(context).pop(m['p'] as int),
                  );
                },
              ),
      ),
    );
  }
}
