// Khatma: read the whole Quran page by page and see how far you got.
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layout.dart';
import 'night.dart';
import 'ward.dart';

const _done = 'khatmaDone'; // pages finished in this khatma
const _count = 'khatmaCount'; // khatmas finished
const _green = Color(0xFF0F3D2E);
const _gold = Color(0xFFD4AF37);

class KhatmaScreen extends StatefulWidget {
  final Mushaf mushaf;
  final SharedPreferences prefs;
  const KhatmaScreen({super.key, required this.mushaf, required this.prefs});

  @override
  State<KhatmaScreen> createState() => _KhatmaScreenState();
}

class _KhatmaScreenState extends State<KhatmaScreen> {
  int get done =>
      (widget.prefs.getInt(_done) ?? 0).clamp(0, widget.mushaf.pages.length);

  Future<void> _read() async {
    final total = widget.mushaf.pages.length;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _KhatmaReader(
          mushaf: widget.mushaf,
          prefs: widget.prefs,
          start: done.clamp(0, total - 1),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _restart() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        content: const Text(
          'هل تريد بدء ختمة جديدة من أول المصحف؟',
          textDirection: TextDirection.rtl,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('لا'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('نعم'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (done == widget.mushaf.pages.length) {
      await widget.prefs.setInt(
        _count,
        (widget.prefs.getInt(_count) ?? 0) + 1,
      );
    }
    await widget.prefs.setInt(_done, 0);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.mushaf.pages.length;
    final finished = done == total;
    const light = TextStyle(color: Colors.white, fontSize: 19);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _green,
        appBar: AppBar(
          backgroundColor: _green,
          foregroundColor: _gold,
          title: const Text('الختمة'),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                SizedBox.square(
                  dimension: 210,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: done / total,
                        strokeWidth: 14,
                        color: _gold,
                        backgroundColor: Colors.white12,
                      ),
                      Center(
                        child: Text(
                          '${(done * 100 / total).floor()}%',
                          style: const TextStyle(color: _gold, fontSize: 48),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Text('أتممت $done من $total صفحة', style: light),
                const SizedBox(height: 8),
                Text(
                  finished
                      ? 'مبارك إتمام الختمة، تقبّل الله منك'
                      : 'بقي ${total - done} صفحة',
                  style: light,
                ),
                const SizedBox(height: 8),
                Text(
                  'الختمات السابقة: ${widget.prefs.getInt(_count) ?? 0}',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 32),
                if (!finished)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: _green,
                      minimumSize: const Size(240, 56),
                    ),
                    onPressed: _read,
                    icon: const Icon(Icons.auto_stories),
                    label: Text(done == 0 ? 'ابدأ الختمة' : 'تابع القراءة'),
                  ),
                TextButton(
                  onPressed: done == 0 ? null : _restart,
                  child: const Text(
                    'ختمة جديدة',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KhatmaReader extends StatefulWidget {
  final Mushaf mushaf;
  final SharedPreferences prefs;
  final int start;
  const _KhatmaReader({
    required this.mushaf,
    required this.prefs,
    required this.start,
  });

  @override
  State<_KhatmaReader> createState() => _KhatmaReaderState();
}

class _KhatmaReaderState extends State<_KhatmaReader> {
  late final _pager = PageController(initialPage: widget.start);
  late int _page = widget.start;

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  Future<void> _finishPage() async {
    final read = widget.prefs.getInt(_done) ?? 0;
    if (_page + 1 > read) await widget.prefs.setInt(_done, _page + 1);
    await recordWardPage(widget.prefs); // counts toward today's ward too
    if (!mounted) return;
    if (_page + 1 == widget.mushaf.pages.length) {
      Navigator.of(context).pop();
    } else {
      _pager.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.mushaf.pages.length;
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF121212) : Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pager,
                reverse: true, // right-to-left like a printed mushaf
                itemCount: total,
                onPageChanged: (p) => setState(() => _page = p),
                itemBuilder: (context, i) => Center(
                  child: NightDim(child: AspectRatio(
                    aspectRatio: widget.mushaf.aspect,
                    child: Image.asset(
                      'assets/pages/${widget.mushaf.pages[i].image}',
                      fit: BoxFit.fill,
                    ),
                  )),
                ),
              ),
            ),
            Container(
              color: _green,
              padding: const EdgeInsets.all(8),
              child: Row(
                textDirection: TextDirection.rtl,
                children: [
                  const BackButton(color: _gold),
                  Expanded(
                    child: Text(
                      'صفحة ${_page + 1} من $total',
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: _green,
                    ),
                    onPressed: _finishPage,
                    child: const Text('أتممت الصفحة'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
