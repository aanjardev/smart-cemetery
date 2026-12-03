import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/navigation.dart';
import '../../core/api.dart';

class NavigationMap extends StatelessWidget {
  const NavigationMap({
    super.key,
    required this.graph,
    required this.route,
    this.plots = const [],
    this.selectedPlotId,
  });
  final NavigationGraph graph;
  final WalkingRoute? route;
  final List<Plot> plots;
  final String? selectedPlotId;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Skema jalur demo • utara di atas'),
      const Text(
        'Biru: rute terpilih. Abu-abu: jalur lain. Angka mengikuti urutan langkah di bawah.',
      ),
      const SizedBox(height: 8),
      Semantics(
        image: true,
        label:
            'Skema jalur sintetis. ${plots.length} petak. Petak tujuan: ${plots.where((p) => p.id == selectedPlotId).map((p) => p.plotNumber).join()}. Rute terpilih: ${route?.nodes.map((n) => n.label).join(', ') ?? 'tidak tersedia'}. Daftar petak dan langkah tersedia di bawah.',
        child: SizedBox(
          height: 280,
          width: double.infinity,
          child: ClipRect(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: CustomPaint(
                painter: _GraphPainter(
                  graph,
                  route,
                  Theme.of(context).colorScheme,
                  plots,
                  selectedPlotId,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _GraphPainter extends CustomPainter {
  _GraphPainter(
    this.graph,
    this.route,
    this.colors,
    this.plots,
    this.selectedPlotId,
  );
  final NavigationGraph graph;
  final WalkingRoute? route;
  final ColorScheme colors;
  final List<Plot> plots;
  final String? selectedPlotId;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = colors.surfaceContainerLow,
    );
    if (graph.nodes.isEmpty) return;
    final latitudes = [
      ...graph.nodes.map((n) => n.latitude),
      ...plots.map((p) => p.latitude),
    ];
    final longitudes = [
      ...graph.nodes.map((n) => n.longitude),
      ...plots.map((p) => p.longitude),
    ];
    final minLat = latitudes.reduce(math.min),
        maxLat = latitudes.reduce(math.max);
    final minLon = longitudes.reduce(math.min),
        maxLon = longitudes.reduce(math.max);
    final correction = math
        .cos((minLat + maxLat) / 2 * math.pi / 180)
        .abs()
        .clamp(0.001, 1.0);
    final width = math.max((maxLon - minLon) * correction, 0.000001);
    final height = math.max(maxLat - minLat, 0.000001);
    final scale = math.min(
      (size.width - 64) / width,
      (size.height - 64) / height,
    );
    final points = {
      for (final node in graph.nodes)
        node.id: Offset(
          size.width / 2 +
              (node.longitude - (minLon + maxLon) / 2) * correction * scale,
          size.height / 2 - (node.latitude - (minLat + maxLat) / 2) * scale,
        ),
    };
    final line = Paint()
      ..color = Colors.grey
      ..strokeWidth = 3;
    for (final edge in graph.edges) {
      canvas.drawLine(points[edge.from]!, points[edge.to]!, line);
    }
    final path = route?.nodes ?? <NavigationNode>[];
    line
      ..color = Colors.blue.shade700
      ..strokeWidth = 6;
    for (var index = 1; index < path.length; index++) {
      canvas.drawLine(
        points[path[index - 1].id]!,
        points[path[index].id]!,
        line,
      );
    }
    for (final plot in plots) {
      final point = Offset(
        size.width / 2 +
            (plot.longitude - (minLon + maxLon) / 2) * correction * scale,
        size.height / 2 - (plot.latitude - (minLat + maxLat) / 2) * scale,
      );
      final color = switch (plot.status) {
        'AVAILABLE' => Colors.green,
        'RESERVED' => Colors.orange,
        'OCCUPIED' => Colors.indigo,
        'RESTRICTED' => Colors.red,
        _ => Colors.grey,
      };
      canvas.drawRect(
        Rect.fromCenter(center: point, width: 8, height: 8),
        Paint()..color = color,
      );
      if (plot.id == selectedPlotId) {
        canvas.drawCircle(
          point,
          11,
          Paint()
            ..color = colors.onSurface
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      final label = TextPainter(
        text: TextSpan(
          text: plot.plotNumber,
          style: TextStyle(
            fontSize: 9,
            color: colors.onSurface,
            backgroundColor: colors.surface,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, point + const Offset(6, -8));
    }
    for (final node in graph.nodes) {
      final point = points[node.id]!;
      final index = path.indexWhere((n) => n.id == node.id);
      canvas.drawCircle(
        point,
        index < 0 ? 5 : 12,
        Paint()
          ..color = index < 0 ? colors.onSurfaceVariant : Colors.blue.shade700,
      );
      if (index >= 0) {
        final text = TextPainter(
          text: TextSpan(
            text: '${index + 1}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(canvas, point - Offset(text.width / 2, text.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GraphPainter oldDelegate) =>
      oldDelegate.graph != graph ||
      oldDelegate.route != route ||
      oldDelegate.plots != plots ||
      oldDelegate.selectedPlotId != selectedPlotId ||
      oldDelegate.colors != colors;
}
