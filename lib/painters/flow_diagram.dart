import 'dart:math';
import 'package:flutter/material.dart';
import 'package:syd/models/simulation_model.dart';
import '../../main.dart';

// Node layout positions (normalized 0..1 within canvas)
class NodeLayout {
  static const ramCenter = Offset(0.5, 0.14);
  static const cpuCenter = Offset(0.5, 0.46);
  static const cacheCenter = Offset(0.78, 0.46);
  static const outputCenter = Offset(0.5, 0.79);

  static const nodeW = 0.19;
  static const nodeH = 0.13;
  static const cacheW = 0.15;
  static const cacheH = 0.09;

  static Offset toCanvas(Offset norm, Size size) =>
      Offset(norm.dx * size.width, norm.dy * size.height);

  static Rect nodeRect(Offset center, Size size, {double w = nodeW, double h = nodeH}) {
    final c = toCanvas(center, size);
    return Rect.fromCenter(center: c, width: w * size.width, height: h * size.height);
  }
}

class FlowDiagramPainter extends CustomPainter {
  final SimulationModel model;
  final double animTick; // 0..1 driven by animation controller

  FlowDiagramPainter({required this.model, required this.animTick});

  @override
  void paint(Canvas canvas, Size size) {
    _drawGrid(canvas, size);
    _drawConnections(canvas, size);
    _drawPackets(canvas, size);
    _drawNodes(canvas, size);
    if (model.selectedNode != null) _drawTooltip(canvas, size);
  }

