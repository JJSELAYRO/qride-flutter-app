import 'package:flutter/material.dart';
import 'dart:math' as math;

/// 🎨 Real-time Animated Chart Widget
/// Features:
/// - Smooth animated bars
/// - Real-time data updates
/// - Interactive hover effects
/// - Beautiful gradients and animations
class RealTimeChart extends StatefulWidget {
  final List<Map<String, dynamic>> data;
  final Color primaryColor;
  final Color secondaryColor;
  final Duration animationDuration;
  final double barWidth;
  final double spacing;

  const RealTimeChart({
    super.key,
    required this.data,
    this.primaryColor = Colors.blue,
    this.secondaryColor = Colors.purple,
    this.animationDuration = const Duration(milliseconds: 1000),
    this.barWidth = 24,
    this.spacing = 8,
  });

  @override
  State<RealTimeChart> createState() => _RealTimeChartState();
}

class _RealTimeChartState extends State<RealTimeChart>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  int? _hoveredIndex;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(RealTimeChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _controller.reset();
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data.isEmpty) {
      return _buildEmptyState();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxValue = widget.data
            .map((item) => item['rides'] as int)
            .reduce(math.max)
            .toDouble();

        if (maxValue == 0) {
          return _buildEmptyState();
        }

        return GestureDetector(
          onTapDown: (details) => _handleTap(details, constraints),
          child: CustomPaint(
            size: Size(constraints.maxWidth, constraints.maxHeight),
            painter: ChartPainter(
              data: widget.data,
              animation: _animation,
              maxValue: maxValue,
              primaryColor: widget.primaryColor,
              secondaryColor: widget.secondaryColor,
              barWidth: widget.barWidth,
              spacing: widget.spacing,
              hoveredIndex: _hoveredIndex,
            ),
          ),
        );
      },
    );
  }

  void _handleTap(TapDownDetails details, BoxConstraints constraints) {
    final localPosition = details.localPosition;

    final totalWidth = widget.data.length * (widget.barWidth + widget.spacing) -
        widget.spacing;
    final startX = (constraints.maxWidth - totalWidth) / 2;

    for (int i = 0; i < widget.data.length; i++) {
      final barX = startX + i * (widget.barWidth + widget.spacing);
      if (localPosition.dx >= barX &&
          localPosition.dx <= barX + widget.barWidth) {
        setState(() => _hoveredIndex = _hoveredIndex == i ? null : i);
        return;
      }
    }
    setState(() => _hoveredIndex = null);
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bar_chart_rounded,
            size: 48,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No data available',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class ChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> data;
  final Animation<double> animation;
  final double maxValue;
  final Color primaryColor;
  final Color secondaryColor;
  final double barWidth;
  final double spacing;
  final int? hoveredIndex;

  ChartPainter({
    required this.data,
    required this.animation,
    required this.maxValue,
    required this.primaryColor,
    required this.secondaryColor,
    required this.barWidth,
    required this.spacing,
    this.hoveredIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawAxes(canvas, size);
    _drawBars(canvas, size);
    _drawLabels(canvas, size);
    if (hoveredIndex != null) {
      _drawTooltip(canvas, size);
    }
  }

  void _drawAxes(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey[300]!
      ..strokeWidth = 1;

    // Y-axis
    canvas.drawLine(
      Offset(40, 20),
      Offset(40, size.height - 40),
      paint,
    );

    // X-axis
    canvas.drawLine(
      Offset(40, size.height - 40),
      Offset(size.width - 20, size.height - 40),
      paint,
    );

    // Y-axis labels
    const labelCount = 5;
    for (int i = 0; i <= labelCount; i++) {
      final value = (maxValue / labelCount * i).round();
      final y = size.height - 40 - (i / labelCount * (size.height - 60));

      final textPainter = TextPainter(
        text: TextSpan(
          text: value.toString(),
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
        textDirection: TextDirection.ltr,
      )
        ..layout();

      textPainter.paint(
        canvas,
        Offset(35 - textPainter.width, y - textPainter.height / 2),
      );

      // Grid lines
      if (i > 0) {
        canvas.drawLine(
          Offset(40, y),
          Offset(size.width - 20, y),
          Paint()
            ..color = Colors.grey[200]!
            ..strokeWidth = 0.5,
        );
      }
    }
  }

  void _drawBars(Canvas canvas, Size size) {
    final chartHeight = size.height - 80;
    final chartWidth = size.width - 60;
    final totalBarsWidth = data.length * barWidth + (data.length - 1) * spacing;
    final startX = 40 + (chartWidth - totalBarsWidth) / 2;

    for (int i = 0; i < data.length; i++) {
      final value = data[i]['rides'] as int;
      final barHeight = (value / maxValue) * chartHeight * animation.value;
      final x = startX + i * (barWidth + spacing);
      final y = size.height - 40 - barHeight;

      final isHovered = hoveredIndex == i;
      final scale = isHovered ? 1.1 : 1.0;

      final barRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x - (barWidth * scale - barWidth) / 2,
          y,
          barWidth * scale,
          barHeight,
        ),
        const Radius.circular(4),
      );

      // Bar gradient
      final gradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isHovered
            ? [primaryColor.withOpacity(0.9), secondaryColor.withOpacity(0.9)]
            : [primaryColor.withOpacity(0.7), secondaryColor.withOpacity(0.7)],
      );

      final paint = Paint()
        ..shader = gradient.createShader(barRect.outerRect);

      canvas.drawRRect(barRect, paint);

      // Bar highlight
      if (isHovered) {
        canvas.drawRRect(
          barRect,
          Paint()
            ..color = Colors.white.withOpacity(0.2)
            ..style = PaintingStyle.fill,
        );
      }

      // Animated sparkle effect
      if (animation.value > 0.8) {
        final sparkleY = y + barHeight * 0.2;
        final sparkleX = x + barWidth / 2;

        canvas.drawCircle(
          Offset(sparkleX, sparkleY),
          2 * (animation.value - 0.8) * 5,
          Paint()
            ..color = Colors.white.withOpacity(
                0.6 * (1 - (animation.value - 0.8) * 5))
            ..style = PaintingStyle.fill,
        );
      }
    }
  }

  void _drawLabels(Canvas canvas, Size size) {
    final chartWidth = size.width - 60;
    final totalBarsWidth = data.length * barWidth + (data.length - 1) * spacing;
    final startX = 40 + (chartWidth - totalBarsWidth) / 2;

    for (int i = 0; i < data.length; i++) {
      final label = data[i]['label'] as String;
      final x = startX + i * (barWidth + spacing) + barWidth / 2;

      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )
        ..layout();

      // Rotate labels for better readability
      canvas.save();
      canvas.translate(x, size.height - 25);
      canvas.rotate(-math.pi / 4);
      textPainter.paint(canvas, Offset(-textPainter.width / 2, 0));
      canvas.restore();
    }
  }

  void _drawTooltip(Canvas canvas, Size size) {
    if (hoveredIndex == null || hoveredIndex! >= data.length) return;

    final item = data[hoveredIndex!];
    final value = item['rides'] as int;
    final label = item['label'] as String;

    final chartWidth = size.width - 60;
    final totalBarsWidth = data.length * barWidth + (data.length - 1) * spacing;
    final startX = 40 + (chartWidth - totalBarsWidth) / 2;
    final barX = startX + hoveredIndex! * (barWidth + spacing) + barWidth / 2;

    final tooltipText = '$value rides at $label';
    final textPainter = TextPainter(
      text: TextSpan(
        text: tooltipText,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )
      ..layout();

    final tooltipRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(barX, 40),
        width: textPainter.width + 16,
        height: textPainter.height + 12,
      ),
      const Radius.circular(8),
    );

    // Tooltip background
    canvas.drawRRect(
      tooltipRect,
      Paint()
        ..color = Colors.black.withOpacity(0.8)
        ..style = PaintingStyle.fill,
    );

    // Tooltip text
    textPainter.paint(
      canvas,
      Offset(
        barX - textPainter.width / 2,
        40 - textPainter.height / 2,
      ),
    );

    // Tooltip arrow
    final arrowPath = Path()
      ..moveTo(barX - 6, 52)
      ..lineTo(barX, 58)..lineTo(barX + 6, 52)
      ..close();

    canvas.drawPath(
      arrowPath,
      Paint()
        ..color = Colors.black.withOpacity(0.8)
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(ChartPainter oldDelegate) {
    return oldDelegate.animation != animation ||
        oldDelegate.hoveredIndex != hoveredIndex ||
        oldDelegate.data != data;
  }
}