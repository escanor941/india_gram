import 'package:flutter/animation.dart';

class MicroAnimations {
  static const Duration veryFast = Duration(milliseconds: 180);
  static const Duration fast = Duration(milliseconds: 260);
  static const Duration normal = Duration(milliseconds: 360);
  static const Duration slow = Duration(milliseconds: 520);

  static const Curve entranceCurve = Curves.easeOutCubic;
  static const Curve emphasizedCurve = Curves.easeOutBack;
  static const Curve pulseCurve = Curves.easeInOut;
}
