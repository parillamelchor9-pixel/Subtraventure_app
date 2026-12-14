import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Demonstrates an available drag after five seconds without pointer activity.
/// The overlay never accepts touches or changes the child's blocks.
class IdleDragHint extends StatefulWidget {
  const IdleDragHint({
    super.key,
    required this.child,
    this.enabled = true,
    this.preferredData,
    this.tapTargetKey,
    this.dragSourceKey,
    this.dragTargetKey,
    this.interval = const Duration(seconds: 5),
    this.handWidth = 32,
  });
  final Widget child;
  final Duration interval;
  final double handWidth;
  final bool enabled;
  final int? preferredData;
  final Key? tapTargetKey;
  final Key? dragSourceKey, dragTargetKey;

  @override
  State<IdleDragHint> createState() => _IdleDragHintState();
}

class _IdleDragHintState extends State<IdleDragHint>
    with SingleTickerProviderStateMixin {
  final _content = GlobalKey();
  Timer? _timer;
  Offset? _from, _to;
  final _pointers = <int>{};
  late final _animation =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1500),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _from = null);
        }
      });

  @override
  void initState() {
    super.initState();
    _restart();
  }

  @override
  void didUpdateWidget(covariant IdleDragHint oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.preferredData != widget.preferredData ||
        oldWidget.tapTargetKey != widget.tapTargetKey ||
        oldWidget.dragSourceKey != widget.dragSourceKey ||
        oldWidget.dragTargetKey != widget.dragTargetKey ||
        oldWidget.interval != widget.interval) {
      _restart();
    }
  }

  void _restart() {
    _timer?.cancel();
    _animation.stop();
    _from = null;
    if (widget.enabled && _pointers.isEmpty) {
      _timer = Timer.periodic(widget.interval, (_) => _demonstrate());
    }
  }

  void _touch(PointerEvent event, {bool end = false}) {
    if (end) {
      _pointers.remove(event.pointer);
    } else if (event is PointerDownEvent) {
      _pointers.add(event.pointer);
    }
    setState(_restart);
  }

  void _demonstrate() {
    if (!mounted || !widget.enabled || _pointers.isNotEmpty) return;
    // Dialogs and result overlays must not receive a background hint.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final host = context.findRenderObject();
    if (host is! RenderBox || !host.hasSize) return;
    Offset? source, destination;
    Object? data;
    final targets = <Element>[];
    void visit(Element element) {
      final item = element.widget;
      if (item.key == widget.dragSourceKey && widget.dragSourceKey != null ||
          item.key == widget.dragTargetKey && widget.dragTargetKey != null) {
        final box = element.findRenderObject();
        if (box is RenderBox && box.hasSize) {
          final point = box.localToGlobal(
            box.size.center(Offset.zero),
            ancestor: host,
          );
          if ((Offset.zero & host.size).contains(point)) {
            if (item.key == widget.dragSourceKey) source = point;
            if (item.key == widget.dragTargetKey) destination = point;
          }
        }
      }
      if (widget.tapTargetKey != null && item.key == widget.tapTargetKey) {
        final box = element.findRenderObject();
        if (box is RenderBox && box.hasSize) {
          final point = box.localToGlobal(
            box.size.center(Offset.zero),
            ancestor: host,
          );
          if ((Offset.zero & host.size).contains(point)) {
            source = point;
            destination = point + const Offset(0, 5);
          }
        }
      }
      if (item is Draggable<int> &&
          widget.tapTargetKey == null &&
          widget.dragSourceKey == null &&
          (widget.preferredData == null || item.data == widget.preferredData) &&
          item.maxSimultaneousDrags != 0 &&
          source == null) {
        final box = element.findRenderObject();
        if (box is RenderBox && box.hasSize && box.size.shortestSide > 0) {
          final point = box.localToGlobal(
            box.size.center(Offset.zero),
            ancestor: host,
          );
          if ((Offset.zero & host.size).contains(point)) {
            source = point;
            data = item.data;
          }
        }
      }
      if (item is DragTarget<int>) targets.add(element);
      element.visitChildren(visit);
    }

    _content.currentContext?.visitChildElements(visit);
    for (final element in targets) {
      if (widget.tapTargetKey != null || widget.dragSourceKey != null) break;
      final key = element.widget.key;
      if (key == const ValueKey('ones-column') && data == 10 ||
          key == const ValueKey('tens-column') && data == 1) {
        continue;
      }
      final box = element.findRenderObject();
      if (box is RenderBox && box.hasSize && box.size.shortestSide > 0) {
        final point = box.localToGlobal(
          box.size.center(Offset.zero),
          ancestor: host,
        );
        if ((Offset.zero & host.size).contains(point)) {
          destination = point;
          break;
        }
      }
    }
    if (source == null || destination == null) return;
    setState(() {
      _from = source;
      _to = destination;
    });
    _animation.forward(from: 0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: _touch,
    onPointerMove: _touch,
    onPointerUp: (event) => _touch(event, end: true),
    onPointerCancel: (event) => _touch(event, end: true),
    onPointerSignal: (_) => setState(_restart),
    child: Stack(
      children: [
        KeyedSubtree(key: _content, child: widget.child),
        if (_from != null)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) {
                    final t = Curves.easeInOut.transform(_animation.value);
                    final point = Offset.lerp(_from!, _to!, t)!;
                    return Stack(
                      children: [
                        Positioned(
                          left: point.dx - 12,
                          top: point.dy - 8,
                          child: Opacity(
                            opacity: lerpDouble(
                              1,
                              0,
                              ((t - .85) / .15).clamp(0, 1),
                            )!,
                            child: Image.asset(
                              'assets/images/regrouping/generate_button&icons/hand_for_animation.png',
                              key: const ValueKey('idle-drag-hand'),
                              width: widget.handWidth,
                              height: widget.handWidth * 1.25,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
