// Night mode: dark screens, and the printed page softly dimmed.
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final nightMode = ValueNotifier<bool>(false);

Future<void> loadNightMode() async {
  final p = await SharedPreferences.getInstance();
  nightMode.value = p.getBool('night') ?? false;
  nightMode.addListener(() => p.setBool('night', nightMode.value));
}

/// Dims a page without redrawing it: the letters stay as printed.
class NightDim extends StatelessWidget {
  final Widget child;
  const NightDim({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: nightMode,
    child: child,
    builder: (context, on, page) => ColorFiltered(
      colorFilter: ColorFilter.mode(
        on ? const Color(0xFFB0A590) : Colors.white, // white changes nothing
        BlendMode.modulate,
      ),
      child: page,
    ),
  );
}
