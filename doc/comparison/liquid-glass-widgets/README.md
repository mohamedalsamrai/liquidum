# Liquidum and liquid_glass_widgets, measured against UIKit

Both packages draw iOS 26 Liquid Glass in Flutter. This page shows each of
them next to UIKit on the same screen, over the same backgrounds and under the
same touches, so you can see where each one differs from the native widgets.

This comparison was made by Liquidum's author. If liquid_glass_widgets is
set up in a way that doesn't show it at its best, please open an issue: the
harness is in [harness/](harness/) and is easy to rerun.

| | Version | Setup |
|---|---|---|
| UIKit | iOS 26.5 | Native views in the same app: `UITabBar`, `UIGlassEffect`, `UIButton` glass configurations, `UISwitch`, `UISlider`, `UISegmentedControl`, `UIAlertController`, sheet and popover presentations, `UIMenu`, `UINavigationBar` and `UIToolbar` in a `UINavigationController`, `UIContextMenuInteraction`, `UIDatePicker` (compact and inline), `UIEditMenuInteraction`. For motion, a native `UITabBarController` and controls page (see [Motion](#motion)). |
| Liquidum | 1.0.2 | Defaults. The toolbars are from `main`, with a fix that will ship in 1.0.3 (see [Fixed in Liquidum 1.0.3](#fixed-in-liquidum-103)). |
| liquid_glass_widgets | 1.22.0 | As its README says: `LiquidGlassWidgets.initialize()` and `LiquidGlassWidgets.wrap()`. Default sizes, colors and quality, except: `GlassThemeData.ios26()` (see [Limits](#limits)); the buttons take UIKit's heights and padding (see [Buttons](#buttons)); the tab bar shows UIKit's SF Symbols in its default 24pt icon box; tinted widgets take UIKit's tint. The tab bar is in a `GlassScaffold` with `edgeFade: false`, as there is no scroll view under it, and was also run with `quality: GlassQuality.premium` (see [Tab bar](#tab-bar)). The navigation bars are `GlassAppBar.pinned` with `GlassBarItem`s, and pages with a large title or scrolled content start it 116pt down, where UIKit's starts (see [Navigation bars and toolbars](#navigation-bars-and-toolbars)). |

Everything was captured on 2026-11-27 on the iPhone 17 Pro Max simulator
(iOS 26.5) with Flutter 3.47.8 and Impeller on Metal, with the app in English.

## Results

Each number is the RMS difference from UIKit's screenshot, in levels out of
255, over the widget's area (for presentations, over the screen below the
status bar). 0 means identical. Lower is closer to UIKit.

| Scene | Liquidum | liquid_glass_widgets |
|---|---:|---:|
| Tab bar over color blocks | **10.7** | 43.0 |
| Tab bar over white | **13.5** | 59.0 |
| Tab bar, dark mode, over color blocks | **11.5** | 73.5 |
| Tab bar, dark mode, over a dark page | **11.6** | 50.2 |
| Tab bar, holding a tab | **10.9** | 47.9 |
| Glass shapes over color blocks | **3.5** | 27.0 |
| Glass shapes over white | **0.9** | 4.6 |
| Glass shapes, dark mode | **5.5** | 71.5 |
| Glass buttons | **12.5** | 41.7 |
| Switches at rest | **4.5** | 34.8 |
| Sliders at rest | **3.8** | 14.6 |
| Segmented controls at rest | **14.5** | 34.0 |
| Holding a switch | **10.8** | 31.2 |
| Holding a slider's thumb | **3.6** | 8.1 |
| Holding a segment | **13.0** | 22.5 |
| Alert | **3.9** | 12.1 |
| Sheet, medium detent | **3.1** | 25.6 |
| Popover | **2.8** | 30.5 |
| Pull-down menu | **20.4** | 30.7 |
| Navigation bar, inline title, over color blocks | **11.0** | 21.7 |
| Navigation bar, inline title, over white | **13.2** | 19.9 |
| Navigation bar, inline title, dark mode | **7.8** | 32.0 |
| Navigation bar, large title, over color blocks | **9.4** | 30.8 |
| Navigation bar, large title, over white | **11.7** | 40.2 |
| Navigation bar, large title, dark mode | **6.7** | 30.0 |
| Navigation bar, content scrolled under it | **8.1** | 36.4 |
| Navigation bar, one item | **9.3** | 18.4 |
| Navigation bar, two items | **11.0** | 21.7 |
| Navigation bar, three items | **21.2** | 30.1 |
| Navigation bar, holding an item | **8.5** | 23.1 |
| Toolbar, two items | **6.9** | 49.0 |
| Toolbar, four items | **12.5** | 51.1 |
| Context menu | **7.3** | 27.3 |
| Date picker, compact | **9.6** | 14.1 |
| Date picker, compact, opened | **9.7** | 54.6 |
| Date picker, inline | none | 60.5 |
| Edit menu over a selected word | 41.2 | none |
| Edit menu over a view | 11.6 | none |
| Tapping a switch, over its motion | **17.6** | 25.0 |
| Tapping a tab, over its motion | **12.4** | 39.7 |
| Dragging the lens to a tab, over its motion | **11.9** | 40.9 |

"None" means the package has no such widget: Liquidum has no inline date
picker, and liquid_glass_widgets has no edit menu, so the edit menu is
UIKit against Liquidum only and counts in no liquid_glass_widgets number.

The two-items bar is the inline bar over color blocks. Liquidum's four-item
toolbar is from `main`; Liquidum 1.0.2 scores 24.2 there (see
[Fixed in Liquidum 1.0.3](#fixed-in-liquidum-103)).

The rest scenes for controls are over color blocks. Over white and in dark
mode, the means were 10.1 and 9.6 for Liquidum and 32.2 and 33.7 for
liquid_glass_widgets.

The numbers count shape, position and color together. A switch drawn
2pt smaller counts as a difference, just as a wrong tint does.

### Since the run with liquid_glass_widgets 1.21.0

The previous version of this page measured liquid_glass_widgets 1.21.0,
mostly from captures made on 2026-11-26. This run, with the same scenes,
touches and scripts, differs in these places:

- **Holding a tab.** liquid_glass_widgets 1.22.0's lifted lens now bends
  what is under it, with optics read from UIKit. Its score went from 47.0
  to 47.9. The lens is still larger than UIKit's, and the selected tab is
  still black.
- **Disabled buttons.** liquid_glass_widgets 1.22.0 keeps the glass of
  disabled buttons on Impeller. Its disabled glass button got closer to
  UIKit (19.4 to 12.5) and its disabled prominent button further (16.1 to
  23.8). The buttons scene's mean stayed at 41.7.
- **UIKit itself.** Two of UIKit's widgets came out differently in this run,
  which moved the scores of both packages:
  - The pull-down menu landed 2.7pt higher (see
    [Pull-down menu](#pull-down-menu)). Liquidum's score went from 12.8 to
    20.4 and liquid_glass_widgets' from 29.9 to 30.7.
  - The red-tinted glass button showed more of the colors behind it.
    Liquidum's buttons mean went from 12.7 to 12.5.

No other scene changed by more than 0.1 on either side. liquid_glass_widgets
1.22.0 didn't get closer to UIKit in any scene's score.

## Tab bar

![Tab bars: UIKit, Liquidum, liquid_glass_widgets](1-tab-bar.jpg)

- liquid_glass_widgets' bar is 64pt tall with 20pt margins. UIKit's is 62pt
  with 21pt margins.
- Its glass is clearer and less frosted, with a brighter rim. In dark mode
  over bright content it stays light where UIKit's bar turns dark.
- The selected tab uses the label color rather than the tint, so it is black
  where UIKit's is blue. Its `selectedIconColor` and `selectedLabelColor`
  change that.
- Holding a tab, its lens is larger than UIKit's. Since 1.22.0 the lens
  bends what is under it, which needs Impeller and `GlassQuality.premium`.

`GlassTabBar.bottom` uses `GlassQuality.premium` when it isn't given a
quality, so the new lens is on at the defaults. Every tab bar scene was run
twice, once at the defaults and once with `quality: GlassQuality.premium`.
The two gave the same pixels:

| Scene | Defaults | `GlassQuality.premium` |
|---|---:|---:|
| Over color blocks | 43.0 | 43.0 |
| Over white | 59.0 | 59.0 |
| Dark mode, over color blocks | 73.5 | 73.5 |
| Dark mode, over a dark page | 50.2 | 50.2 |
| Holding a tab | 47.9 | 47.9 |

## Glass

![Glass shapes over color blocks](2-glass.jpg)

![Glass shapes in dark mode](3-glass-dark.jpg)

- liquid_glass_widgets' `GlassContainer` blurs less and lets more color
  through, and its rim is brighter. Over white the two packages are close
  (0.9 and 4.6).
- In dark mode UIKit darkens glass over bright content. liquid_glass_widgets'
  glass stays light.
- It has no clear style for glass containers. The bottom capsule, UIKit's
  clear glass, is shown with its regular glass.
- `GlassQuality.premium` instead of the default changed little: 25.3 over
  color blocks, 71.7 in dark mode.

## Buttons

![Glass buttons](4-buttons.jpg)

- liquid_glass_widgets has no sized text button like UIKit's
  `UIButton.Configuration.glass()`, so its buttons were given UIKit's heights
  (28, 34.33 and 50.33pt) and padding.
- Its prominent style is white glass where UIKit's is tinted blue. A
  `tintColor` would change that. It has no clear style for buttons either;
  the third row shows its regular glass.

## Switches, sliders and segmented controls

![Controls at rest](5-controls.jpg)

![Controls held](6-controls-held.jpg)

- liquid_glass_widgets' switch is 58 × 26pt by default. UIKit's is 63 × 28pt.
  Its `width` and `height` parameters can match it.
- A disabled slider isn't dimmed, and the segmented control has no disabled
  state.
- UIKit ignores a switch's and a slider's thumb color. Both packages honor
  it, so the yellow thumbs differ from UIKit on purpose. They aren't counted
  in the means.

## Alert

![Alert](7-alert.jpg)

All three have the same size and layout. liquid_glass_widgets' glass is
less frosted, so more of the colors behind it show through. Without a source
view, UIKit 26.5 shows an action sheet as this same alert. Liquidum does the
same, and so does liquid_glass_widgets' `showGlassConfirmationDialog`, which
replaces `showGlassActionSheet` in 1.22.0.

## Sheet

![Sheet](8-sheet.jpg)

UIKit's medium detent starts 451pt down the screen. liquid_glass_widgets'
`GlassModalSheet` starts at 525pt (45% of the screen) and shows a grabber,
which UIKit shows only when asked.

## Popover

![Popover](9-popover.jpg)

UIKit puts the popover above the anchor with an arrow pointing at it.
liquid_glass_widgets' `GlassPopover` grows out of its trigger instead, with
no arrow.

## Pull-down menu

![Pull-down menu](10-menu.jpg)

- From a button in the middle of the screen, UIKit centers the menu on the
  button, and so does Liquidum.
- UIKit doesn't always put the menu at the same height. Here its top was
  2.7pt above the button's top. In five runs of the same tap (one on
  2026-11-26, four on 2026-11-27) it landed there three times and level
  with the button twice. Liquidum puts it level with the button every
  time. Against a run where UIKit did the same, Liquidum scores 12.8
  and liquid_glass_widgets 29.9. Two of UIKit's own runs differ by 17.5.
- liquid_glass_widgets' menu is 200pt wide, with taller rows and clearer
  glass. UIKit's is 250pt wide.

## Navigation bars and toolbars

![Navigation bars](11-navigation-bar.jpg)

![Content scrolled under the bar](12-scroll-edge.jpg)

![Bar items](13-bar-items.jpg)

![Toolbars](14-toolbar.jpg)

Each scene is a root page titled "Title", over the color blocks unless
noted, with the items on the right of the bar or in a toolbar. The scores
cover the bar's band below the status bar, or the bottom 106pt for
toolbars.

- liquid_glass_widgets' side uses `GlassAppBar.pinned`, whose
  `GlassBarItem`s mirror `UIBarButtonItem`: adjacent items share one piece of
  glass, as in UIKit. Its large title is a `GlassLargeTitle` in a
  `CustomScrollView`. Neither it nor `GlassScaffold` moves the content below
  the bar, so the harness starts it 116pt down, where UIKit's content
  starts.
- Its item group is smaller than UIKit's and sits closer to the screen's
  edge. In dark mode it stays light where UIKit's turns dark.
- With content scrolled under the bar, UIKit blurs and darkens what is
  behind the bar. liquid_glass_widgets fades the content out toward the
  page's color, `GlassScaffold`'s default soft edge with the iOS 26 theme.
  Its iOS 27 scroll-under surface (`surfaceStyle:
  GlassAppBarSurfaceStyle.fullBlur`, which draws
  `GlassAppBarScrollUnderSurface`) scores 40.7.
- Holding an item, UIKit's group swells and the held item fades almost
  away. liquid_glass_widgets' group swells too, and its item stays as it
  is.
- UIKit puts each toolbar item on a glass circle of its own, with no bar
  behind them. liquid_glass_widgets' `GlassToolbar` is one glass bar across
  the screen with the icons on it.
- Both packages were given the same CupertinoIcons where UIKit shows SF
  Symbols. The folder is narrower than UIKit's, so Liquidum's three-item
  group is about 5pt narrower than UIKit's.

## Context menu, date picker and edit menu

![Context menu](15-context-menu.jpg)

![Date pickers](16-date-picker.jpg)

![Edit menus](17-edit-menu.jpg)

Each was captured after it settled. The context menu opened from a 1.2s
long press on the blue tile, and the compact date picker from a tap on its
date.

- **Context menu.** All three dim the page. UIKit lifts the tile to about
  160pt with the menu below it, and so does Liquidum. liquid_glass_widgets'
  `GlassContextMenu` keeps the tile at 140pt.
- **Compact date picker.** At rest the three labels are close. Opened,
  UIKit's calendar covers the date it grew from, and so does Liquidum's.
  liquid_glass_widgets' opens below the date, on whiter glass, and marks
  the chosen day with a black circle where UIKit uses a tinted one.
- **Inline date picker.** Liquidum has only the compact style. UIKit's
  inline calendar has no background. liquid_glass_widgets'
  `GlassDatePicker.graphical`, given UIKit's 320pt width, puts its calendar
  on a glass platter.
- **Edit menu.** liquid_glass_widgets 1.22.0 has none. The menu was shown
  the way an app shows it, with `presentEditMenu` in UIKit and a
  `ContextMenuController` in Liquidum, because a long press inside editable
  text on an iPhone moves the cursor instead.
  - Over a selected word, Liquidum's `GlassEditMenu.builder` shows
    Flutter's text actions (Cut, Copy, Look Up, Search Web), where UIKit
    shows Cut, Copy, Replace… and Look Up. Most of the 41.2 comes from
    those items. The text above the menu is each harness's own text view
    (Flutter's sets it without UIKit's tracking), so the score covers only
    the menu's band.
  - Over a view, with the same three items on both sides, Liquidum scores
    11.6.

## Motion

![Tapping a switch](18-motion-switch.jpg)

![Tapping a tab](19-motion-tab-tap.jpg)

![Dragging the lens to a tab](20-motion-tab-drag.jpg)

Three motions were recorded from the same XCUITest touches on all three
sides, over white: tapping the first switch (on to off), tapping the Radio
tab, and dragging from Home to Radio (a 0.3s press, 200pt at 300pt/s, 0.3s
held). Frames are lined up on the touch-down: each page draws, in every
frame, the milliseconds since the touch began, read back from the
recording. The motion rows in the results are the mean of the
frame-by-frame difference from UIKit until the last side settles.

| | UIKit | Liquidum | liquid_glass_widgets |
|---|---:|---:|---:|
| **Tapping a switch** | | | |
| Total duration, touch-down to settled | 800 ms | 883 ms | 450 ms |
| Settle time | 350 ms | 233 ms | 17 ms |
| **Tapping a tab** | | | |
| Total duration | 633 ms | 700 ms | 850 ms |
| Settle time | 17 ms | 233 ms | 300 ms |
| Lens overshoot past where it settles | 3.8pt | 3.2pt | 5.2pt |
| **Dragging the lens to a tab** | | | |
| Total duration | 1683 ms | 1650 ms | 1783 ms |
| Settle time | 0 ms | 200 ms | 117 ms |
| Lens overshoot past where it settles | 17.2pt | 4.8pt | 5.2pt |

A side has settled when its frames stay within 2 levels of its last one.
Its settle time runs from when it is a tenth of the way from settled
(measured on the frames, not on a position) to then.

- **Switch.** All three lift the thumb into a lens and slide it across.
  Liquidum's lifts and slides at about the same moments as UIKit's, but
  its track turns gray later, and it settles 83ms after UIKit's.
  liquid_glass_widgets' lifts about 100ms later than UIKit's and settles
  about 350ms sooner.
- **Tapping a tab.** UIKit's lens reaches Radio about 200ms after the
  touch. Liquidum's sets off about 60ms later and reaches it at about
  220ms. liquid_glass_widgets' leaves Home about 130ms after UIKit's and
  reaches Radio at about 340ms.
- **Dragging.** All three follow the finger after the press. UIKit's lens
  swings 17pt past Radio while the finger is held there and snaps back
  when it lifts. Liquidum's and liquid_glass_widgets' go about 5pt past.

How far these numbers can be trusted:

- UIKit's side is native pages, not the comparison app's platform views.
  Through Flutter's platform view a quick tap reaches UIKit late or not
  at all. The native pages draw the same clock. Their color blocks are
  laid out differently from the comparison app's, so all three sides were
  recorded over white.
- The simulator's recorder drops frames now and then: up to 0.2s on
  UIKit's drag, and often the first 100ms after the touch-down. Response
  times shorter than that aren't reported, and times are good to about a
  frame (17ms) where frames exist.
- The lens's position is read from the frames, to within about 3pt.

## Beyond the look

- **Widgets.** liquid_glass_widgets has many more: text fields, search
  bars, list sections and tiles, swipe actions, toasts, progress indicators,
  page controls, steppers and more. Liquidum covers only UIKit's glass
  widgets.
- **Platforms.** liquid_glass_widgets runs on iOS, Android, macOS, web,
  Windows and Linux, with a lighter shader where Impeller isn't available.
  Liquidum refracts on iOS and Android with Impeller and falls back to plain
  frosted glass elsewhere.
- **iOS 27.** liquid_glass_widgets has iOS 27 materials and uses them by
  default. Liquidum follows iOS 26.
- **Dependencies.** Neither depends on anything but Flutter.
  liquid_glass_widgets includes a small iOS plugin.

## Fixed since Liquidum 1.0.0

The first run of this comparison, on 2026-11-26, turned up three Liquidum
problems. Two were fixed in 1.0.1 and one in 1.0.2. The scores below are
from that run.

- **Text buttons were 4pt too tall in English (fixed in 1.0.1).** UIKit's
  medium text button is 34.33pt tall in English and 38.33pt in Arabic, whose
  system font has a taller line. Liquidum's heights had been measured with
  the simulator in Arabic. UIKit follows the device's language, measured
  here in 39 languages: 4pt taller in Arabic, Persian and Vietnamese, 6pt in
  Thai and Hindi, 9pt in Urdu, for example. Liquidum 1.0.1 does the same,
  and matches UIKit to the pixel in English, Arabic, Thai and Urdu. The
  buttons scene went from 25.1 to 12.7.
- **A pull-down menu from the middle of the screen was misplaced (fixed in
  1.0.1).** When the menu fits neither from the button's left edge nor from
  its right edge, UIKit centers it on the button. Liquidum 1.0.0 pushed it
  against the screen's margin; 1.0.1 centers it. The menu scene went from
  38.9 to 12.8.
- **The held switch and slider thumbs were off (fixed in 1.0.2).** Their
  lens used the tab bar lens's optics. Measured on UIKit's held slider
  thumb over a grid, a position code, color blocks, white and a dark page,
  UIKit's small lens:
  - leaves what is under the slider's thumb in place, where Liquidum's
    pinched the track toward the middle (the switch's thumb does warp, as
    the tab bar's lens does);
  - lifts black to 0.1 and saturates colors 1.11 times, blurs only near its
    edge, and spreads colors at its edge by its own size, not the tab
    bar's;
  - shades its upper-left edge and lights its lower-right one, where
    Liquidum lit both;
  - casts a gray shadow tinted by the control's color rather than a black
    one, so on a dark page it shows as a faint glow.

  Liquidum 1.0.2 does the same. The held slider went from 11.9 to 3.6
  (liquid_glass_widgets: 8.1), and the held switch from 17.5 to 10.8.

## Fixed in Liquidum 1.0.3

Comparing navigation bars and toolbars turned up one Liquidum problem,
fixed on `main` for 1.0.3:

- **Toolbar items between flexible spaces were misplaced.** UIKit gives
  each flexible space an equal share of the toolbar's free width when more
  than one item or group sits between the first and the last, or when the
  one between them is a group. Only a single item alone between them is
  centered on the bar. Liquidum spread the middle items' centers evenly
  across the bar instead: 8pt off UIKit's with four icons and up to 17pt
  off with items of different widths. Measured in eight layouts of icons,
  text items and groups, Liquidum now places them within 0.5pt of UIKit. The
  four-item toolbar went from 24.2 to 12.5.

## Limits

- **iOS 26.5 only.** The simulator here has no iOS 27, so
  liquid_glass_widgets was set to its iOS 26 theme. Its default iOS 27 theme
  wasn't measured.
- **Defaults.** liquid_glass_widgets was used at its default sizes and
  colors, which it lets you change. Some differences above are its own design
  choices, not mistakes.
- **One device, the simulator.**
- **Not compared yet:** the motion of presenting a sheet, opening a
  pull-down menu, and every widget other than the switch and the tab bar.

## How it was measured

Each scene ran three times in one app: once with UIKit's native widgets,
once with Liquidum's and once with liquid_glass_widgets', at the same
positions over the same background. Touches were real simulator touches from
an XCUITest, the same on every side. Screenshots are lossless, 3 pixels to the
point.

- UIKit's controls, glass, buttons and tab bar are the platform views in
  [example/lib/native_glass.dart](../../../example/lib/native_glass.dart) and
  [native_tab_bar.dart](../../../example/lib/native_tab_bar.dart), with
  Liquidum's side in
  [comparison.dart](../../../example/lib/comparison.dart). Alerts, sheets,
  popovers and menus are a native page presented the standard way, with
  Liquidum's side in
  [menus_comparison.dart](../../../example/lib/menus_comparison.dart).
  Navigation bars and toolbars are a native `UINavigationController` page,
  with Liquidum's side in
  [bars_comparison.dart](../../../example/lib/bars_comparison.dart). The
  context menu, date pickers and edit menu are native pages too, with
  Liquidum's side in menus_comparison.dart.
- liquid_glass_widgets' side is
  [harness/lgw_comparison.dart](harness/lgw_comparison.dart). To run it, add
  `liquid_glass_widgets: 1.22.0` to `example/pubspec.yaml` and copy the file
  to `example/lib/`.
- Held scenes were screenshotted about every 0.6s during the touch.
  [harness/lgwpick.py](harness/lgwpick.py) picks the frame the same way on
  every side: four frames after the widget first changes, before the touch
  ends.
- [harness/lgwcmp.py](harness/lgwcmp.py) finds each widget's area (where the
  screenshot differs from the bare background, on either side) and computes
  the RMS difference from UIKit over it.
  [harness/lgwdoc.py](harness/lgwdoc.py) makes the images on this page from
  the screenshots and those numbers.
- Motion is recorded with `xcrun simctl io booted recordVideo`.
  [harness/motion.py](harness/motion.py) reads each frame's clock, keeps
  the frames from the touch on and tracks the tab bar's lens, and
  [harness/motiondoc.py](harness/motiondoc.py) makes images 18 to 20 and
  their numbers. The comparison pages draw the clock with the `beat` flag,
  which also flips a block beside it every frame: the recorder only takes
  frames that change, and otherwise starts late after a still screen.
