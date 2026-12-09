import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/src/dynamic_type.dart';

void main() {
  // How iOS scales body text at each of its text sizes, as Flutter hears it.
  TextScaler size(double body) => TextScaler.linear(body / 17);

  test("reads UIKit's text size from how body text is scaled", () {
    expect(DynamicType.level(TextScaler.noScaling), 3);
    expect(DynamicType.level(size(14)), 0);
    expect(DynamicType.level(size(19)), 4);
    expect(DynamicType.level(size(40)), 9);
    expect(DynamicType.level(size(53)), 11);
    expect(DynamicType.level(size(80)), 11);
    // Between two of them, in between.
    expect(DynamicType.level(size(18)), 3.5);
  });

  test("gives each bar part UIKit's size at a text size", () {
    expect(DynamicType.of(DynamicType.largeTitle, size(17)), 34);
    expect(DynamicType.of(DynamicType.largeTitle, size(40)), 52);
    expect(DynamicType.of(DynamicType.largeTitleGrowth, size(21)), 0);
    expect(DynamicType.of(DynamicType.largeTitleGrowth, size(40)), 13.33);
    expect(DynamicType.of(DynamicType.barText, size(14)), 17);
    expect(DynamicType.of(DynamicType.barText, size(19)), 19);
    expect(DynamicType.of(DynamicType.barText, size(53)), 21);
    expect(DynamicType.of(DynamicType.barIcon, size(14)), 14 / 17);
    expect(DynamicType.of(DynamicType.barIcon, size(40)), 21 / 17);
    expect(DynamicType.of(DynamicType.badge, size(17)), 12);
    expect(DynamicType.of(DynamicType.badge, size(19)), 14);
    expect(DynamicType.of(DynamicType.badge, size(47)), 16);
  });
}
