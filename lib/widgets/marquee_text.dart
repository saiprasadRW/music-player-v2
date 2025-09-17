import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class MarqueeText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final double velocity; // pixels per second
  final TextAlign textAlign;
  final int maxLines;

  const MarqueeText({
    super.key,
    required this.text,
    required this.style,
    this.velocity = 50.0,
    this.textAlign = TextAlign.center,
    this.maxLines = 1,
  });

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText>
    with SingleTickerProviderStateMixin {
  late final ScrollController _scrollController;
  late final Ticker _ticker;
  bool _isPaused = false;
  bool _shouldScroll = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration elapsed) {
    if (_isPaused || !_shouldScroll || !_scrollController.hasClients) return;

    final double offset = _scrollController.offset + widget.velocity / 60.0;
    final double maxScroll = _scrollController.position.maxScrollExtent;

    if (offset >= maxScroll) {
      _scrollController.jumpTo(0); // seamless loop
    } else {
      _scrollController.jumpTo(offset);
    }
  }

  void _togglePause() {
    if (_shouldScroll) {
      setState(() => _isPaused = !_isPaused);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Measure text width
        final textPainter = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          maxLines: widget.maxLines,
          textDirection: TextDirection.ltr,
        )..layout();

        _shouldScroll = textPainter.width > constraints.maxWidth;

        if (!_shouldScroll) {
          // Just show centered text (no scrolling needed)
          return Text(
            widget.text,
            style: widget.style,
            textAlign: widget.textAlign,
            maxLines: widget.maxLines,
            overflow: TextOverflow.ellipsis,
          );
        }

        // Otherwise → marquee scrolling
        return GestureDetector(
          onTap: _togglePause,
          child: SizedBox(
            height: widget.style.fontSize != null
                ? widget.style.fontSize! * 1.4
                : 30,
            width: double.infinity,
            child: ListView(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildText(),
                const SizedBox(width: 50),
                _buildText(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildText() {
    return Text(
      widget.text,
      style: widget.style,
      textAlign: widget.textAlign,
      maxLines: widget.maxLines,
      overflow: TextOverflow.visible,
    );
  }
}
