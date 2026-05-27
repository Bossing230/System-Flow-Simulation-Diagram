import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:syd/models/simulation_model.dart';
import '../../main.dart';

class SidebarPanel extends StatelessWidget {
  final SimulationModel model;
  const SidebarPanel({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      decoration: const BoxDecoration(
        color: AppColors.bg1,
        border: Border(right: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel('System Metrics'),
                  const SizedBox(height: 8),
                  _MetricRow('CPU Load', '${model.cpu.round()}%',
                      barValue: model.cpu / 100, warn: model.cpu > 80),
                  _MetricRow('RAM Usage', '${model.ram.round()}%',
                      barValue: model.ram / 100, warn: model.ram > 80, color: AppColors.ok),
                  _SimpleMetric('Throughput', '${model.throughput.toStringAsFixed(1)} MB/s'),
                  _SimpleMetric('Packets Sent', '${model.packets}'),
                  _SimpleMetric('Latency',
                      model.running ? '${model.latency} ms' : '-- ms'),
                  _ErrorMetric('Error Rate', model.errorRate),
                  const SizedBox(height: 20),
                  _SectionLabel('Simulation Mode'),
                  const SizedBox(height: 8),
                  _ModeButton(label: '◆  Normal', mode: SimMode.normal, model: model),
                  _ModeButton(label: '▲  Burst Load', mode: SimMode.burst, model: model),
                  _ModeButton(label: '⚠  Stress Test', mode: SimMode.stress, model: model),
                  _ModeButton(label: '✕  Fault Inject', mode: SimMode.fault, model: model),
                  const SizedBox(height: 20),
                  _SectionLabel('Data Path'),
                  const SizedBox(height: 6),
                  Text(
                    'RAM → CPU → Cache → Output',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.textMuted,
                      height: 1.6,
                      fontFamily: GoogleFonts.dmSans().fontFamily,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Bidirectional bus enabled',
                    style: GoogleFonts.spaceMono(
                      fontSize: 9,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: _RunButton(model: model),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.spaceMono(
        fontSize: 9,
        letterSpacing: 1.8,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final double value01;
  final bool warn;
  final Color color;

  const _MetricRow(this.label, this.value, {
    required double barValue,
    this.warn = false,
    this.color = AppColors.accent,
  }) : value01 = barValue;

  @override
  Widget build(BuildContext context) {
    final barColor = warn ? AppColors.warn : color;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              Text(value, style: GoogleFonts.spaceMono(fontSize: 11, color: AppColors.accent)),
            ],
          ),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: value01,
            backgroundColor: Colors.white.withOpacity(0.06),
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
            minHeight: 3,
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _SimpleMetric extends StatelessWidget {
  final String label;
  final String value;
  const _SimpleMetric(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          Text(value, style: GoogleFonts.spaceMono(fontSize: 11, color: AppColors.accent)),
        ],
      ),
    );
  }
}

class _ErrorMetric extends StatelessWidget {
  final String label;
  final double rate;
  const _ErrorMetric(this.label, this.rate);

  @override
  Widget build(BuildContext context) {
    final color = rate > 2 ? AppColors.accent3 : rate > 0.5 ? AppColors.warn : AppColors.ok;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          Text('${rate.toStringAsFixed(1)}%',
              style: GoogleFonts.spaceMono(fontSize: 11, color: color)),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final SimMode mode;
  final SimulationModel model;
  const _ModeButton({required this.label, required this.mode, required this.model});

  @override
  Widget build(BuildContext context) {
    final active = model.mode == mode;
    return GestureDetector(
      onTap: () => model.setMode(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 5),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.accent.withOpacity(0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active ? AppColors.accent : Colors.white.withOpacity(0.08),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.spaceMono(
            fontSize: 10,
            letterSpacing: 0.5,
            color: active ? AppColors.accent : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _RunButton extends StatelessWidget {
  final SimulationModel model;
  const _RunButton({required this.model});

  @override
  Widget build(BuildContext context) {
    final running = model.running;
    return GestureDetector(
      onTap: model.toggleSimulation,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: running ? AppColors.accent3 : AppColors.accent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: (running ? AppColors.accent3 : AppColors.accent).withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          running ? 'STOP SIMULATION' : 'RUN SIMULATION',
          textAlign: TextAlign.center,
          style: GoogleFonts.spaceMono(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
            color: running ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }
}