import 'package:flutter/widgets.dart';

class OnScreenListener extends StatefulWidget {
  const OnScreenListener({
    required this.onChanged,
    required this.child,
    super.key,
  });

  final ValueChanged<bool> onChanged;
  final Widget child;

  @override
  State<OnScreenListener> createState() => _OnScreenListenerState();
}

class _OnScreenListenerState extends State<OnScreenListener> {
  bool? _reported;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isOnScreen = TickerMode.valuesOf(context).enabled;
    if (isOnScreen == _reported) return;
    _reported = isOnScreen;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onChanged(isOnScreen);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
