import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/view/unlock_page.dart';

/// Tells AuthBloc when the app leaves and returns to the screen. The bloc
/// decides whether that was long enough to lock.
class AutoLock extends StatefulWidget {
  const AutoLock({required this.child, super.key});

  final Widget child;

  @override
  State<AutoLock> createState() => _AutoLockState();
}

class _AutoLockState extends State<AutoLock> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(
      onHide: () => context.read<AuthBloc>().add(const AppHidden()),
      onShow: () => context.read<AuthBloc>().add(const AppShown()),
    );
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Covers the whole app, including flows pushed above the tabs, while
/// locked. It wraps the Navigator (MaterialApp.builder), which AppGate,
/// sitting at the bottom of the stack, can't do.
class LockCover extends StatelessWidget {
  const LockCover({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final locked = context.select((AuthBloc bloc) => bloc.state.isLocked);
    return Stack(
      children: [
        // Hidden from screen readers while covered, so nothing behind the
        // lock can be read out.
        ExcludeSemantics(excluding: locked, child: child),
        if (locked) const Positioned.fill(child: UnlockPage()),
      ],
    );
  }
}
