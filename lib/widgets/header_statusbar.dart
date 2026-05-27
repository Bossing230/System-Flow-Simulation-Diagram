import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:syd/models/simulation_model.dart';
import '../../main.dart';

class AppHeader extends StatelessWidget {
  final SimulationModel model;
  const AppHeader({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    final running = model.running;
    final isFault = model.mode == SimMode.fault && running;
    final isStress = model.mode == SimMode.stress && running;

    final dotColor = !running
        ? AppColors.textMuted
        : isFault
            ? AppColors.accent3
            : isStress
                ? AppColors.warn
                : AppColors.ok;

    return Container(
      height: 48,
      decoration: const BoxDecoration(
        color: AppColors.bg1,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          // Traffic lights
          Row(
            children: [
              _Dot(color: const Color(0xFFFF5F57)),
              const SizedBox(width: 6),
              _Dot(color: const Color(0xFFFEBC2E)),
              const SizedBox(width: 6),
              _Dot(color: const Color(0xFF28C840)),
            ],
          ),
          const SizedBox(width: 16),
          Text(
            'SYSFLOW // MONITOR  v2',
            style: GoogleFonts.spaceMono(
              fontSize: 10,
              color: AppColors.accent,
              letterSpacing: 2.0,
            ),
          ),
          const Spacer(),
          // Status indicator
          _PulsingDot(color: dotColor),
          const SizedBox(width: 8),
          Text(
            model.globalStatus,
            style: GoogleFonts.spaceMono(
              fontSize: 10,
              color: AppColors.textMuted,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  const _Dot({required this.color});
  @override
  Widget build(BuildContext context) =>
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _anim = Tween(begin: 0.4, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Opacity(
        opacity: _anim.value,
        child: Container(
          width: 8, height: 8,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: widget.color.withOpacity(0.6), blurRadius: 6)],
          ),
        ),
      ),
    );
  }
}

class StatusBar extends StatelessWidget {
  final SimulationModel model;
  const StatusBar({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      decoration: const BoxDecoration(
        color: AppColors.bg1,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _SbItem('UPTIME', model.running ? model.uptimeFormatted : '00:00'),
          const SizedBox(width: 24),
          _SbItem('MODE', model.running ? model.modeLabel : '—'),
          const SizedBox(width: 24),
          _SbItem('CYCLE', '${model.cycles}'),
          const Spacer(),
          Flexible(
            child: Text(
              model.logText,
              style: GoogleFonts.spaceMono(fontSize: 9, color: AppColors.accent),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _SbItem extends StatelessWidget {
  final String label;
  final String value;
  const _SbItem(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: GoogleFonts.spaceMono(fontSize: 9, color: AppColors.textMuted)),
        const SizedBox(width: 6),
        Text(value, style: GoogleFonts.spaceMono(fontSize: 9, color: AppColors.textPrimary)),
      ],
    );
  }
}