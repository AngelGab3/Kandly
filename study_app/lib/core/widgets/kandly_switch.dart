import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../theme/kandly_theme.dart';

/// Cupertino-styled switch tinted with Kandly's single orange brand accent
/// instead of iOS default system green.
class KandlySwitch extends StatelessWidget {
  const KandlySwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final sw = CupertinoSwitch(
      value: value,
      activeTrackColor: k.accentCta,
      inactiveTrackColor: k.surfaceSunken,
      thumbColor: value ? k.onAccent : k.surfaceRaised,
      onChanged: onChanged == null
          ? null
          : (next) {
              HapticFeedback.selectionClick();
              onChanged!(next);
            },
    );

    if (semanticLabel == null) return sw;
    return Semantics(
      toggled: value,
      label: semanticLabel,
      child: sw,
    );
  }
}
