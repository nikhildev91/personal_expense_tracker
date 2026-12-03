import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

extension EntranceMotion on Widget {
  Widget entrance({int index = 0}) {
    final delay = (index.clamp(0, 8) * 35).ms;
    return animate()
        .fadeIn(duration: 280.ms, delay: delay)
        .slideY(
          begin: 0.08,
          end: 0,
          duration: 280.ms,
          delay: delay,
          curve: Curves.easeOutCubic,
        );
  }
}
