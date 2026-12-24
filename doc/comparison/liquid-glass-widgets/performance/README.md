# Liquidum and liquid_glass_widgets on Android phones

Both packages were timed on the same three Android phones, in the same app,
running the same scenes one after the other. This page gives the frame
timings, how the scenes were matched, and where they could not be matched.

This comparison was made by Liquidum's author. If liquid_glass_widgets is
set up in a way that doesn't show it at its best, please open an issue: the
harness is in [harness/](harness/) and the raw numbers are in
[results/](results/).

| | Version | Setup |
|---|---|---|
| Liquidum | `main` at 0d0ff01: 1.1.0 and the unreleased tab bar fix from #57 | Defaults. |
| liquid_glass_widgets | 1.30.0 | As its README says: `LiquidGlassWidgets.initialize()` and `LiquidGlassWidgets.wrap()`, with `GlassThemeData.ios26()`, as in the [visual comparison](../README.md). Default quality for each widget, and `adaptiveQuality` left off, which is its default. |

Everything ran on 2026-12-16 in AWS Device Farm, with Flutter 3.50.3, a
profile build and Impeller on Vulkan on all three phones.

| Phone | GPU | Screen | Drew at |
|---|---|---|---|
| Google Pixel 6 | Mali (Tensor) | 1080×2358 | 90 Hz |
| Samsung Galaxy S24 Ultra | Adreno (Snapdragon 8 Gen 3) | 1440×3078 | 120 Hz |
| Xiaomi Redmi Note 13 5G | Mali (Dimensity) | 1080×2400 | 120 Hz |

## Method

Each scene animates by itself, with the same scripted finger or timer for
both packages, over the same photos and text. It is timed with
`FrameTiming` for 10 seconds after 2 seconds of warm-up. The app runs every
scene twice. In the first pass Liquidum's version of each scene runs just
before liquid_glass_widgets'; in the second pass the order is swapped, so
neither package always runs on a warmer phone. The two passes agreed within
a few percent, and each number below is their mean.

A frame is late when it took longer than the screen's frame budget: 11.1 ms
at 90 Hz and 8.3 ms at 120 Hz. Raster times are the GPU thread's work for a
frame, given as mean / 90th percentile.

The app took a screenshot of every scene during its warm-up, to check that
each one drew what it should. Here are the Galaxy S24 Ultra's, each
Liquidum scene beside liquid_glass_widgets':

![Every scene on the Galaxy S24 Ultra](scenes-galaxy-s24-ultra.jpg)

## The scenes

| Scene | Liquidum | liquid_glass_widgets |
|---|---|---|
| Tab scaffold over a scrolling list | `GlassTabScaffold` with four tabs, one with a badge | `GlassScaffold` with `GlassTabBar.bottom`, four tabs, no badge |
| Large-title page, scrolling | `GlassPage` with a large title, a back button, two bar buttons and a three-button toolbar | `GlassAppBar.pinned` with the same buttons, a `GlassLargeTitle` and a `GlassToolbar` of three `GlassIconButton`s |
| 12 separate glass shapes | 12 `Glass` over one `GlassBackdrop` | 12 `GlassContainer`s in one `GlassBackdropGroup`, same sizes, places and radii |
| 12 separate glass shapes, `premium` | no counterpart | the same with `quality: GlassQuality.premium` and `useOwnLayer: true` |
| Five merging shapes | `GlassGroup` of five 64 px shapes | `AdaptiveLiquidGlassLayer` (premium, `blendAmount: 20`) of five 64 px `GlassContainer`s |
| Controls under a finger | `GlassSlider`, `GlassSwitch`, `GlassSegmentedControl` | `GlassSlider`, `GlassSwitch`, `GlassSegmentedControl` |
| Dragging the tab bar's lens | the finger slides along `GlassTabBar` | the finger slides along `GlassTabBar` |
| Switching tabs every 400 ms | `GlassTabScaffold` | `GlassScaffold` with `GlassTabBar.bottom` |
| Opening and closing a sheet | `showGlassSheet` at the medium detent | `GlassModalSheet.show` at its default half height |
| Glass at rest | four `Glass` and a tab bar over still content | four `GlassContainer`s and a tab bar over still content |

Where the two could not be matched:

- **Badges:** liquid_glass_widgets' `GlassTab` has no badge, so only
  Liquidum's tab bar draws one.
