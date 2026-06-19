import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// A single marker whose map position tweens smoothly between GPS updates.
class SmoothMarker extends StatefulWidget {
  const SmoothMarker({
    super.key,
    required this.target,
    required this.width,
    required this.height,
    required this.child,
    this.duration = const Duration(milliseconds: 450),
  });

  final LatLng target;
  final double width;
  final double height;
  final Widget child;
  final Duration duration;

  @override
  State<SmoothMarker> createState() => _SmoothMarkerState();
}

class _SmoothMarkerState extends State<SmoothMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late LatLngTween _tween;
  late LatLng _current;

  @override
  void initState() {
    super.initState();
    _current = widget.target;
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _tween = LatLngTween(begin: widget.target, end: widget.target);
    _controller.addListener(_onTick);
  }

  void _onTick() {
    setState(() => _current = _tween.evaluate(_controller));
  }

  @override
  void didUpdateWidget(SmoothMarker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target == widget.target) return;

    _tween = LatLngTween(begin: _current, end: widget.target);
    _controller
      ..duration = widget.duration
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MarkerLayer(
      markers: [
        Marker(
          point: _current,
          width: widget.width,
          height: widget.height,
          child: widget.child,
        ),
      ],
    );
  }
}
