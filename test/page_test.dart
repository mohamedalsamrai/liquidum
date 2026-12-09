import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:liquidum/src/bars/scroll_edge.dart';
import 'package:liquidum/src/glass.dart' show GlassVibrantLabel;

void main() {
  // UIKit's iPhone 17 Pro Max: 440 x 956, status bar 62, home indicator 34.
  Future<void> pump(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 186, bottom: 102);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(CupertinoApp(home: page));
    await tester.pump();
  }

  List<Rect> glass(WidgetTester tester) => <Rect>[
    for (final Element e in find.byType(Glass).evaluate())
      tester.getRect(find.byWidget(e.widget)),
  ];

  testWidgets('the bars sit where UIKit puts them', (
    WidgetTester tester,
  ) async {
    late EdgeInsets padding;
    await pump(
      tester,
      GlassPage(
        title: 'Detail',
        onBack: () {},
        actions: <GlassBarItem>[
          GlassBarItem(icon: CupertinoIcons.ellipsis, onPressed: () {}),
          GlassBarItem(icon: CupertinoIcons.add, onPressed: () {}),
        ],
        toolbar: <GlassBarItem>[
          GlassBarItem(icon: CupertinoIcons.trash, onPressed: () {}),
          const GlassBarItem.space(),
          GlassBarItem(icon: CupertinoIcons.share, onPressed: () {}),
          const GlassBarItem.space(),
          GlassBarItem(label: 'Done', prominent: true, onPressed: () {}),
        ],
        child: Builder(
          builder: (BuildContext context) {
            padding = MediaQuery.paddingOf(context);
            return const SizedBox.expand();
          },
        ),
      ),
    );
    final List<Rect> rects = glass(tester);
    // The back circle, and the two icons on one capsule (UIKit's 99.33 with
    // its ellipsis's wider box).
    expect(rects, contains(const Rect.fromLTWH(20, 62, 44, 44)));
    final Rect group = rects.firstWhere(
      (Rect r) => r.top == 62 && r.left > 300,
    );
    expect(group.right, 420);
    expect(group.width, closeTo(4 + 37.33 + 16 + 37.33 + 4, 0.01));
    // The toolbar: circles 28pt from the sides and bottom, 48pt tall.
    expect(rects, contains(const Rect.fromLTWH(28, 880, 48, 48)));
    expect(rects, contains(const Rect.fromLTWH(196, 880, 48, 48)));
    final Rect done = rects.firstWhere(
      (Rect r) => r.top == 880 && r.right == 412,
    );
    expect(done.height, 48);
    // The title, centered on the platters' row.
    expect(tester.getCenter(find.text('Detail')).dx, 220);
    expect(tester.getCenter(find.text('Detail')).dy, 84);
    // The content scrolls under bars 116pt and 76pt deep.
    expect(padding.top, 116);
    expect(padding.bottom, 76);
  });

  testWidgets('flexible spaces share the toolbar as UIKit does', (
    WidgetTester tester,
  ) async {
    GlassBarItem icon(IconData data) =>
        GlassBarItem(icon: data, onPressed: () {});
    Future<List<Rect>> toolbar(List<GlassBarItem> items) async {
      await pump(
        tester,
        GlassPage(
          title: 'List',
          toolbar: items,
          child: const SizedBox.expand(),
        ),
      );
      return glass(tester).where((Rect r) => r.top == 880).toList()
        ..sort((Rect a, Rect b) => a.left.compareTo(b.left));
    }

    // More than one segment between the ends: the spaces are equal (UIKit's
    // four icons, centers 112pt apart), with a group of two at the start
    // too.
    for (final List<GlassBarItem> items in <List<GlassBarItem>>[
      <GlassBarItem>[
        icon(CupertinoIcons.trash),
        const GlassBarItem.space(),
        icon(CupertinoIcons.folder),
        const GlassBarItem.space(),
        icon(CupertinoIcons.share),
        const GlassBarItem.space(),
        icon(CupertinoIcons.add),
      ],
      <GlassBarItem>[
        icon(CupertinoIcons.trash),
        icon(CupertinoIcons.folder),
        const GlassBarItem.space(),
        icon(CupertinoIcons.share),
        const GlassBarItem.space(),
        icon(CupertinoIcons.add),
        const GlassBarItem.space(),
        icon(CupertinoIcons.ellipsis),
      ],
    ]) {
      final List<Rect> rects = await toolbar(items);
      expect(rects.length, 4);
      expect(rects.first.left, 28);
      expect(rects.last.right, 412);
      final double gap = rects[1].left - rects[0].right;
      for (var i = 2; i < rects.length; i++) {
        expect(rects[i].left - rects[i - 1].right, closeTo(gap, 0.01));
      }
    }
    expect(
      (await toolbar(<GlassBarItem>[
        icon(CupertinoIcons.trash),
        const GlassBarItem.space(),
        icon(CupertinoIcons.folder),
        const GlassBarItem.space(),
        icon(CupertinoIcons.share),
        const GlassBarItem.space(),
        icon(CupertinoIcons.add),
      ])).map((Rect r) => r.left),
      <double>[28, 140, 252, 364],
    );

    // One item alone between the ends: centered on the bar, even between a
    // group and a lone icon.
    final List<Rect> rects = await toolbar(<GlassBarItem>[
      icon(CupertinoIcons.trash),
      icon(CupertinoIcons.folder),
      const GlassBarItem.space(),
      icon(CupertinoIcons.share),
      const GlassBarItem.space(),
      icon(CupertinoIcons.add),
    ]);
    expect(rects[1].center.dx, 220);
  });

  testWidgets('labels get platters of their own; items tap', (
    WidgetTester tester,
  ) async {
    var edits = 0;
    var adds = 0;
    await pump(
      tester,
      GlassPage(
        title: 'List',
        actions: <GlassBarItem>[
          GlassBarItem(icon: CupertinoIcons.add, onPressed: () => adds++),
          GlassBarItem(label: 'Edit', onPressed: () => edits++),
        ],
        child: const SizedBox.expand(),
      ),
    );
    final List<Rect> rects = glass(tester);
    expect(rects.length, 2);
    // The icon alone: a 44pt circle, 12pt before the label's platter.
    final Rect edit = rects.firstWhere((Rect r) => r.right == 420);
    final Rect add = rects.firstWhere((Rect r) => r != edit);
    expect(add.size, const Size(44, 44));
    expect(add.right, edit.left - 12);
    expect(edit.height, 44);
    await tester.tap(find.bySemanticsLabel('Edit'));
    await tester.tapAt(add.center);
    await tester.pumpAndSettle();
    expect(edits, 1);
    expect(adds, 1);
  });

  testWidgets('a large title scrolls away into the bar', (
    WidgetTester tester,
  ) async {
    final ScrollController scroll = ScrollController();
    addTearDown(scroll.dispose);
    await pump(
      tester,
      GlassPage(
        title: 'Inbox',
        largeTitle: true,
        child: ListView(
          controller: scroll,
          children: <Widget>[
            for (var i = 0; i < 40; i++)
              SizedBox(height: 44, child: Text('$i')),
          ],
        ),
      ),
    );
    final Finder titles = find.text('Inbox');
    expect(titles, findsNWidgets(2));
    // The large title: 34pt bold at x 20, under the bar.
    final Rect large = tester.getRect(titles.first);
    expect(large.left, 20);
    expect(large.top, closeTo(120, 1));
    // The content starts under the large title's row.
    expect(tester.getTopLeft(find.text('0')).dy, 168);
    scroll.jumpTo(100);
    await tester.pumpAndSettle();
    expect(tester.getRect(titles.first).top, closeTo(20, 1));
  });

  testWidgets("at the largest text sizes the bars grow as UIKit's do", (
    WidgetTester tester,
  ) async {
    // Accessibility extra large: iOS's body text at 40pt for 17pt.
    tester.platformDispatcher.textScaleFactorTestValue = 40 / 17;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(
      tester,
      GlassPage(
        title: 'Inbox',
        largeTitle: true,
        leading: <GlassBarItem>[GlassBarItem(label: 'Edit', onPressed: () {})],
        actions: <GlassBarItem>[
          GlassBarItem(icon: CupertinoIcons.add, onPressed: () {}),
        ],
        toolbar: <GlassBarItem>[GlassBarItem(label: 'Done', onPressed: () {})],
        child: ListView(
          children: <Widget>[
            for (var i = 0; i < 40; i++)
              SizedBox(height: 44, child: Text('$i')),
          ],
        ),
      ),
    );
    // UIKit's 52pt large title, whole: its row 13.33pt taller.
    final Finder large = find.text('Inbox').first;
    expect(tester.widget<Text>(large).style!.fontSize, 52);
    final RenderParagraph title = tester.renderObject(large);
    expect(
      title.size.height,
      greaterThanOrEqualTo(title.getMinIntrinsicHeight(title.size.width)),
      reason: 'the title is not cut off',
    );
    // The content starts under the grown row: 62 + 54 + 52 + 13.33.
    expect(tester.getTopLeft(find.text('0')).dy, closeTo(181.33, 0.01));
    // The items stop growing at UIKit's extra extra large: 21pt text, and
    // icons 21/17 of their size, drawn without the app's scaling on top.
    GlassVibrantLabel label(bool Function(GlassVibrantLabel) test) =>
        tester.widget<GlassVibrantLabel>(
          find.byWidgetPredicate(
            (Widget w) => w is GlassVibrantLabel && test(w),
          ),
        );
    final GlassVibrantLabel edit = label(
      (GlassVibrantLabel l) => l.label == 'Edit',
    );
    expect(edit.style.fontSize, 21);
    expect(
      label((GlassVibrantLabel l) => l.label == 'Done').style.fontSize,
      21,
      reason: 'a toolbar item, as a navigation bar item',
    );
    final GlassVibrantLabel add = label(
      (GlassVibrantLabel l) => l.icon == CupertinoIcons.add,
    );
    expect(add.iconSize, closeTo(26 * 21 / 17, 1e-9));
    expect(add.iconBox, closeTo(23.33 * 21 / 17, 1e-9));
    expect(
      MediaQuery.textScalerOf(tester.element(find.byWidget(edit))),
      TextScaler.noScaling,
    );
  });

  testWidgets('at the largest text sizes the search field stops growing as '
      "the bars' items do", (WidgetTester tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 40 / 17;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(
      tester,
      GlassPage(
        title: 'Search',
        onSearchChanged: (String _) {},
        child: const SizedBox.expand(),
      ),
    );
    final Finder field = find.byType(CupertinoTextField);
    expect(tester.widget<CupertinoTextField>(field).style!.fontSize, 21);
    expect(
      MediaQuery.textScalerOf(tester.element(field)),
      TextScaler.noScaling,
    );
  });

  testWidgets('the search field makes room for a close button', (
    WidgetTester tester,
  ) async {
    final TextEditingController text = TextEditingController();
    addTearDown(text.dispose);
    await pump(
      tester,
      GlassPage(
        title: 'List',
        searchController: text,
        child: const SizedBox.expand(),
      ),
    );
    expect(glass(tester), contains(const Rect.fromLTWH(28, 880, 384, 48)));
    await tester.tap(find.byType(CupertinoTextField));
    await tester.pumpAndSettle();
    final List<Rect> open = glass(tester);
    expect(open, contains(const Rect.fromLTWH(28, 880, 324, 48)));
    expect(open, contains(const Rect.fromLTWH(364, 880, 48, 48)));
    await tester.enterText(find.byType(CupertinoTextField), 'abc');
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(text.text, '');
    expect(glass(tester), contains(const Rect.fromLTWH(28, 880, 384, 48)));
  });

  testWidgets("a large title's blur follows its row when the text size "
      'changes', (WidgetTester tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await pump(
      tester,
      GlassPage(
        title: 'Inbox',
        largeTitle: true,
        // Its own padding: a text size that grows the bars doesn't change
        // the list, so no scroll tells the page.
        child: ListView(
          controller: scroll,
          padding: const EdgeInsets.only(top: 168),
          children: <Widget>[
            for (var i = 0; i < 40; i++)
              SizedBox(height: 44, child: Text('$i')),
          ],
        ),
      ),
    );
    double blur() => tester
        .widget<ScrollEdgeEffect>(find.byType(ScrollEdgeEffect).first)
        .blur;
    scroll.jumpTo(60);
    await tester.pumpAndSettle();
    // Past its 52pt row: the title has collapsed into the bar.
    expect(blur(), 1);
    tester.platformDispatcher.textScaleFactorTestValue = 40 / 17;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    // Its row is 65.33pt at accessibility extra large: not yet.
    expect(blur(), 0);
  });

  testWidgets("at the largest text sizes the bars' glyphs grow with their "
      'boxes', (WidgetTester tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 40 / 17;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final text = TextEditingController();
    addTearDown(text.dispose);
    await pump(
      tester,
      GlassPage(
        title: 'List',
        onBack: () {},
        searchController: text,
        child: const SizedBox.expand(),
      ),
    );
    await tester.tap(find.byType(CupertinoTextField));
    await tester.pumpAndSettle();
    // The back chevron and the search field's close cross, drawn 21/17 as
    // large as at the default size, as their boxes are.
    const double k = 21 / 17;
    for (final GlassVibrantLabel label in tester.widgetList<GlassVibrantLabel>(
      find.byWidgetPredicate(
        (Widget w) => w is GlassVibrantLabel && w.glyph != null,
      ),
    )) {
      expect(
        tester.renderObject(find.byWidget(label)),
        paints..scale(x: k, y: k),
        reason: '${label.glyphSize}',
      );
    }
    expect(
      find.byWidgetPredicate(
        (Widget w) => w is GlassVibrantLabel && w.glyph != null,
      ),
      findsNWidgets(2),
    );
  });

  group('A tap on the status bar', () {
    // iOS tells the app through the status bar channel, as when the user
    // taps it.
    Future<void> tapStatusBar(WidgetTester tester) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        SystemChannels.statusBar.name,
        SystemChannels.statusBar.codec.encodeMethodCall(
          const MethodCall('handleScrollToTop'),
        ),
        (ByteData? _) {},
      );
    }

    Widget list(ScrollController controller, String name) => GlassPage(
      title: name,
      child: ListView.builder(
        controller: controller,
        itemCount: 200,
        itemExtent: 44,
        itemBuilder: (BuildContext context, int i) => Text('$name $i'),
      ),
    );

    testWidgets("scrolls the page to its top, as UIKit's", (
      WidgetTester tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await pump(tester, list(controller, 'Rows'));
      controller.jumpTo(1200);
      await tester.pump();

      await tapStatusBar(tester);
      await tester.pump();
      // UIKit's (iOS 26.5): 0.2 e^-16t + 0.8 e^-9t of the distance is left
      // after t seconds, and it settles after about 0.9s from 1200pt.
      double left(double t) =>
          1200 * (0.2 * math.exp(-16 * t) + 0.8 * math.exp(-9 * t));
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.offset, closeTo(left(0.1), 6));
      await tester.pump(const Duration(milliseconds: 200));
      expect(controller.offset, closeTo(left(0.3), 3));
      await tester.pump(const Duration(milliseconds: 500));
      expect(controller.offset, greaterThan(0));
      expect(controller.offset, lessThan(1));
      await tester.pump(const Duration(milliseconds: 200));
      expect(controller.offset, 0);
    });

    testWidgets('scrolls only the page on screen', (WidgetTester tester) async {
      final under = ScrollController();
      final over = ScrollController();
      addTearDown(under.dispose);
      addTearDown(over.dispose);
      await pump(tester, list(under, 'Under'));
      under.jumpTo(600);
      Navigator.of(tester.element(find.text('Under 14'))).push(
        CupertinoPageRoute<void>(
          builder: (BuildContext context) => list(over, 'Over'),
        ),
      );
      await tester.pumpAndSettle();
      over.jumpTo(400);
      await tester.pump();

      await tapStatusBar(tester);
      await tester.pumpAndSettle();
      expect(over.offset, 0);
      // The page under it stays where it was, also once it shows again.
      Navigator.of(tester.element(find.text('Over 0'))).pop();
      await tester.pumpAndSettle();
      expect(under.offset, 600);
    });

    for (final (String name, GlassSheetDetent detent)
        in <(String, GlassSheetDetent)>[
          ('medium', GlassSheetDetent.medium),
          ('large', GlassSheetDetent.large),
        ]) {
      testWidgets('scrolls a page in a $name sheet, not the page under it, as '
          "UIKit's", (WidgetTester tester) async {
        final under = ScrollController();
        final inSheet = ScrollController();
        addTearDown(under.dispose);
        addTearDown(inSheet.dispose);
        await pump(tester, list(under, 'Under'));
        under.jumpTo(600);
        await tester.pump();
        showGlassSheet<void>(
          context: tester.element(find.text('Under 14')),
          detents: <GlassSheetDetent>[detent],
          builder: (BuildContext context) => list(inSheet, 'Sheet'),
        );
        await tester.pumpAndSettle();
        inSheet.jumpTo(400);
        await tester.pump();

        await tapStatusBar(tester);
        await tester.pumpAndSettle();
        expect(inSheet.offset, 0);
        expect(under.offset, 600);
      });
    }

    testWidgets('scrolls only the tab that is shown', (
      WidgetTester tester,
    ) async {
      final first = ScrollController();
      final second = ScrollController();
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      final tabs = GlassTabController();
      addTearDown(tabs.dispose);
      await pump(
        tester,
        GlassTabScaffold(
          controller: tabs,
          tabs: <GlassTab>[
            GlassTab(
              icon: CupertinoIcons.house,
              label: 'First',
              page: list(first, 'First'),
            ),
            GlassTab(
              icon: CupertinoIcons.star,
              label: 'Second',
              page: list(second, 'Second'),
            ),
          ],
        ),
      );
      first.jumpTo(500);
      tabs.index = 1;
      await tester.pumpAndSettle();
      second.jumpTo(300);
      await tester.pump();

      await tapStatusBar(tester);
      await tester.pumpAndSettle();
      expect(second.offset, 0);
      // The hidden tab stays where it was, also once it shows again.
      tabs.index = 0;
      await tester.pumpAndSettle();
      expect(first.offset, 500);
    });
  });
}
