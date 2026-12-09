import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// UIKit's Dynamic Type as its bars use it, measured on iOS 26.5 at each of
/// its twelve text sizes, from extra small to accessibility extra extra
/// extra large.
///
/// Flutter scales all text alike, by how much the platform scales body
/// text: at accessibility extra large, 40pt for the default 17pt, 2.35
/// times. UIKit's bars don't. Their items and inline titles stop growing at
/// the extra extra large size, a tab bar's labels don't grow at all, and a
/// large title follows a table of its own. Each table here has a value for
/// each text size, and [of] reads it at a [TextScaler]'s.
abstract final class DynamicType {
  /// Body text's size at each text size (UIKit's `.body`). The default,
  /// large, is the fourth.
  static const List<double> _body = <double>[
    14, 15, 16, 17, 19, 21, 23, 28, 33, 40, 47, 53, //
  ];

  /// Where [scaler] puts 17pt body text among UIKit's text sizes: 0 for
  /// extra small, 3 for the default, 11 for accessibility extra extra extra
  /// large, and in between where it scales between two of them.
  static double level(TextScaler scaler) {
    final double body = scaler.scale(17);
    if (body <= _body.first) {
      return 0;
    }
    for (var i = 1; i < _body.length; i++) {
      if (body <= _body[i]) {
        return i - 1 + (body - _body[i - 1]) / (_body[i] - _body[i - 1]);
      }
    }
    return _body.length - 1.0;
  }

  /// What [table] has at [scaler]'s text size.
  static double of(List<double> table, TextScaler scaler) {
    final double l = level(scaler);
    final int i = l.floor().clamp(0, table.length - 1);
    final int j = math.min(i + 1, table.length - 1);
    return table[i] + (table[j] - table[i]) * (l - i);
  }

  /// A large title's size (UIKit's `.largeTitle`).
  static const List<double> largeTitle = <double>[
    31, 32, 33, 34, 36, 38, 40, 44, 48, 52, 56, 60, //
  ];

  /// How much a navigation bar grows for its large title: from 40pt on,
  /// the title would otherwise reach into the bar above it.
  static const List<double> largeTitleGrowth = <double>[
    0, 0, 0, 0, 0, 0, 1.67, 5.33, 9.33, 13.33, 18.33, 23.33, //
  ];

  /// A bar item's label and a bar's inline title: as body text from the
  /// default up to extra extra large, and no smaller than the default.
  static const List<double> barText = <double>[
    17, 17, 17, 17, 19, 21, 21, 21, 21, 21, 21, 21, //
  ];

  /// A bar item's icon, as a part of its size at the default: as body text,
  /// up to extra extra large.
  static const List<double> barIcon = <double>[
    14 / 17, 15 / 17, 16 / 17, 1, 19 / 17, 21 / 17, 21 / 17, 21 / 17, //
    21 / 17, 21 / 17, 21 / 17, 21 / 17,
  ];

  /// A tab bar badge's text: 12pt, up to 16pt from extra extra large on.
  static const List<double> badge = <double>[
    12, 12, 12, 12, 14, 16, 16, 16, 16, 16, 16, 16, //
  ];
}
