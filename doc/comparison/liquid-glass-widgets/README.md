# Liquidum and liquid_glass_widgets, measured against UIKit

Both packages draw iOS 26 Liquid Glass in Flutter. This page shows each of
them next to UIKit on the same screen, over the same backgrounds and under the
same touches, so you can see where each one differs from the native widgets.

This comparison was made by Liquidum's author. If liquid_glass_widgets is
set up in a way that doesn't show it at its best, please open an issue: the
harness is in [harness/](harness/) and is easy to rerun.

| | Version | Setup |
|---|---|---|
| UIKit | iOS 26.5 | Native views in the same app: `UITabBar`, `UIGlassEffect`, `UIButton` glass configurations, `UISwitch`, `UISlider`, `UISegmentedControl`, `UIAlertController`, sheet and popover presentations, `UIMenu` |
| Liquidum | 1.0.2 | Defaults |
| liquid_glass_widgets | 1.21.0 | As its README says: `LiquidGlassWidgets.initialize()` and `LiquidGlassWidgets.wrap()`, with `GlassThemeData.ios26()` (see [Limits](#limits)). Default sizes, colors and quality. The tab bar is in a `GlassScaffold`. |

Everything was captured on 2026-11-26 on the iPhone 17 Pro Max simulator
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
| Tab bar, holding a tab | **10.9** | 47.0 |
| Glass shapes over color blocks | **3.5** | 27.0 |
| Glass shapes over white | **0.9** | 4.6 |
| Glass shapes, dark mode | **5.5** | 71.5 |
| Glass buttons | **12.7** | 41.7 |
| Switches at rest | **4.5** | 34.8 |
| Sliders at rest | **3.8** | 14.6 |
| Segmented controls at rest | **14.5** | 34.0 |
| Holding a switch | **10.8** | 31.2 |
| Holding a slider's thumb | **3.6** | 8.1 |
| Holding a segment | **13.0** | 22.5 |
| Alert | **3.9** | 12.1 |
| Sheet, medium detent | **3.1** | 25.6 |
| Popover | **2.8** | 30.5 |
| Pull-down menu | **12.8** | 29.9 |

The rest scenes for controls are over color blocks. Over white and in dark
mode, the means were 10.1 and 9.6 for Liquidum and 32.2 and 33.7 for
liquid_glass_widgets.

Liquidum 1.0.0 scored 25.1 for the buttons and 38.9 for the menu, and
1.0.1 scored 17.5 holding a switch and 11.9 holding a slider's thumb, from
problems this comparison found (see
[Fixed since Liquidum 1.0.0](#fixed-since-liquidum-100)). The other scenes are the
same in every version.

The numbers count shape, position and color together. A switch drawn
2pt smaller counts as a difference, just as a wrong tint does.

## Tab bar

![Tab bars: UIKit, Liquidum, liquid_glass_widgets](1-tab-bar.jpg)

- liquid_glass_widgets' bar is 64pt tall with 20pt margins. UIKit's is 62pt
  with 21pt margins.
- Its glass is clearer and less frosted, with a brighter rim. In dark mode
  over bright content it stays light where UIKit's bar turns dark.
- The selected tab uses the label color rather than the tint, so it is black
  where UIKit's is blue. Its `selectedIconColor` and `selectedLabelColor`
  change that.
- Holding a tab, its lens is larger than UIKit's.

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
- Liquidum 1.0.0's text buttons were 4pt taller than UIKit's in English.
  1.0.1 fixes that (see
  [Fixed since Liquidum 1.0.0](#fixed-since-liquidum-100)).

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
- Liquidum 1.0.1's held thumbs were further from UIKit (17.5 for the
  switch, 11.9 for the slider, behind liquid_glass_widgets' 8.1). 1.0.2
  fixes that (see [Fixed since Liquidum 1.0.0](#fixed-since-liquidum-100)).

## Alert

![Alert](7-alert.jpg)

All three have the same size and layout. liquid_glass_widgets' glass is
less frosted, so more of the colors behind it show through. Without a source view, UIKit
26.5 shows an action sheet as this same alert, and so do both packages.

## Sheet

![Sheet](8-sheet.jpg)

UIKit's medium detent starts 451pt down the screen. liquid_glass_widgets'
starts at 525pt (45% of the screen) and shows a grabber, which UIKit shows
only when asked.

## Popover

![Popover](9-popover.jpg)

UIKit puts the popover above the anchor with an arrow pointing at it.
liquid_glass_widgets' `GlassPopover` grows out of its trigger instead, with
no arrow.

## Pull-down menu

![Pull-down menu](10-menu.jpg)

- From a button in the middle of the screen, UIKit centers the menu on the
  button, and so does Liquidum since 1.0.1. Liquidum 1.0.0 put it against
  the screen's left margin (see
  [Fixed since Liquidum 1.0.0](#fixed-since-liquidum-100)).
- liquid_glass_widgets' menu is 200pt wide, with taller rows and clearer
  glass. UIKit's is 250pt wide.

## Beyond the look

- **Widgets.** liquid_glass_widgets has many more: text fields, search
  bars, list sections and tiles, swipe actions, toasts, progress indicators,
  page controls, steppers and more. Liquidum covers only UIKit's glass
  widgets: the ones above, plus navigation bars and toolbars, the context
  menu, the edit menu and the date picker.
- **Platforms.** liquid_glass_widgets runs on iOS, Android, macOS, web,
  Windows and Linux, with a lighter shader where Impeller isn't available.
  Liquidum refracts on iOS and Android with Impeller and falls back to plain
  frosted glass elsewhere.
- **iOS 27.** liquid_glass_widgets has iOS 27 materials and uses them by
  default. Liquidum follows iOS 26.
- **Dependencies.** Neither depends on anything but Flutter.
  liquid_glass_widgets includes a small iOS plugin.

## Fixed since Liquidum 1.0.0

This comparison turned up three Liquidum problems, two fixed in 1.0.1 and
one in 1.0.2:

- **Text buttons were 4pt too tall in English (fixed in 1.0.1).** UIKit's
  medium text button is 34.33pt tall in English and 38.33pt in Arabic, whose
  system font has a taller line. Liquidum's heights had been measured with
  the simulator in Arabic. UIKit follows the device's language, measured
  here in 39 languages: 4pt taller in Arabic, Persian and Vietnamese, 6pt in
  Thai and Hindi, 9pt in Urdu, for example. Liquidum 1.0.1 does the same,
  and matches UIKit to the pixel in English, Arabic, Thai and Urdu.
- **A pull-down menu from the middle of the screen was misplaced (fixed in
  1.0.1).** When the menu fits neither from the button's left edge nor from
  its right edge, UIKit centers it on the button. Liquidum 1.0.0 pushed it
  against the screen's margin; 1.0.1 centers it.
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

  Liquidum 1.0.2 does the same: 3.6 from UIKit for the held slider (was
  11.9) and 10.8 for the held switch (was 17.5).

## Limits

- **iOS 26.5 only.** The simulator here has no iOS 27, so
  liquid_glass_widgets was set to its iOS 26 theme. Its default iOS 27 theme
  wasn't measured.
- **Defaults.** liquid_glass_widgets was used at its default sizes and
  colors, which it lets you change. Some differences above are its own design
  choices, not mistakes.
- **One device, the simulator.**
- **Not compared yet:** navigation bars and toolbars, the context menu, the
  edit menu, the date picker, and motion over time (only resting and held
  states are shown).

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
- liquid_glass_widgets' side is
  [harness/lgw_comparison.dart](harness/lgw_comparison.dart). To run it, add
  `liquid_glass_widgets: 1.21.0` to `example/pubspec.yaml` and copy the file
  to `example/lib/`.
- [harness/lgwcmp.py](harness/lgwcmp.py) finds each widget's area (where the
  screenshot differs from the bare background, on either side) and computes
  the RMS difference from UIKit over it.