- **Quality:** Liquidum has one quality. liquid_glass_widgets draws body
  glass such as `GlassContainer` at `standard` by default, a lighter shader
  than its `premium`, and its bars, lenses and sheets at `premium`. The
  12-shape scene was run at both of its levels.
- **Pages:** liquid_glass_widgets has no single widget for a large-title
  page with a toolbar, so its page is built from its app bar, large title
  and toolbar over the same scroll view.
- **Sheets:** the two sheets come to slightly different heights and use
  different springs, so they draw a different number of frames per opening.
  Only their late frames and raster times are compared.

## Results

Frames per second, late frames, and raster time (mean / 90th percentile).
For the sheet, which rests between openings, the frame count replaces the
frames per second.

### Google Pixel 6

| Scenario | Liquidum | liquid_glass_widgets |
|---|---|---|
| A scrolling list without glass | 90 fps, 0.1% late, 3.1 / 4.0 ms | same app, no glass |
| Tab scaffold over a scrolling list | 90 fps, 0.2% late, 4.0 / 5.2 ms | 90 fps, 0% late, 4.4 / 5.6 ms |
| Large-title page, scrolling | 90 fps, 0.4% late, 3.9 / 5.0 ms | 90 fps, 0% late, 4.9 / 6.1 ms |
| 12 separate glass shapes | 90 fps, 0.2% late, 5.8 / 7.3 ms | 90 fps, 0.2% late, 5.3 / 6.9 ms |
| 12 separate glass shapes, `premium` | no counterpart | 90 fps, 0.8% late, 7.3 / 9.1 ms |
| Five merging shapes | 90 fps, 0.1% late, 3.7 / 4.7 ms | 90 fps, 0.1% late, 3.9 / 5.1 ms |
| Controls under a finger | 90 fps, 0% late, 3.2 / 4.2 ms | 90 fps, 0.1% late, 3.7 / 5.0 ms |
| Dragging the tab bar's lens | 90 fps, 0.1% late, 4.1 / 5.5 ms | 90 fps, 0.1% late, 4.2 / 5.4 ms |
| Switching tabs every 400 ms | 90 fps, 0.1% late, 4.2 / 5.5 ms | 90 fps, 0% late, 3.9 / 5.1 ms |
| Opening and closing a sheet | 2% late, 719 frames, 4.7 / 7.1 ms | 6% late, 500 frames, 6.2 / 9.5 ms |
| Glass at rest | no frames | no frames |

### Samsung Galaxy S24 Ultra

| Scenario | Liquidum | liquid_glass_widgets |
|---|---|---|
| A scrolling list without glass | 120 fps, 0% late, 1.1 / 1.5 ms | same app, no glass |
| Tab scaffold over a scrolling list | 120 fps, 0% late, 2.5 / 2.9 ms | 120 fps, 0% late, 2.8 / 3.2 ms |
| Large-title page, scrolling | 112 fps, 21% late, 5.4 / 12.9 ms | 108 fps, 77% late, 8.9 / 10.2 ms |
| 12 separate glass shapes | 98 fps, 16% late, 7.7 / 21.5 ms | 120 fps, 0% late, 5.8 / 6.4 ms |
| 12 separate glass shapes, `premium` | no counterpart | 101 fps, 93% late, 9.8 / 11.1 ms |
| Five merging shapes | 120 fps, 0% late, 3.6 / 4.4 ms | 120 fps, 0.1% late, 4.3 / 5.3 ms |
| Controls under a finger | 120 fps, 0.4% late, 1.9 / 2.2 ms | 117 fps, 8.6% late, 4.4 / 7.3 ms |
| Dragging the tab bar's lens | 120 fps, 0.8% late, 3.5 / 4.5 ms | 115 fps, 14% late, 5.3 / 10.1 ms |
| Switching tabs every 400 ms | 120 fps, 0% late, 3.1 / 3.4 ms | 120 fps, 0% late, 4.2 / 5.1 ms |
| Opening and closing a sheet | 52% late, 718 frames, 8.7 / 14.2 ms | 63% late, 550 frames, 8.8 / 13.2 ms |
| Glass at rest | no frames | no frames |

### Xiaomi Redmi Note 13 5G

