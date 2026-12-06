import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class VideoExclusion {
  const VideoExclusion(this.bounds);

  // Relative to the video frame, independent of screen size and letterboxing.
  final Rect? bounds;
}

class VideoExclusionScreen extends StatefulWidget {
  const VideoExclusionScreen({
    super.key,
    required this.thumbnail,
    required this.videoSize,
  });

  final Uint8List thumbnail;
  final Size videoSize;

  @override
  State<VideoExclusionScreen> createState() => _VideoExclusionScreenState();
}

class _VideoExclusionScreenState extends State<VideoExclusionScreen> {
  static const _minimumSide = 0.025;
  Offset? _anchor;
  Rect? _bounds;
  bool _drawing = false;

  Offset _fraction(Offset offset, Size size) => Offset(
        (offset.dx / size.width).clamp(0.0, 1.0),
        (offset.dy / size.height).clamp(0.0, 1.0),
      );

  void _finishDrawing() {
    setState(() {
      _drawing = false;
      final bounds = _bounds;
      if (bounds == null ||
          bounds.width < _minimumSide ||
          bounds.height < _minimumSide) {
        _bounds = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const outline = Color(0xFF3DDC84);
    final bounds = _bounds;
    return Scaffold(
      appBar: AppBar(title: const Text('Khoanh ô camera của bạn')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            children: [
              const Text(
                'Kéo từ một góc đến góc đối diện của ô camera của bạn. '
                'MicroAct sẽ bỏ qua vùng này.',
              ),
              const SizedBox(height: 12),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = applyBoxFit(
                      BoxFit.contain,
                      widget.videoSize,
                      constraints.biggest,
                    ).destination;
                    return Center(
                      child: SizedBox.fromSize(
                        size: size,
                        child: GestureDetector(
                          key: const ValueKey('videoExclusionFrame'),
                          behavior: HitTestBehavior.opaque,
                          dragStartBehavior: DragStartBehavior.down,
                          onPanStart: (event) => setState(() {
                            _anchor = _fraction(event.localPosition, size);
                            _bounds = null;
                            _drawing = true;
                          }),
                          onPanUpdate: (event) => setState(() {
                            _bounds = Rect.fromPoints(
                              _anchor!,
                              _fraction(event.localPosition, size),
                            );
                          }),
                          onPanEnd: (_) => _finishDrawing(),
                          onPanCancel: () => setState(() {
                            _drawing = false;
                            _bounds = null;
                          }),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.memory(
                                widget.thumbnail,
                                fit: BoxFit.fill,
                                semanticLabel: 'Khung hình trong video',
                              ),
                              if (bounds != null)
                                Positioned.fromRect(
                                  rect: Rect.fromLTWH(
                                    bounds.left * size.width,
                                    bounds.top * size.height,
                                    bounds.width * size.width,
                                    bounds.height * size.height,
                                  ),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: outline.withValues(alpha: 0.15),
                                      border:
                                          Border.all(color: outline, width: 2),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: bounds == null || _drawing
                    ? null
                    : () => Navigator.pop(context, VideoExclusion(bounds)),
                child: const Text('Gửi phân tích'),
              ),
              TextButton(
                onPressed: _drawing
                    ? null
                    : () => Navigator.pop(context, const VideoExclusion(null)),
                child: const Text('Video không có ô của tôi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
