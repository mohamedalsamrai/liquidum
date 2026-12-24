import 'package:flutter/cupertino.dart';
import 'package:flutter/scheduler.dart';

const List<String> photos = <String>[
  'aurora',
  'cinque_terre',
  'fjords',
  'golden_gate',
  'jellyfish',
  'lisbon',
  'matterhorn',
  'milky_way',
  'neuschwanstein',
];

/// Rich, colorful content for the glass to bend: photos, gradients and
/// text, as a real feed has. When [scroll] is true it scrolls itself up and
/// down at a steady speed, so every frame changes what is behind the glass.
class Feed extends StatefulWidget {
  const Feed({
    super.key,
    this.scroll = true,
    this.speed = 1600,
    this.top = 0,
    this.controller,
    this.leading = const <Widget>[],
  });

  final bool scroll;

  /// Logical pixels per second.
  final double speed;

  /// Extra space above the first row.
  final double top;

  /// A scroll controller to use instead of the feed's own, for a large
  /// title that follows the scroll.
  final ScrollController? controller;

  /// Slivers placed above the feed's rows, like a large title.
  final List<Widget> leading;

  @override
  State<Feed> createState() => _FeedState();
}

class _FeedState extends State<Feed> with SingleTickerProviderStateMixin {
  final ScrollController _own = ScrollController();
  Ticker? _ticker;

  ScrollController get _controller => widget.controller ?? _own;

  @override
  void initState() {
    super.initState();
    if (widget.scroll) {
      _ticker = createTicker(_tick)..start();
    }
  }

  void _tick(Duration elapsed) {
    if (!_controller.hasClients) return;
    final ScrollPosition p = _controller.position;
    final double max = p.maxScrollExtent;
    if (max <= 0) return;
    // A triangle wave: down to the end, back up, again.
    final double d = elapsed.inMicroseconds / 1e6 * widget.speed;
    final double period = 2 * max;
    final double phase = d % period;
    p.jumpTo(phase <= max ? phase : period - phase);
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets padding = MediaQuery.paddingOf(context);
    final double width = MediaQuery.sizeOf(context).width;
    final int cache = (width * MediaQuery.devicePixelRatioOf(context)).round();
    return CustomScrollView(
      controller: _controller,
      slivers: <Widget>[
        ...widget.leading,
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            16,
            (widget.leading.isEmpty ? padding.top + 16 : 16) + widget.top,
            16,
            padding.bottom + 16,
          ),
          sliver: SliverList.builder(
            itemCount: 60,
            itemBuilder: (BuildContext context, int i) {
              if (i.isEven) {
                final String name = photos[(i ~/ 2) % photos.length];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Image.asset(
                        'assets/photos/$name.jpg',
                        fit: BoxFit.cover,
                        cacheWidth: cache,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                );
              }
              return _Row(index: i);
            },
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final double hue = (index * 47) % 360;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: <Widget>[
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  HSVColor.fromAHSV(1, hue, 0.75, 0.95).toColor(),
                  HSVColor.fromAHSV(1, (hue + 60) % 360, 0.9, 0.55).toColor(),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Item $index: high-contrast text under the glass',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: CupertinoColors.black,
                  ),
                ),
                const Text(
                  'Secondary line with more words to sample',
                  style: TextStyle(fontSize: 15, color: Color(0xFF6B6B70)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One still photo filling the screen.
class Still extends StatelessWidget {
  const Still({super.key, this.photo = 'lisbon'});

  final String photo;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Image.asset('assets/photos/$photo.jpg', fit: BoxFit.cover),
    );
  }
}
