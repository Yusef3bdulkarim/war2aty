import 'package:flutter/widgets.dart';

class UserActivityScope extends StatefulWidget {
  const UserActivityScope({
    super.key,
    required this.onActivity,
    required this.onHidden,
    required this.onShown,
    required this.child,
  });

  final VoidCallback onActivity;
  final VoidCallback onHidden;
  final VoidCallback onShown;
  final Widget child;

  @override
  State<UserActivityScope> createState() => _UserActivityScopeState();
}

class _UserActivityScopeState extends State<UserActivityScope> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => widget.onHidden(),
      onShow: () => widget.onShown(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => widget.onActivity(),
    child: widget.child,
  );
}