| Scenario | Liquidum | liquid_glass_widgets |
|---|---|---|
| A scrolling list without glass | 120 fps, 0.2% late, 2.0 / 3.7 ms | same app, no glass |
| Tab scaffold over a scrolling list | 81 fps, 97% late, 12.0 / 13.7 ms | 76 fps, 99% late, 13.0 / 15.4 ms |
| Large-title page, scrolling | 32 fps, 100% late, 30.5 / 32.7 ms | 43 fps, 100% late, 23.3 / 25.6 ms |
| 12 separate glass shapes | 25 fps, 100% late, 39.2 / 40.3 ms | 18 fps, 100% late, 54.2 / 55.2 ms |
| 12 separate glass shapes, `premium` | no counterpart | 26 fps, 100% late, 38.3 / 39.4 ms |
| Five merging shapes | 55 fps, 100% late, 17.2 / 21.6 ms | 49 fps, 100% late, 19.3 / 23.9 ms |
| Controls under a finger | 120 fps, 0% late, 1.6 / 3.1 ms | 120 fps, 0% late, 3.5 / 4.6 ms |
| Dragging the tab bar's lens | 80 fps, 96% late, 12.1 / 14.2 ms | 55 fps, 99% late, 17.0 / 21.0 ms |
| Switching tabs every 400 ms | 82 fps, 98% late, 11.9 / 14.1 ms | 77 fps, 99% late, 12.8 / 15.4 ms |
| Opening and closing a sheet | 88% late, 174 frames, 39.5 / 57.3 ms | 93% late, 50 frames, 16.7 / 28.9 ms |
| Glass at rest | no frames | no frames |

In an earlier run (see [Performance on Android](../../../../README.md#performance-on-android))
the Redmi drew at 60 Hz. This time it drew at 120 Hz, so its frames are
counted against 8.3 ms and its rows can't be compared with that run's.

## What the numbers show

- **Neither package draws at rest.** Both schedule no frames once nothing
  moves.
- **On the Pixel 6 both hold 90 fps everywhere.** Raster times are within
  1.5 ms of each other in every scene. Liquidum's are lower in most scenes,
  and higher on the 12 shapes and on switching tabs.
- **Liquidum is ahead under the finger.** On the Galaxy S24 Ultra its
  controls and tab bar lens hold 120 fps with under 1% late frames, where
  liquid_glass_widgets has 9% and 14%. On the Redmi the lens drags at 80 fps
  against 55.
- **Liquidum is slower with many separate shapes at liquid_glass_widgets'
  default quality.** On the Galaxy S24 Ultra, 12 `Glass` drop to 98 fps
  with 16% late frames, while 12 `standard` `GlassContainer`s hold 120 fps.
  At `premium`, liquid_glass_widgets drops to 101 fps there, about level
  with Liquidum, and 93% of its frames are late. On the Redmi, Liquidum is
  ahead of `standard` (25 fps against 18) and level with `premium`.
- **Liquidum's page is slower on the Redmi.** `GlassPage` scrolls at 32 fps
  there against 43 for liquid_glass_widgets' app bar, large title and
  toolbar. On the Galaxy S24 Ultra it has fewer late frames (21% against
  77%) but a slower 90th percentile (12.9 ms against 10.2).
- **Sheets are costly in both.** On the Redmi neither is smooth:
  Liquidum's sheet drew 174 frames at about 40 ms of raster each, and
  liquid_glass_widgets' drew only 50 frames in the same 10 seconds.
- **The remaining scenes are close.** The tab scaffold, merging shapes and
  tab switching differ by a few frames per second at most, and Liquidum's
  raster times are a little lower on the Galaxy S24 Ultra and the Redmi.

## Running it again

[harness/](harness/) holds the benchmark app's code: the scenes for each
package (`scenarios.dart`, `lgw_scenarios.dart`), the runner (`main.dart`),
its tests, the Device Farm test spec (`testspec.yml`) and the CodeBuild spec
that built the APK (`buildspec.yml`).

1. In a checkout of this repository, make an Android app in `benchmark/`
   with `flutter create --platforms=android --org dev.liquidum
   --project-name liquidum_bench benchmark`.
2. Copy `lib/`, `test/` and `pubspec.yaml` from the harness into it, and
   `example/assets/photos/` to `benchmark/assets/photos/`.
3. Build a profile APK with `flutter build apk --profile`, or in CodeBuild
   with `buildspec.yml`.
4. In Device Farm, run the APK with `testspec.yml` as a custom environment
   test spec on an Appium Python test package (any small placeholder
   package will do). Each phone takes about 10 minutes.
5. Each phone's `results.jsonl` holds one `LIQUIDUM_BENCH` line per scene
   and pass, and `shots/` holds the screenshots. Running with
   `--dart-define=ONLY=<name>` runs one pair of scenes.