  void _drawGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF00E5FF).withOpacity(0.03)
      ..strokeWidth = 0.5;
    const step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _drawConnections(Canvas canvas, Size size) {
    final running = model.running;

    // RAM -> CPU
    _drawConnection(
      canvas, size,
      NodeLayout.ramCenter, NodeLayout.cpuCenter,
      AppColors.accent2,
      animColor: AppColors.accent,
      animate: running,
      animOffset: 0,
    );

    // CPU -> CACHE
    _drawConnection(
      canvas, size,
      NodeLayout.cpuCenter, NodeLayout.cacheCenter,
      AppColors.accent2,
      animColor: AppColors.accent2,
      animate: running,
      animOffset: 0.3,
      horizontal: true,
    );

    // CACHE -> CPU (return, offset slightly)
    _drawConnectionReturn(canvas, size, running);

    // CPU -> OUTPUT
    _drawConnection(
      canvas, size,
      NodeLayout.cpuCenter, NodeLayout.outputCenter,
      AppColors.accent3,
      animColor: AppColors.accent3,
      animate: running,
      animOffset: 0.6,
    );

    // Bus labels
    _drawBusLabel(canvas, size, 'MEM BUS',
        Offset(size.width * 0.18, size.height * 0.30));
    _drawBusLabel(canvas, size, 'DATA BUS',
        Offset(size.width * 0.18, size.height * 0.63));
    _drawBusLabel(canvas, size, 'L2 CACHE',
        Offset(size.width * 0.645, size.height * 0.41));
  }

  void _drawConnection(
    Canvas canvas, Size size,
    Offset from, Offset to, Color baseColor, {
    required Color animColor,
    required bool animate,
    required double animOffset,
    bool horizontal = false,
  }) {
    final p1 = NodeLayout.toCanvas(from, size);
    final p2 = NodeLayout.toCanvas(to, size);

    // Static base line
    final basePaint = Paint()
      ..color = baseColor.withOpacity(0.2)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(p1, p2, basePaint);

    if (!animate) return;

    // Animated dashed line
    final dashPaint = Paint()
      ..color = animColor.withOpacity(0.75)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()..moveTo(p1.dx, p1.dy)..lineTo(p2.dx, p2.dy);
    _drawDashedPath(canvas, path, dashPaint, dashLen: 6, gapLen: 4,
        offset: ((animTick + animOffset) % 1.0) * 10);

    // Arrow tip
    _drawArrow(canvas, p1, p2, animColor);
  }

  void _drawConnectionReturn(Canvas canvas, Size size, bool animate) {
    final cpuC = NodeLayout.toCanvas(NodeLayout.cpuCenter, size);
    final cacheC = NodeLayout.toCanvas(NodeLayout.cacheCenter, size);
    final offset = size.height * 0.012;

    final p1 = Offset(cacheC.dx - NodeLayout.cacheW * size.width / 2, cacheC.dy + offset);
    final p2 = Offset(cpuC.dx + NodeLayout.nodeW * size.width / 2, cpuC.dy + offset);

    final basePaint = Paint()
      ..color = AppColors.warn.withOpacity(0.15)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;
    canvas.drawLine(p1, p2, basePaint);

    if (!animate) return;

    final dashPaint = Paint()
      ..color = AppColors.warn.withOpacity(0.5)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()..moveTo(p1.dx, p1.dy)..lineTo(p2.dx, p2.dy);
    _drawDashedPath(canvas, path, dashPaint, dashLen: 4, gapLen: 5,
        offset: ((1.0 - animTick + 0.2) % 1.0) * 9);
    _drawArrow(canvas, p1, p2, AppColors.warn, size: 5);
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint, {
    required double dashLen,
    required double gapLen,
    double offset = 0,
  }) {
    final metrics = path.computeMetrics();
    for (final metric in metrics) {
      double dist = -(offset % (dashLen + gapLen));
      while (dist < metric.length) {
        final start = dist.clamp(0.0, metric.length);
        final end = (dist + dashLen).clamp(0.0, metric.length);
        if (end > start) {
          canvas.drawPath(metric.extractPath(start, end), paint);
        }
        dist += dashLen + gapLen;
      }
    }
  }

  void _drawArrow(Canvas canvas, Offset from, Offset to, Color color, {double size = 7}) {
    final dir = (to - from);
    final len = dir.distance;
    if (len < 1) return;
    final norm = dir / len;
    final perp = Offset(-norm.dy, norm.dx);
    final tip = to - norm * (size * 0.5);
    final p1 = tip - norm * size + perp * (size * 0.45);
    final p2 = tip - norm * size - perp * (size * 0.45);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawLine(p1, tip, paint);
    canvas.drawLine(p2, tip, paint);
  }

  void _drawBusLabel(Canvas canvas, Size size, String text, Offset pos) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 8,
          color: AppColors.textMuted,
          letterSpacing: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawPackets(Canvas canvas, Size size) {
    if (!model.running) return;

    // Path endpoints
    final paths = [
      // RAM→CPU
      [NodeLayout.toCanvas(NodeLayout.ramCenter, size),
       NodeLayout.toCanvas(NodeLayout.cpuCenter, size)],
      // CPU→CACHE
      [NodeLayout.toCanvas(NodeLayout.cpuCenter, size),
       NodeLayout.toCanvas(NodeLayout.cacheCenter, size)],
      // CPU→OUTPUT
      [NodeLayout.toCanvas(NodeLayout.cpuCenter, size),
       NodeLayout.toCanvas(NodeLayout.outputCenter, size)],
    ];

    const packetColors = [AppColors.accent, AppColors.accent2, AppColors.accent3];

    for (final pkt in model.dataPackets) {
      if (pkt.pathIndex >= paths.length) continue;
      final endpoints = paths[pkt.pathIndex];
      final from = endpoints[0];
      final to = endpoints[1];
      final pos = Offset.lerp(from, to, pkt.progress)!;
      final color = packetColors[pkt.pathIndex];

      // Glow
      canvas.drawCircle(pos, 4, Paint()..color = color.withOpacity(0.15)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));

      // Packet rect
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: pos, width: 9, height: 5),
        const Radius.circular(2),
      );
      canvas.drawRRect(rect, Paint()..color = color.withOpacity(0.9));
    }
  }

  void _drawNodes(Canvas canvas, Size size) {
    _drawNode(
      canvas, size,
      center: NodeLayout.ramCenter,
      label: 'RAM',
      sublabel: '8 GB DDR5',
      color: AppColors.accent,
      nodeId: NodeId.ram,
      icon: 'ram',
    );
    _drawNode(
      canvas, size,
      center: NodeLayout.cpuCenter,
      label: 'CPU',
      sublabel: '8-Core / 3.8GHz',
      color: AppColors.accent2,
      nodeId: NodeId.cpu,
      icon: 'cpu',
    );
    _drawNode(
      canvas, size,
      center: NodeLayout.cacheCenter,
      label: 'CACHE',
      sublabel: '256 KB L2',
      color: AppColors.warn,
      nodeId: NodeId.cache,
      icon: 'cache',
      width: NodeLayout.cacheW,
      height: NodeLayout.cacheH,
    );
    _drawNode(
      canvas, size,
      center: NodeLayout.outputCenter,
      label: 'OUTPUT',
      sublabel: 'Display / I/O',
      color: AppColors.accent3,
      nodeId: NodeId.output,
      icon: 'output',
    );
  }

  void _drawNode(
    Canvas canvas, Size size, {
    required Offset center,
    required String label,
    required String sublabel,
    required Color color,
    required NodeId nodeId,
    required String icon,
    double width = NodeLayout.nodeW,
    double height = NodeLayout.nodeH,
  }) {
    final rect = NodeLayout.nodeRect(center, size, w: width, h: height);
    final isFault = model.faultNode == nodeId;
    final isSelected = model.selectedNode == nodeId;
    final nodeColor = isFault ? AppColors.accent3 : color;

    // Pulse ring when running
    if (model.running) {
      final ringRadius = rect.width * 0.6 + sin(animTick * 2 * pi) * rect.width * 0.06;
      canvas.drawCircle(
        rect.center,
        ringRadius,
        Paint()
          ..color = nodeColor.withOpacity(0.12 + sin(animTick * 2 * pi) * 0.06)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    // Selection glow
    if (isSelected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.inflate(4), const Radius.circular(16)),
        Paint()..color = nodeColor.withOpacity(0.25)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // Node background
    final bgColor = Color.lerp(AppColors.bg1, nodeColor.withOpacity(0.05), 0.5)!;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(14)),
      Paint()..color = bgColor,
    );

    // Border
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(14)),
      Paint()
        ..color = isFault ? AppColors.accent3 : nodeColor.withOpacity(isSelected ? 1.0 : 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isFault ? 1.5 : 1.0,
    );

    // Draw icon
    _drawNodeIcon(canvas, rect, icon, nodeColor);

    // Label
    final labelTp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: (size.width * 0.028).clamp(8, 11),
          color: nodeColor,
          letterSpacing: 1.5,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    labelTp.paint(canvas,
        Offset(rect.center.dx - labelTp.width / 2, rect.bottom - rect.height * 0.34));

    // Sublabel
    final subTp = TextPainter(
      text: TextSpan(
        text: sublabel,
        style: TextStyle(
          fontFamily: 'sans-serif',
          fontSize: (size.width * 0.022).clamp(7, 9),
          color: AppColors.textMuted,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    subTp.paint(canvas,
        Offset(rect.center.dx - subTp.width / 2, rect.bottom - rect.height * 0.16));

    // Status dot
    final dotColor = isFault ? const Color(0xFFFF3232) : AppColors.ok;
    canvas.drawCircle(
      Offset(rect.right - 8, rect.top + 8),
      4,
      Paint()..color = dotColor,
    );
    // Glow dot
    canvas.drawCircle(
      Offset(rect.right - 8, rect.top + 8),
      6,
      Paint()..color = dotColor.withOpacity(0.3)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }

  void _drawNodeIcon(Canvas canvas, Rect rect, String type, Color color) {
    final paint = Paint()
      ..color = color.withOpacity(0.85)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = color.withOpacity(0.6)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    final cx = rect.center.dx;
    final iconTop = rect.top + rect.height * 0.14;
    final iconH = rect.height * 0.42;
    final iconW = rect.width * 0.55;

    switch (type) {
      case 'ram':
        // Stacked bars
        for (int i = 0; i < 3; i++) {
          final y = iconTop + i * (iconH / 3.5);
          final opacity = 1.0 - i * 0.3;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(cx, y), width: iconW, height: iconH * 0.22),
              const Radius.circular(2),
            ),
            Paint()..color = color.withOpacity(opacity * 0.9),
          );
        }
        break;

      case 'cpu':
        // CPU grid
        final cpuRect = Rect.fromCenter(
            center: Offset(cx, iconTop + iconH * 0.45), width: iconW, height: iconH * 0.8);
        canvas.drawRRect(
            RRect.fromRectAndRadius(cpuRect, const Radius.circular(4)), strokePaint);
        final inner = cpuRect.deflate(cpuRect.width * 0.12);
        canvas.drawRRect(
            RRect.fromRectAndRadius(inner, const Radius.circular(2)),
            Paint()..color = color.withOpacity(0.12));
        // Cross lines
        canvas.drawLine(Offset(inner.left, inner.center.dy),
            Offset(inner.right, inner.center.dy), strokePaint);
        canvas.drawLine(Offset(inner.center.dx, inner.top),
            Offset(inner.center.dx, inner.bottom), strokePaint);
        break;

      case 'cache':
        // Stacked shorter bars
        for (int i = 0; i < 3; i++) {
          final y = iconTop + i * (iconH / 3.8);
          final w = iconW * (1.0 - i * 0.2);
          final opacity = 1.0 - i * 0.35;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(cx, y), width: w, height: iconH * 0.2),
              const Radius.circular(1.5),
            ),
            Paint()..color = color.withOpacity(opacity * 0.85),
          );
        }
        break;

      case 'output':
        // Monitor shape
        final monRect = Rect.fromCenter(
            center: Offset(cx, iconTop + iconH * 0.4), width: iconW, height: iconH * 0.7);
        canvas.drawRRect(
            RRect.fromRectAndRadius(monRect, const Radius.circular(4)), strokePaint);
        final screen = monRect.deflate(monRect.width * 0.1);
        canvas.drawRRect(
            RRect.fromRectAndRadius(screen, const Radius.circular(2)),
            Paint()..color = color.withOpacity(0.1));
        // Stand
        canvas.drawLine(
          Offset(cx, monRect.bottom),
          Offset(cx, monRect.bottom + iconH * 0.2),
          strokePaint,
        );
        canvas.drawLine(
          Offset(cx - iconW * 0.2, monRect.bottom + iconH * 0.2),
          Offset(cx + iconW * 0.2, monRect.bottom + iconH * 0.2),
          strokePaint,
        );
        break;
    }
  }

  void _drawTooltip(Canvas canvas, Size size) {
    final node = model.selectedNode!;
    final info = _nodeInfo[node]!;

    const tooltipW = 200.0;
    const tooltipH = 60.0;
    const margin = 12.0;
    final rect = Rect.fromLTWH(margin, size.height - tooltipH - margin, tooltipW, tooltipH);

    // Background
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      Paint()..color = AppColors.bg1,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      Paint()
        ..color = AppColors.accent.withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5,
    );

    // Title
    final titleTp = TextPainter(
      text: TextSpan(text: info[0], style: const TextStyle(
        fontFamily: 'monospace', fontSize: 10,
        color: AppColors.accent, fontWeight: FontWeight.bold,
      )),
      textDirection: TextDirection.ltr,
    )..layout();
    titleTp.paint(canvas, Offset(rect.left + 10, rect.top + 10));

    // Line 1
    final line1Tp = TextPainter(
      text: TextSpan(text: info[1], style: const TextStyle(
        fontSize: 9, color: AppColors.textPrimary,
      )),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: tooltipW - 20);
    line1Tp.paint(canvas, Offset(rect.left + 10, rect.top + 26));

    // Line 2
    final line2Tp = TextPainter(
      text: TextSpan(text: info[2], style: const TextStyle(
        fontSize: 8.5, color: AppColors.textMuted,
      )),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: tooltipW - 20);
    line2Tp.paint(canvas, Offset(rect.left + 10, rect.top + 42));
  }

  static const Map<NodeId, List<String>> _nodeInfo = {
    NodeId.ram: ['RAM MODULE', 'Random Access Memory — 8GB DDR5', 'Volatile storage, 4800 MT/s rate'],
    NodeId.cpu: ['CPU CORE', '8-Core Central Processing Unit', 'Fetch → Decode → Execute → Write'],
    NodeId.cache: ['L2 CACHE', '256KB per-core fast cache', 'Hit rate: 94.2% | Miss: 180ns'],
    NodeId.output: ['OUTPUT BUS', 'Display + I/O Controller', 'Framebuffer: 4K @ 120Hz refresh'],
  };

  @override
  bool shouldRepaint(FlowDiagramPainter old) => true;
}

// Hit testing helper
NodeId? hitTestNode(Offset pos, Size size) {
  final nodes = {
    NodeId.ram: NodeLayout.nodeRect(NodeLayout.ramCenter, size),
    NodeId.cpu: NodeLayout.nodeRect(NodeLayout.cpuCenter, size),
    NodeId.cache: NodeLayout.nodeRect(NodeLayout.cacheCenter, size,
        w: NodeLayout.cacheW, h: NodeLayout.cacheH),
    NodeId.output: NodeLayout.nodeRect(NodeLayout.outputCenter, size),
  };
  for (final entry in nodes.entries) {
    if (entry.value.contains(pos)) return entry.key;
  }
  return null;
}