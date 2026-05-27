import 'package:flutter/material.dart';
import 'package:syd/painters/flow_diagram.dart';
import 'package:syd/widgets/header_statusbar.dart';
import 'package:syd/widgets/sidebar_panel.dart';
import 'package:syd/models/simulation_model.dart';
import '../../main.dart';

class SimulationScreen extends StatefulWidget {
  const SimulationScreen({super.key});

  @override
  State<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState extends State<SimulationScreen>
    with SingleTickerProviderStateMixin {
  late SimulationModel _model;
  late AnimationController _animCtrl;

  @override
  void initState() {
    super.initState();
    _model = SimulationModel();
    _model.addListener(_onModelChange);

    // Continuous animation ticker for smooth diagram updates
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  void _onModelChange() => setState(() {});

  @override
  void dispose() {
    _model.removeListener(_onModelChange);
    _model.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg0,
      body: Column(
        children: [
          AppHeader(model: _model),
          Expanded(
            child: Row(
              children: [
                SidebarPanel(model: _model),
                Expanded(child: _buildCanvas()),
              ],
            ),
          ),
          StatusBar(model: _model),
        ],
      ),
    );
  }

  Widget _buildCanvas() {
    return AnimatedBuilder(
      animation: _animCtrl,
      builder: (context, _) {
        return GestureDetector(
          onTapDown: (details) => _handleTap(details.localPosition, context),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              return CustomPaint(
                size: size,
                painter: FlowDiagramPainter(
                  model: _model,
                  animTick: _animCtrl.value,
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _handleTap(Offset localPos, BuildContext context) {
    // We need to find the size from the canvas
    final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    // Calculate canvas area offset (after sidebar)
    final sidebarWidth = 220.0;
    final headerHeight = 48.0;
    final canvasPos = Offset(localPos.dx, localPos.dy);
    final canvasSize = Size(
      renderBox.size.width - sidebarWidth,
      renderBox.size.height - headerHeight - 36,
    );

    final hit = hitTestNode(canvasPos, canvasSize);
    if (hit != null && hit == _model.selectedNode) {
      _model.selectNode(null);
    } else {
      _model.selectNode(hit);
    }
  }
}