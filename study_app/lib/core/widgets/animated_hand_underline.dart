import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AnimatedHandUnderline extends StatefulWidget {
  const AnimatedHandUnderline({
    super.key,
    this.width = 180,
    this.height = 14,
  });

  final double width;
  final double height;

  @override
  State<AnimatedHandUnderline> createState() => _AnimatedHandUnderlineState();
}

class _AnimatedHandUnderlineState extends State<AnimatedHandUnderline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _progress = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _ctrl.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, child) => ClipRect(
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: _progress.value.clamp(0.02, 1.0),
            child: child,
          ),
        ),
        child: SvgPicture.asset(
          'assets/illustrations/hand_underline_orange.svg',
          width: widget.width,
          height: widget.height,
          fit: BoxFit.fill,
        ),
      ),
    );
  }
}
