import 'package:material_ui/material_ui.dart';
import 'package:notepad/core/extensions/context_extensions.dart';

// Wraps a floating overlay bar so it can be dragged anywhere within screen bounds.
class DraggableFloatingBar extends StatefulWidget {
  const DraggableFloatingBar({
    super.key,
    required this.initialOffset,
    required this.child,
  });

  final Offset initialOffset;
  final Widget child;

  @override
  State<DraggableFloatingBar> createState() => _DraggableFloatingBarState();
}

class _DraggableFloatingBarState extends State<DraggableFloatingBar> {
  final GlobalKey _barKey = GlobalKey();
  late Offset _offset = widget.initialOffset;
  bool _hasDragged = false;
  Size _measuredSize = const Size(240, 48);

  @override
  void didUpdateWidget(covariant DraggableFloatingBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_hasDragged && oldWidget.initialOffset != widget.initialOffset) {
      _offset = widget.initialOffset;
    }
  }

  void _updateMeasuredSize() {
    final renderBox = _barKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null && renderBox.hasSize) {
      _measuredSize = renderBox.size;
    }
  }

  Offset _clampOffset(Offset target, BuildContext context) {
    final screenSize = context.screenSize;
    final topBound = context.topPadding + 8.0;
    final bottomBound = (screenSize.height -
            context.viewInsetsBottom -
            _measuredSize.height -
            8.0)
        .clamp(topBound, screenSize.height);
    final maxLeft = (screenSize.width - _measuredSize.width - 8.0).clamp(
      8.0,
      screenSize.width,
    );

    return Offset(
      target.dx.clamp(8.0, maxLeft),
      target.dy.clamp(topBound, bottomBound),
    );
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final previous = _measuredSize;
      _updateMeasuredSize();
      if (_measuredSize != previous && !_hasDragged) {
        final clamped = _clampOffset(_offset, context);
        if (clamped != _offset) {
          setState(() => _offset = clamped);
        }
      }
    });

    final clamped = _clampOffset(_offset, context);

    return Stack(
      children: [
        Positioned(
          left: clamped.dx,
          top: clamped.dy,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onPanUpdate: (details) {
              _updateMeasuredSize();
              setState(() {
                _hasDragged = true;
                _offset = _clampOffset(_offset + details.delta, context);
              });
            },
            child: Material(
              color: Colors.transparent,
              child: KeyedSubtree(key: _barKey, child: widget.child),
            ),
          ),
        ),
      ],
    );
  }
}
