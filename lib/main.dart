import 'package:material_ui/material_ui.dart';

import 'core/strip/canvas_strip_composer.dart';
import 'core/theme/klippy_theme.dart';
import 'features/home/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadCaptionFont();
  runApp(const PhotoboothApp());
}

class PhotoboothApp extends StatelessWidget {
  const PhotoboothApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Klippy',
      theme: klippyTheme(),
      home: const HomeScreen(),
    );
  }
}
