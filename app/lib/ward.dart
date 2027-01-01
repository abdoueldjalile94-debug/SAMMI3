// The daily ward: memorization (recite) or reading-only, with a reminder
// if it's not done by evening. Offline: a local notification scheduled
// each day, nothing sent over the network.
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'layout.dart';
import 'night.dart';

const _green = Color(0xFF0F3D2E);
const _green2 = Color(0xFF1A6048);
const _gold = Color(0xFFD4AF37);

const _kType = 'wardType'; // 'hifz' | 'qiraa' | '' (not set)
const _kPages = 'wardPages';
const _kDoneDate = 'wardDoneDate'; // yyyy-mm-dd of last day fully completed
const _kDoneToday = 'wardDoneCount';
const _kStreak = 'wardStreak';
const _kHour = 'wardHour'; // reminder hour, 24h

String _today() => DateTime.now().toIso8601String().substring(0, 10);

final _notifications = FlutterLocalNotificationsPlugin();

Future<void> initWardNotifications() async {
  tzdata.initializeTimeZones();
  await _notifications.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );
}

Future<void> _scheduleReminder(SharedPreferences prefs) async {
  await _notifications.cancel(7070);
  final type = prefs.getString(_kType) ?? '';
  if (type.isEmpty) return;
  final hour = prefs.getInt(_kHour) ?? 20;
  final now = tz.TZDateTime.now(tz.local);
  var when = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour);
  if (when.isBefore(now)) when = when.add(const Duration(days: 1));
  final title = type == 'hifz' ? 'وردك اليوم من الحفظ' : 'وردك اليوم من القراءة';
  await _notifications.zonedSchedule(
    7070,
    title,
    'لم تُتم وردك بعد، بادر قبل انقضاء اليوم',
    when,
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'ward_reminder',
        'تذكير الورد اليومي',
        importance: Importance.high,
        priority: Priority.high,
      ),
    ),
    androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    matchDateTimeComponents: DateTimeComponents.time,
    uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
  );
}

/// Call whenever a page is finished in the reader, so the ward's daily
/// count advances the same way khatma's does.
Future<void> recordWardPage(SharedPreferences prefs) async {
  final type = prefs.getString(_kType) ?? '';
  if (type.isEmpty) return;
  final today = _today();
  final lastActive = prefs.getString('wardActiveDate');
  var done = prefs.getInt(_kDoneToday) ?? 0;
  if (lastActive != today) done = 0; // a new day starts the count over
  done += 1;
  await prefs.setString('wardActiveDate', today);
  await prefs.setInt(_kDoneToday, done);
  final target = prefs.getInt(_kPages) ?? 1;
  if (done >= target && prefs.getString(_kDoneDate) != today) {
    await prefs.setString(_kDoneDate, today);
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final wasYesterday =
        prefs.getString(_kDoneDate + '_prev') == yesterday.toIso8601String().substring(0, 10);
    await prefs.setInt(_kStreak, (prefs.getInt(_kStreak) ?? 0) + (wasYesterday || (prefs.getInt(_kStreak) ?? 0) == 0 ? 1 : 1));
    await prefs.setString(_kDoneDate + '_prev', today);
    await _notifications.cancel(7070); // done today: no need to nag
  }
}

class WardScreen extends StatefulWidget {
  final SharedPreferences prefs;
  const WardScreen({super.key, required this.prefs});

  @override
  State<WardScreen> createState() => _WardScreenState();
}

class _WardScreenState extends State<WardScreen> {
  String get _type => widget.prefs.getString(_kType) ?? '';
  int get _target => widget.prefs.getInt(_kPages) ?? 1;
  int get _done {
    final today = _today();
    if (widget.prefs.getString('wardActiveDate') != today) return 0;
    return widget.prefs.getInt(_kDoneToday) ?? 0;
  }

  Future<void> _setup() async {
    String type = _type.isEmpty ? 'hifz' : _type;
    int pages = _target;
    int hour = widget.prefs.getInt(_kHour) ?? 20;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('إعداد الورد اليومي', textDirection: TextDirection.rtl),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'hifz', label: Text('ورد حفظ')),
                  ButtonSegment(value: 'qiraa', label: Text('ورد قراءة')),
                ],
                selected: {type},
                onSelectionChanged: (s) => setLocal(() => type = s.first),
              ),
              const SizedBox(height: 16),
              Text(
                'كم صفحة يوميا؟',
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
              ),
              Slider(
                value: pages.toDouble(),
                min: 1,
                max: 20,
                divisions: 19,
                label: '$pages',
                onChanged: (v) => setLocal(() => pages = v.round()),
              ),
              Text(
                'وقت التذكير: $hour:00',
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
              ),
              Slider(
                value: hour.toDouble(),
                min: 12,
                max: 23,
                divisions: 11,
                label: '$hour:00',
                onChanged: (v) => setLocal(() => hour = v.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await widget.prefs.setString(_kType, type);
    await widget.prefs.setInt(_kPages, pages);
    await widget.prefs.setInt(_kHour, hour);
    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _scheduleReminder(widget.prefs);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final done = _done, target = _target, left = (target - done).clamp(0, target);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: _green,
          foregroundColor: Colors.white,
          title: const Text('الورد اليومي'),
          actions: [
            IconButton(icon: const Icon(Icons.edit), onPressed: _setup),
          ],
        ),
        body: _type.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'لم تحدد وردك بعد',
                        style: TextStyle(fontSize: 18),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _setup,
                        child: const Text('حدد ورد اليوم'),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  Card(
                    color: _green,
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          Text(
                            _type == 'hifz' ? 'ورد الحفظ اليوم' : 'ورد القراءة اليوم',
                            style: const TextStyle(color: _gold, fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 14),
                          LinearProgressIndicator(
                            value: target == 0 ? 0 : done / target,
                            minHeight: 10,
                            borderRadius: BorderRadius.circular(8),
                            color: _gold,
                            backgroundColor: Colors.white24,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '$done من $target صفحة',
                            style: const TextStyle(color: Colors.white),
                          ),
                          if (left == 0)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                'أتممت وردك اليوم، بارك الله فيك 🌿',
                                style: TextStyle(color: _gold),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.local_fire_department, color: _gold),
                      title: Text('المداومة: ${widget.prefs.getInt(_kStreak) ?? 0} يوما'),
                      subtitle: Text(
                        _type == 'hifz'
                            ? 'افتح التسميع من الرئيسية لإكمال وردك'
                            : 'افتح وضع القراءة من المصحف لإكمال وردك',
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
