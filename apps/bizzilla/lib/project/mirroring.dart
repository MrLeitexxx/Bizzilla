import '../l10n/texts.dart';

/// Where what the user draws appears a second time.
enum Mirroring {
  none,
  sides,
  topAndBottom,
  both;

  String get label => switch (this) {
    none => texts.mirrorOff,
    sides => texts.mirrorSides,
    topAndBottom => texts.mirrorTopAndBottom,
    both => texts.mirrorBoth,
  };

  bool get hasSides => this == sides || this == both;
  bool get hasTopAndBottom => this == topAndBottom || this == both;
}
