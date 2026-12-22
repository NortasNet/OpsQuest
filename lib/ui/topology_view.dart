import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../engine/sim_engine.dart';

class TopologyView extends StatefulWidget {
  final SimState state;
  final SimEngine engine;
  final bool showBrokenHighlight;
  final ValueChanged<TopologyNode> onNodeTap;

  const TopologyView({
    super.key,
    required this.state,
    required this.engine,
    required this.showBrokenHighlight,
    required this.onNodeTap,
  });

  @override
  State<TopologyView> createState() => _TopologyViewState();
}

class _TopologyViewState extends State<TopologyView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Color _healthColor(NodeHealth h) => switch (h) {
        NodeHealth.up => OpsColors.emerald,
        NodeHealth.warn => OpsColors.amber,
        NodeHealth.down => OpsColors.rose,
      };

  IconData _kindIcon(NodeKind k) => switch (k) {
        NodeKind.client => Icons.devices_rounded,
        NodeKind.dns => Icons.dns_rounded,
        NodeKind.proxy => Icons.alt_route_rounded,
        NodeKind.app => Icons.hub_rounded,
        NodeKind.container => Icons.inventory_2_rounded,
        NodeKind.database => Icons.storage_rounded,
        NodeKind.server => Icons.memory_rounded,
        NodeKind.pipeline => Icons.rocket_launch_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final nodes = widget.state.level.nodes;
    final edges = widget.state.level.edges;
    final healthMap = {
      for (final n in nodes) n.id: widget.engine.nodeHealth(widget.state, n),
    };

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0B1219),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: OpsColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          return AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              return Stack(
                children: [
                  // Animated grid + edges + moving packets
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _TopologyPainter(
                        nodes: nodes,
                        edges: edges,
                        healthMap: healthMap,
                        progress: _ctrl.value,
                        showBrokenHighlight: widget.showBrokenHighlight,
                      ),
                    ),
                  ),
                  // Tappable node chips
                  for (final node in nodes)
                    _buildNode(
                      node: node,
                      health: healthMap[node.id] ?? NodeHealth.warn,
                      width: w,
                      height: h,
                      pulse: _ctrl.value,
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildNode({
    required TopologyNode node,
    required NodeHealth health,
    required double width,
    required double height,
    required double pulse,
  }) {
    final color = _healthColor(health);
    final isAlert = health == NodeHealth.down && widget.showBrokenHighlight;
    final ring = isAlert ? (0.4 + 0.6 * math.sin(pulse * math.pi * 2).abs()) : 0.0;
    const nodeW = 86.0;
    const nodeH = 66.0;
    final left = (node.x * width - nodeW / 2).clamp(6.0, width - nodeW - 6.0);
    final top = (node.y * height - nodeH / 2).clamp(6.0, height - nodeH - 6.0);

    return Positioned(
      left: left,
      top: top,
      width: nodeW,
      height: nodeH,
      child: GestureDetector(
        onTap: () => widget.onNodeTap(node),
        child: Container(
          decoration: BoxDecoration(
            color: OpsColors.surface.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isAlert ? color.withValues(alpha: 0.5 + 0.5 * ring) : color.withValues(alpha: 0.72),
              width: isAlert ? 2.0 : 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: isAlert ? 0.25 + 0.2 * ring : 0.14),
                blurRadius: isAlert ? 16 : 8,
                spreadRadius: isAlert ? 1 : 0,
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_kindIcon(node.kind), size: 17, color: color),
                  const SizedBox(width: 4),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                node.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 10.2,
                  fontWeight: FontWeight.w600,
                  color: OpsColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopologyPainter extends CustomPainter {
  final List<TopologyNode> nodes;
  final List<TopologyEdge> edges;
  final Map<String, NodeHealth> healthMap;
  final double progress;
  final bool showBrokenHighlight;

  _TopologyPainter({
    required this.nodes,
    required this.edges,
    required this.healthMap,
    required this.progress,
    required this.showBrokenHighlight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle blueprint grid
    final gridPaint = Paint()
      ..color = OpsColors.border.withValues(alpha: 0.22)
      ..strokeWidth = 0.8;
    const step = 24.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final nodeById = {for (final n in nodes) n.id: n};

    for (final edge in edges) {
      final a = nodeById[edge.from];
      final b = nodeById[edge.to];
      if (a == null || b == null) continue;

      final p1 = Offset(a.x * size.width, a.y * size.height);
      final p2 = Offset(b.x * size.width, b.y * size.height);
      final ha = healthMap[a.id] ?? NodeHealth.warn;
      final hb = healthMap[b.id] ?? NodeHealth.warn;

      final linkUp = ha != NodeHealth.down && hb != NodeHealth.down;
      final linkAllGreen = ha == NodeHealth.up && hb == NodeHealth.up;
      final lineColor = linkAllGreen
          ? OpsColors.emerald
          : (linkUp ? OpsColors.amber : (showBrokenHighlight ? OpsColors.rose : OpsColors.textMuted));

      final paint = Paint()
        ..color = lineColor.withValues(alpha: linkAllGreen ? 0.8 : 0.6)
        ..strokeWidth = linkAllGreen ? 2.2 : 1.7
        ..style = PaintingStyle.stroke;

      if (linkUp) {
        canvas.drawLine(p1, p2, paint);
        // Animated packet dot
        final t = (progress + (edge.from.hashCode % 7) * 0.14) % 1.0;
        final pkt = Offset.lerp(p1, p2, t)!;
        final pktPaint = Paint()..color = lineColor;
        canvas.drawCircle(pkt, linkAllGreen ? 4.0 : 3.2, pktPaint);
        canvas.drawCircle(
          pkt,
          linkAllGreen ? 7.5 : 5.5,
          Paint()..color = lineColor.withValues(alpha: 0.25),
        );
      } else {
        // Dashed broken line
        final total = (p2 - p1).distance;
        const dash = 6.0;
        const gap = 5.0;
        for (double d = 0; d < total; d += dash + gap) {
          final start = Offset.lerp(p1, p2, d / total)!;
          final end = Offset.lerp(p1, p2, math.min(d + dash, total) / total)!;
          canvas.drawLine(start, end, paint);
        }
      }

      if (edge.label != null && edge.label!.isNotEmpty) {
        final mid = Offset.lerp(p1, p2, 0.5)! + const Offset(0, -14);
        final tp = TextPainter(
          text: TextSpan(
            text: edge.label,
            style: TextStyle(
              fontFamily: 'JetBrainsMono',
              fontSize: 9.5,
              color: lineColor.withValues(alpha: 0.92),
              fontWeight: FontWeight.w600,
              backgroundColor: const Color(0xCC0B1219),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, mid - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TopologyPainter oldDelegate) => true;
}
