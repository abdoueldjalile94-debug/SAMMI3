// The home screen: where you stopped, and every feature one tap away.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'khatma.dart';
import 'ward.dart';
import 'layout.dart';
import 'main.dart';
import 'settings.dart';
import 'update.dart';

const _green = Color(0xFF0F3D2E);
const _green2 = Color(0xFF1A6048);
const _gold = Color(0xFFD4AF37);
const _lightGold = Color(0xFFF1D57E);

class HomeScreen extends StatefulWidget {
  final Mushaf mushaf;
  final SharedPreferences prefs;
  const HomeScreen({super.key, required this.mushaf, required this.prefs});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) checkForUpdate(context);
    });
  }

  Future<void> _push(Widget screen) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    // the reader is full screen: bring the system bars back
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    if (mounted) setState(() {});
  }

  void _reader([String? start]) => _push(
    ReaderScreen(mushaf: widget.mushaf, prefs: widget.prefs, start: start),
  );

  void _khatma() =>
      _push(KhatmaScreen(mushaf: widget.mushaf, prefs: widget.prefs));

  Widget _badge(IconData icon, [double size = 48]) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size / 3),
      gradient: const LinearGradient(colors: [_green2, _green]),
    ),
    child: Icon(icon, color: _lightGold, size: size / 2),
  );

  Widget _card(IconData icon, String title, String sub, VoidCallback onTap) =>
      Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _badge(icon),
                FittedBox(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(sub, maxLines: 1, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final pages = widget.mushaf.pages;
    final at = (widget.prefs.getInt('page') ?? 0).clamp(0, pages.length - 1);
    final names = {for (final s in widget.mushaf.surahs) s.number: s.nameAr};
    final percent =
        ((widget.prefs.getInt('khatmaDone') ?? 0) * 100 / pages.length).floor();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(
                22,
                MediaQuery.viewPaddingOf(context).top + 24,
                22,
                28,
              ),
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(34),
                ),
                gradient: LinearGradient(colors: [_green2, _green]),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'السلام عليكم',
                          style: TextStyle(
                            color: _lightGold,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'راجع وردك اليوم، بارك الله فيك',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset('assets/logo.png', width: 60),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Card(
                    elevation: 4,
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: _badge(Icons.auto_stories, 56),
                      title: Text(
                        'سورة ${names[pages[at].ayahs.first.surah]}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text('تابع من حيث توقفت • صفحة ${at + 1}'),
                      trailing: const Icon(Icons.chevron_right, color: _gold),
                      onTap: _reader,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GridView.count(
                    crossAxisCount: 2,
                    childAspectRatio: 1.15,
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _card(
                        Icons.mic,
                        'التسميع',
                        'اقرأ ونصحح لك',
                        () => _reader('recite'),
                      ),
                      _card(
                        Icons.donut_large,
                        'الختمة',
                        'أتممت $percent%',
                        _khatma,
                      ),
                      _card(
                        Icons.shuffle,
                        'اختبار عشوائي',
                        'أكمل بعد الآية',
                        () => _reader('test'),
                      ),
                      _card(
                        Icons.history_edu,
                        'سجل الأخطاء',
                        'راجع مواضع ضعفك',
                        () => _reader('mistakes'),
                      ),
                      _card(
                        Icons.today,
                        'الورد اليومي',
                        'حدد ورد الحفظ أو القراءة',
                        () => _push(WardScreen(prefs: widget.prefs)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          indicatorColor: _gold.withValues(alpha: 0.35),
          onDestinationSelected: (i) {
            if (i == 1) _reader('surahs');
            if (i == 2) _reader('recite');
            if (i == 3) _khatma();
            if (i == 4) _push(SettingsScreen(mushaf: widget.mushaf));
          },
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'الرئيسية'),
            NavigationDestination(icon: Icon(Icons.list), label: 'السور'),
            NavigationDestination(icon: Icon(Icons.mic), label: 'التسميع'),
            NavigationDestination(
              icon: Icon(Icons.menu_book),
              label: 'الختمة',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view),
              label: 'المزيد',
            ),
          ],
        ),
      ),
    );
  }
}
