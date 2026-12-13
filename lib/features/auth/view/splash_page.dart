import 'package:material_ui/material_ui.dart';
import 'package:rw_ui/rw_ui.dart';

/// Shown for the moment AuthBloc spends reading secure storage at launch.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return Scaffold(
      body: Center(
        child: Semantics(
          label: 'Rwizi is starting',
          child: SizedBox.square(
            dimension: 28,
            child: CircularProgressIndicator(strokeWidth: 3, color: t.primary),
          ),
        ),
      ),
    );
  }
}
