// The colour of the browser's own strips above and below the page on an iPhone or iPad (the clock's row, and what is
// round the address bubble), so a blue page is blue to the edges of the screen (the owner, 2026-12-23).
//
// LCM is drawn in one canvas, so Safari cannot see that a page is blue. So each page that is not the light page colour
// says what it paints at its top and bottom edges ([BrowserEdges]), a watcher at the root looks up what is really in
// front after every frame ([BrowserEdgesWatcher]), and writes the pair into the page's head as the line "lcm-edges".
// A small script in web/index.html turns that line into what Safari follows.
//
// Looking up what is painted, instead of being told by each page as it opens, is what makes it right through pages
// opened and closed, tab changes, sheets and dialogs. Flutter looks up the clock's digits the same way. The line is
// LCM's own because the usual one, "theme-color", is shared: every `Title` writes its own colour there, so a light page
// got blue strips when its name reached the browser's tab (seen in Safari, 2026-12-23).
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../backend/browser_window.dart';
import '../theme/app_tokens.dart';

/// What a page paints in its first and in its last row.
@immutable
class EdgeColours {
  const EdgeColours(this.top, this.bottom);

  final Color top;
  final Color bottom;

  @override
  bool operator ==(Object other) => other is EdgeColours && other.top == top && other.bottom == bottom;

  @override
  int get hashCode => Object.hash(top, bottom);

  /// As the page's head has it: "#011F55 #002F87".
  @override
  String toString() => '${_hex(top)} ${_hex(bottom)}';

  static String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// Where the watcher sends each new pair. A provider, so a test can hand in one that keeps them.
final Provider<void Function(EdgeColours)> browserEdgesSinkProvider = Provider<void Function(EdgeColours)>(
  (Ref ref) => (EdgeColours edges) => writePageEdges('$edges'),
);

/// Says that [child], which fills the screen, paints [top] in its first row and [bottom] in its last. The deepest one
/// at an edge wins. Where nobody follows the strips (the installed apps, a laptop, Android) this is [child] alone.
class BrowserEdges extends ConsumerWidget {
  const BrowserEdges({required this.top, required this.bottom, required this.child, super.key});

  final Color top;
  final Color bottom;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(followsPageEdgesProvider)
      ? AnnotatedRegion<EdgeColours>(value: EdgeColours(top, bottom), child: child)
      : child;
}

/// Stands once, round every page, and tells [browserEdgesSinkProvider] each time the colours at the screen's edges
/// change. An edge no page speaks for is the light page colour, so none is left with the blue of the page before it.
class BrowserEdgesWatcher extends ConsumerWidget {
  const BrowserEdgesWatcher({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(followsPageEdgesProvider)
      ? _EdgesReader(onChanged: ref.watch(browserEdgesSinkProvider), child: child)
      : child;
}

class _EdgesReader extends SingleChildRenderObjectWidget {
  const _EdgesReader({required this.onChanged, required super.child});

  final void Function(EdgeColours) onChanged;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderEdgesReader(onChanged);

  @override
  void updateRenderObject(BuildContext context, _RenderEdgesReader renderObject) => renderObject.onChanged = onChanged;
}

class _RenderEdgesReader extends RenderProxyBox {
  _RenderEdgesReader(this.onChanged);

  void Function(EdgeColours) onChanged;
  EdgeColours? _last;
  bool _waiting = false;

  /// A layer of its own, to look things up in.
  @override
  bool get isRepaintBoundary => true;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _afterNextFrame();
  }

  /// Reads again after the next frame, whoever asks for it: this asks for none itself. (Not from [paint]: a page
  /// under this one repaints without it.)
  void _afterNextFrame() {
    if (_waiting) return;
    _waiting = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _waiting = false;
      if (!attached) return;
      _read();
      _afterNextFrame();
    });
  }

  void _read() {
    final ContainerLayer? painted = layer;
    if (painted is! OffsetLayer || !hasSize || size.isEmpty) return;
    EdgeColours? at(double y) => painted.find<EdgeColours>(painted.offset + Offset(size.width / 2, y));
    final EdgeColours now = EdgeColours(
      at(1)?.top ?? AppColors.canvas,
      at(size.height - 1)?.bottom ?? AppColors.canvas,
    );
    if (now == _last) return;
    _last = now;
    onChanged(now);
  }
}
