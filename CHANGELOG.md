## Unreleased

* Fix: the tab bar no longer makes thousands of uniform slots the first time
  it paints its glass
  ([#56](https://github.com/mohamedalsamrai/liquidum/issues/56)). Its tints
  and the glass beside the platter were read through `getUniformVec4Array`,
  which in Flutter 3.50 and earlier makes the array's whole length of float
  slots for every element
  ([flutter/flutter#198379](https://github.com/flutter/flutter/issues/198379)):
  2,868 for each of the bar's four passes, where 148 floats are set. They are
  now set through their place, as the glass's are. The bar drawn without
  glass no longer makes three new slots every frame either.

## 1.1.0

* Fix: a sheet from `showGlassSheet` no longer bounces after every touch on
  its content, a scrolling list's included
  ([#6](https://github.com/mohamedalsamrai/liquidum/issues/6)). Measured on
  UIKit's sheet over a `UITableView`, pressed and scrolled, at heights from
  300pt to the large detent:
  * Let go, the swell stops at rest, as UIKit's does. Before, it sprang 28%
    past rest and back.
  * An opaque sheet, as at the large detent, doesn't swell: UIKit's has no
    glass there to swell. Before, the full-screen sheet swelled under every
    touch.
  * The swell is 4pt on the sheet's long side, before its inset's scale, as
    UIKit's is. Before, it was 4pt on the sheet's width as drawn, 22% more
    at the medium detent.

  UIKit's sheet does stay swollen while its content scrolls, so the
  sheet still swells under a scroll at the medium detent.
* Fix: the sheet's own motion no longer rebuilds its content. Before,
  `builder` ran on every frame of the sheet's springs.
* Fix: glass no longer disappears from a page after going back to it
  ([#12](https://github.com/mohamedalsamrai/liquidum/issues/12)). Glass
  that drew in the frame the page on top left (a button still settling,
  say) asked that page's `GlassBackdrop` for its render object. In debug
  builds that threw and the glass stopped drawing, along with its content,
  until the app restarted. A `GlassBackdrop` that is leaving the tree is no
  longer under any glass.
* Fix: glass in a scrolling list, or on a page sliding in or out, now moves
  with it ([#15](https://github.com/mohamedalsamrai/liquidum/issues/15)).
  Glass told its shaders where it was on screen only as it painted, and
  lists and page transitions move what they hold without painting it again.
  So the glass stayed where it had been, showing only where that overlapped
  where it now was, or not at all: the glass of cards in a `ListView`,
  switch and slider thumbs, the segmented control's selection after
  scrolling it away and back, and the back button during a push. Glass is
  now placed again in each frame it moves, without painting what is on it
  again.
* Fix: the frost of glass beside a `GlassBackdrop` is no longer drawn past
  the edge of a list that clips the glass. Glass that a list clips, or that
  a `CompositedTransformFollower` places, now reads the screen itself
  instead of sharing the backdrop's read, so its frost is clipped and
  placed with it.
* Fix: glass in a `GlassTabScaffold` now takes its light or dark look from
  the tab that is shown
  ([#19](https://github.com/mohamedalsamrai/liquidum/issues/19)). Before,
  it could read the page of another tab, kept hidden under the shown one:
  the tab bar stayed dark over a white page, and glass on the page turned
  dark or light as it scrolled, after what lay at that place on the hidden
  page.
* Fix: a `GlassGroup` now draws its glass where it is when the glass moves
  inside the group, as in a list that scrolls inside it
  ([#17](https://github.com/mohamedalsamrai/liquidum/issues/17)). It drew
  each glass, and the labels on it, where they were when the group last
  painted: a scroll that brought no new glass into the list left the glass
  behind its content, and a row of `GlassButton`s stood still, labels and
  all. Labels that a lone glass draws now move with a list that scrolls
  inside it too.
* New: `GlassButton.semanticLabel` names a button for screen readers in
  place of its label. A button with only an icon had no name, so VoiceOver
  and TalkBack announced it as an unnamed button
  ([#24](https://github.com/mohamedalsamrai/liquidum/issues/24)).
* Fix: screen readers find what a `GlassTabBar` shows, once. The
  minimized bar's circle was there under the selected tab's name while the
  bar showed its tabs, so the selected tab was read twice; the tabs stayed
  while the bar was collapsed into the circle; and the search tab stayed
  while it was opened into its field. The search tab, the field's close
  button and each segment of a `GlassSegmentedControl` are now framed as the
  glass a finger taps, not as their icon or label. The opened search field
  is where it is drawn, for screen readers and its text: it stayed where the
  search circle had been, off the screen
  ([#24](https://github.com/mohamedalsamrai/liquidum/issues/24)).
* Fix: a tap on the status bar scrolls a `GlassPage` to its top, as UIKit
  scrolls a scroll view: quickly, then settling, in about 0.7 to 1s
  depending on the distance, as measured on iOS 26.5. Only the page in
  front scrolls: the one on screen, or one in a sheet over it, not a page
  under it or in a hidden tab. Tapping the
  selected tab again on its first page still does nothing, as in UIKit
  ([#27](https://github.com/mohamedalsamrai/liquidum/issues/27)).
* Fix: at larger text sizes, the bars grow as UIKit's do, as measured on
  iOS 26.5 at each of its twelve text sizes
  ([#23](https://github.com/mohamedalsamrai/liquidum/issues/23)). They
  grew as all of the app's text does, 2.35 times at accessibility extra
  large, so large titles were cut through their letters, bar icons
  overflowed their glass and a tab bar's labels ran into each other. Now a
  large title takes UIKit's size (52pt at accessibility extra large) and its
  row grows to fit it; the items' labels and icons, the inline title and the
  search fields stop growing at the extra extra large size; and a tab bar's
  labels keep their 10pt while its badges grow to 16pt.
* Fix: `GlassBrightness` on a `Glass` follows that glass's own look, as
  UIKit's content on glass does, including a `Glass.brightness` set on it
  ([#33](https://github.com/mohamedalsamrai/liquidum/issues/33)). It read
  the backdrop under it instead, so a label on glass set dark was drawn
  black over a light backdrop, and a label could disagree with its glass.
  Glass whose size changes its look (past 64pt it keeps the system's) now
  tells its content, labels included, at once.
* Fix: a `GlassPage` pushed over a `GlassTabScaffold`, on the navigator
  around it (so that it hides the tab bar, as UIKit's
  `hidesBottomBarWhenPushed`), now keeps the bars of the selected tab's
  page, as a page pushed in the tab does
  ([#22](https://github.com/mohamedalsamrai/liquidum/issues/22)). Its back
  button materializes in place on the push and goes in place on the pop,
  and the platters morph from one page's to the other's, fixed on the
  screen while the page slides. Before, the pushed page's bars slid in and
  out with it, the back button from the screen's right edge.
* Fix: the first glass loads every glass shader
  ([#29](https://github.com/mohamedalsamrai/liquidum/issues/29)). Each
  shader loaded only when glass first drew with it, and Impeller compiled
  it then, holding up that frame: as a list first scrolled under a bar (the
  scroll edge's shader), or as the first popover opened (its shadow's). Now
  they all load, and compile, with the app's first glass.
* Fix: glass in a list that scrolls over a `GlassBackdrop` shares the
  backdrop's reads of the screen, as other glass over it does
  ([#28](https://github.com/mohamedalsamrai/liquidum/issues/28)). It read
  the screen twice for itself, so a page of glass cards over a photo was
  slow to draw: on the iOS simulator, the showcase's Home took 16 to 19ms
  of raster time a frame as it scrolled, now 14ms, and its Glass tab 19.6ms,
  now 14.9ms. The frost the backdrop draws for it is clipped by the list,
  as the glass is. And glass takes the backdrop it is drawn beside: a
  page's bar the page's, and cards in the page a `GlassBackdrop` around
  the photo they are over. Glass in a backdrop takes that backdrop, or one
  within it, never one outside it.
* Fix: the scroll edge effect's blur under a bar is smooth
  ([#26](https://github.com/mohamedalsamrai/liquidum/issues/26)). It took
  its samples on a 5 by 5 grid a sigma apart, so sharp content under the
  bar, as text, showed again and again on that grid, like a screen door.
  It now blurs in two passes, across and then down, each taking a sample
  every quarter sigma: the same blur, without the grid.
* Fix: text under a sheet, a popover, an alert, a menu or a date picker's
  calendar no longer reads through its glass
  ([#25](https://github.com/mohamedalsamrai/liquidum/issues/25)). Glass's
  light blur, the lighter part of its frost, took only the pixels within 2
  of each one, though in large glass its sigma is up to 2.5 points (7.5
  pixels at 3x). So what lay under the glass showed through, most near its
  edges. Glass that floats over content now blurs it in full, across and
  then down: over stripes 4 points apart on the iOS 26.5 simulator, what
  shows through went from 0.9 to 2.9% of their contrast to 0.1 to 0.3%,
  where UIKit's is 0 to 0.1%. Glass in a page keeps its one pass, which
  costs less.
* Fix: glass draws much faster where the GPU is slow to read the screen,
  as on Android. In a debug build on the Android emulator (OpenGL ES), the
  showcase drew 1.6 to 1.9 times as many frames as its tabs scrolled, on a
  busy machine: Home 2.0 times, the Glass tab 1.9 to 2.4, Explore 1.3 to
  2.1, Plan 1.4 to 1.5. With the machine idle, Home went from 19 to 35
  frames a second, and the Glass tab from 28 to 39 (the lighter tabs were
  near 60 already). Home and Plan read the screen half as often in each
  frame (20 times to 10, and 12 to 6), Explore 11 times to 8. What the
  glass looks like is unchanged:
  * Glass reading how bright a `GlassBackdrop` is no longer draws all the
    glass in it again for that, which cost as much as drawing a frame,
    many times a second as a page scrolled: the snapshot of the backdrop
    it reads now leaves out the glass's own passes. And it is taken again
    only when what the backdrop draws changes, not while glass moves over
    a still photo.
  * Glass side by side in a row, column, stack or list, not over a
    `GlassBackdrop`, now shares its reads of the screen, as glass over one
    does: two in all, instead of two for each. Glass with something else
    painted under it after the first glass of them still reads for
    itself. On most GPUs each read copies the whole screen.
  * Glass over one backdrop draws its heavy blur once for all of it that
    is blurred alike, instead of once each, four passes apiece.
  * A `GlassSwitch` or `GlassSlider` thumb, or a `GlassSegmentedControl`
    selection, at rest in an opaque color is drawn as the pill it shows,
    without reading what is behind it.
* Fix: screens with a lot of glass no longer miss frames for the GPU
  ([#28](https://github.com/mohamedalsamrai/liquidum/issues/28)). Glass
  computed its shadow, out to 39 points around it, again in every frame,
  in the pass that draws the glass: on an iPhone that was most of the
  time a frame of the showcase's Home and Glass tabs took. The shadow is
  now made once, into a small image, when the glass's shapes change, and
  painted under the glass, whose pass covers only the glass. In a profile
  build on an iPhone (60 Hz), scrolling Home went from about 18 to 7.8 ms
  of raster time a frame, and the Glass tab from about 18 to 6.4: both now
  draw every frame. On the Android emulator, where reading the screen
  costs most, it changes little (Home went from 36 to 38 frames a second).
  What the glass looks like is unchanged. Its light frost also takes one
  exponential for each pixel, instead of 21.
* Fix: the first time a screen with a lot of glass shows, it no longer
  stalls ([#29](https://github.com/mohamedalsamrai/liquidum/issues/29)).
  Glass set its shaders' uniforms through `FragmentShader` slots: an
  object, with a weak reference, for every float, and each new one went
  through all those made before it. Hundreds for each shader, five
  shaders for each glass: painted for the first time, glass took about 4
  ms each. It now learns where each uniform starts once, and sets it
  there. In a profile build on an iPhone, the first frame of the
  showcase's Home tab went from about 100 to 50 ms (its paint from 74 to
  6), the Glass tab's from 100 to 42, Plan's from 50 to 33, and opening a
  place took half as long to build. Later visits were already smooth.

## 1.0.3

A fix found by measuring Liquidum's navigation bars and toolbars against
UIKit ([doc/comparison/liquid-glass-widgets](doc/comparison/liquid-glass-widgets)).

* Fix: a toolbar's flexible spaces now share its free width equally, as
  UIKit's do, when more than one item or group sits between the first and
  the last, or when the one between them is a group of items. Before, the
  items' centers were spread evenly across the bar, 8pt off UIKit's with
  four icons and up to 17pt off with items of different widths. A single
  item alone between the ends stays centered on the bar, as in UIKit.

## 1.0.2

One more fix found by comparing Liquidum and liquid_glass_widgets against
UIKit ([doc/comparison/liquid-glass-widgets](doc/comparison/liquid-glass-widgets)):
holding a slider's thumb was the one scene where liquid_glass_widgets was
closer to UIKit. Liquidum is now closer in every scene.

* Fix: the held thumbs of `GlassSwitch` and `GlassSlider` now look like
  UIKit's, measured on iOS 26.5 (the held slider went from 11.9 to 3.6
  levels from UIKit, the held switch from 17.5 to 10.8). The slider's lens
  no longer pinches the track under it. Both lenses lift black and
  saturate colors as UIKit's do, blur only near their edge, shade their
  upper-left edge and light their lower-right one, and cast a gray shadow
  tinted by the control's color instead of a black one.

## 1.0.1

Two fixes found by comparing Liquidum and liquid_glass_widgets against
UIKit ([doc/comparison/liquid-glass-widgets](doc/comparison/liquid-glass-widgets)).

* Fix: a `GlassButton` with a label was 4pt too tall in English. Its
  heights had been measured with the simulator in Arabic, whose system font
  has a taller line. Like UIKit's, a button with a label is now 28, 34.33 or
  50.33pt tall in English and taller by the device's language, as measured
  on iOS 26.5 in 39 languages: 4pt in Arabic, Persian and Vietnamese, 6pt
  in Thai and Hindi, 9pt in Urdu, for example.
* Fix: a `GlassButton` or `GlassBarItem` menu that fits neither from the
  button's left edge nor from its right edge is now centered on the button,
  as UIKit's. Before, it was pushed against the screen's left margin.

## 1.0.0

Liquidum 1.0 brings all of UIKit's iOS 26 Liquid Glass to Flutter, each
widget rebuilt from UIKit and measured against it on iOS 26.5: the glass
and its groups, buttons, the switch, slider and segmented control, the tab
bar, navigation bars and toolbars, pull-down and context menus, the edit
menu, the date picker, sheets, alerts, action sheets and popovers. The API
in `package:liquidum/liquidum.dart` is now stable and follows semantic
versioning; `package:liquidum/liquidum_debug.dart` stays outside it.

* `Glass` is now UIKit's glass (`UIGlassEffect`), measured at 30 to 400pt:
  the tab bar's material at any size, with the inputs UIKit gives each size
  (refraction, frost, shadow, and for large glass its fixed appearance and
  bleed), Apple's continuous corners, UIKit's refraction around them (it
  turns well before a side meets its corner, and in large regular glass
  leans toward the center), a `clear` style, `tint` and `brightness`.
  Small glass turns light or dark with what is behind it.
* Breaking: `GlassMaterial` and `Glass.material` are gone; use
  `Glass(style: GlassStyle.regular or GlassStyle.clear)`.
* New: `GlassGroup`, UIKit's glass container (`UIGlassContainerEffect`).
  The `Glass` in it is drawn as one glass whose shapes melt together within
  its `spacing`, with UIKit's union (measured on iOS 26.5): a neck where
  they come within half the spacing, the inputs of its smallest and largest
  glass, one appearance for the group, tints that stay with their glass.
* New: `Glass.visible` materializes and dematerializes the glass as UIKit's
  does when its effect is set in an animation: blur, refraction, color, rim
  and shadow grow or fade together over half a second.
* New: `GlassButton`, UIKit's glass buttons (`UIButton.Configuration`'s
  `glass()`, `prominentGlass()`, `clearGlass()` and
  `prominentClearGlass()`): a label, an icon or both, four sizes, UIKit's
  metrics, and its vibrant label, which takes the colors of the glass
  under it.
* New: `Glass.interactive`, UIKit's interactive glass
  (`UIGlassEffect.isInteractive`): pressed, the glass swells by UIKit's
  points for its size, lightens and glows under the finger, stretches
  toward a drag and springs back, on UIKit's springs.
* New: `GlassSwitch`, `GlassSlider` and `GlassSegmentedControl`, UIKit's
  iOS 26 controls whose thumb or selection is the tab bar's liquid lens:
  a 63 x 28 switch, a 34pt slider, a 32pt segmented control, with UIKit's
  measured geometry, colors, springs and lens for each (the switch's and
  slider's thumbs lift into UIKit's small lens, the selection into the
  bar's), compared with UIKit at rest and in motion.
* New: `GlassPage` and `GlassBarItem`, UIKit's iOS 26 bars over a page: a
  navigation bar of glass (a title, a back button, leading and trailing
  items, a large title that collapses into the bar) and a toolbar or a
  search field at the bottom, with UIKit's metrics, grouping, presses and
  its scroll-edge effect where content scrolls under them, light and dark.
* New: `GlassButton.menu` and `GlassMenuItem`, UIKit's pull-down menus
  (`showsMenuAsPrimaryAction`): a touch opens a 250pt platter of large
  glass that grows out of the button with UIKit's liquid morph (the button
  and the menu melt as two shapes on UIKit's springs, fitted to its frames
  on iOS 26.5) and morphs back into it. UIKit's rows, checkmarks, icons,
  dividers, destructive items and placement (down, or up with the rows
  reversed near the bottom; from the right edge near the screen's right),
  a finger that slides from the button onto a row and lifts, and
  submenus (`GlassMenuItem.submenu`) that open over the menu. `onPressed`
  is now optional on a button with a menu.
* New: `GlassBarItem.menu`: a bar item opens its menu out of its glass, as
  UIKit's (`onPressed` is now optional on an item with a menu). Holding a
  `GlassPage`'s back button for 0.6s opens UIKit's history menu: the titles
  of the pages under it in its navigator, nearest first; lifting the
  finger on one goes back to it.
* New: `GlassContextMenu(items:, child:)`, UIKit's context menus
  (`UIContextMenuInteraction`), measured on iOS 26.5: a resting finger
  grows the view; after 0.8s it lifts over the dimmed screen with its
  shadow and the menu grows out of its center with the liquid morph, 20pt
  beside it on the side with more room. Slide onto a row and lift to
  choose it; a tap outside closes the menu. A shorter touch stays the
  view's own.
* New: `GlassPage`'s bars between two pages, as UIKit's push and pop: the
  bars stay while the pages slide under them; a platter whose items change
  morphs into the other page's, swelling and settling as its items
  crossfade; one on a single page melts into its neighbor or grows out of
  it; the back button and a toolbar on one page only materialize or go;
  titles ride with their pages. A swipe back drives it. Nothing to set.
* New: `GlassEditMenu`, UIKit's edit menu (`UIEditMenuInteraction`) on
  iOS 26.5: the row of actions on a capsule of glass, 15pt below the
  selection (above it without room), growing out of it and shrinking back
  on UIKit's springs; actions that do not fit give way to a chevron that
  melts the capsule into the full menu, Cut, Copy and Paste as tiles
  across its top. For a text field,
  `contextMenuBuilder: GlassEditMenu.builder`; your own actions with
  `GlassEditMenu(anchors:, items:)`.
* New: `GlassDatePicker`, UIKit's compact date picker (`UIDatePicker`,
  `.compact`) on iOS 26.5: the date, the time or both on gray capsules; a
  tap opens UIKit's calendar (the month with its arrows, today in blue,
  the chosen day on a circle, the month and year on wheels from the title)
  or its time wheels on a platter of glass, which grows out of the label
  and unfolds on UIKit's spring, below it or above it near the bottom. A
  tap elsewhere closes it.
* New: `showGlassSheet(context:, builder:, detents:)`, UIKit's sheet
  (`UISheetPresentationController`) on iOS 26.5: it rises over the dimmed
  screen to its smallest detent (`GlassSheetDetent.medium`, `.large` or
  `.height(...)`) on UIKit's spring. Below the large detent it is a panel of
  large glass held 8pt off the screen's sides and bottom, its corners
  concentric with the screen's; dragged up it grows to the screen's width
  and, past halfway, turns opaque. Drag it between its detents, down or a
  tap outside to dismiss it; a finger on it swells it as UIKit's
  interactive glass.
* New: `showGlassAlert(context:, title:, message:, actions:, textFields:)`
  and `showGlassActionSheet(...)`, UIKit's alert (`UIAlertController`) on
  iOS 26.5: a panel of large glass in the middle of the screen with its
  actions (`GlassAlertAction(label:, onPressed:, destructive:, cancel:)`)
  as capsules, side by side for two and stacked otherwise, and optional
  text fields (`GlassAlertTextField`). It grows in from 1.2 times its size
  over the dimmed screen on UIKit's spring and fades away once an action
  is chosen; a finger can slide between the actions before letting go. An
  action sheet that no view presents from is shown the same way (as iOS
  26.5 does), and a tap outside it cancels it.
* New: `showGlassPopover(context:, builder:, size:)`, UIKit's popover
  (`UIPopoverPresentationController`) on iOS 26.5: large glass with
  UIKit's rounded arrow pointing at the widget `context` belongs to,
  placed on the side UIKit picks (above, below, right, left; centered if
  it can be, 10pt inside the screen), sized to its content or `size`. It
  grows out of its arrow as it fades in and goes back into it on UIKit's
  springs; there is no dim, and a tap outside dismisses it.
  `showGlassActionSheet(source:)` shows the action sheet as UIKit does
  when it has a source view: a 240pt popover by it, its actions stacked,
  without its cancel action (a tap outside chooses it).
* Fix: large glass's bleed (alerts, menus, panels over 64pt) is refitted to
  UIKit's over grays as well as colors: it no longer tints glass over white
  (by up to 5 levels), and dark glass over dark or bright backdrops is
  within 1 to 2 levels of UIKit's (was 3 to 17).
* Fix: menu rows with icons but no checkmark start their icon and label
  where UIKit's do (40 and 64pt; 55 and 79 only beside a checkmark).
* Fix: a tinted `Glass` kept its tint while dematerializing
  (`visible: false`); the tint now comes and goes with the glass.
* Fix: hiding glass inside a hidden menu source (a back button with a
  history) now hides it too.
* Fix: a `GlassButton` with a menu inside a `GlassGroup` kept its glass
  while its menu was open; and it no longer adds a layer around its glass.
* Fix: glass in a `GlassGroup` drew its content (a `GlassButton`'s label)
  in the system's look instead of the group's when the group turned light
  or dark with what is behind it.
* Fix: on Android (Impeller's OpenGL ES backend) every glass drew what is
  behind it, and the tab bar its icons and labels, upside down: Flutter
  3.47 no longer stores those textures flipped. Liquidum now needs
  Flutter 3.47 or later.
* Faster: every glass read what is behind it with its own snapshot of the
  page; now one snapshot per drawn frame serves them all (a page of a dozen
  glass buttons and controls took about four times as many while it
  animated).
* Faster: the glass beside a `GlassBackdrop` (over it, in the same `Stack`,
  not inside it) reads the screen twice in all instead of twice each: the
  backdrop draws the frost of all of it right after its content, and then
  each glass is drawn from one read of that. A glass button's label, and a
  bar item's, is drawn in its glass's pass instead of reading the screen
  again. Flinging a page of a dozen glass buttons and controls on Android
  now misses 2% of frames instead of a third (two thirds before any of
  this); on iOS the buttons and bars draw as before, to the level.
* Fix: glass over a backdrop with no background of its own (see-through
  content) took it for black and turned dark.
* Docs: every public member has a doc comment. A new example app,
  `example/lib/showcase.dart`, uses every widget in a travel and home app,
  light and dark, over photos; the README is rewritten around it.

## 0.2.2

* License: Liquidum is now under the MIT License, free for any use,
  commercial included.
* Breaking: the `debug*` parameters of `GlassTabBar` are replaced by a
  `GlassTabBarDebug` widget above the bar, whose `GlassTabBarDebugOptions`
  hold the same settings. `GlassTabBarPhysics`, `GlassAppearance`,
  `GlassTabBarDebugView` and `GlassTabBarOptics` moved to
  `package:liquidum/liquidum_debug.dart`, which is not covered by semantic
  versioning. `GlassSpring`, `GlassShape`, `GlassField`,
  `GlassBackdropState`, `GlassBackdrop.under` and the render objects
  (`RenderGlass`, `RenderGlassTabBar`) are no longer public.
* Backdrop sampling follows drawn frames: no timers or snapshots while idle
  or in the background. Over a still backdrop the bar now stops reading it;
  before, each reading drew frames that called for the next one, up to 20
  readings a second for as long as the bar was shown.

