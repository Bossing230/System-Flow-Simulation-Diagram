import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';

enum SimMode { normal, burst, stress, fault }

enum NodeId { ram, cpu, cache, output }

class ModeConfig {
  final double cpuTarget;
  final double ramTarget;
  final double tpTarget;
  final int latBase;
  final double errBase;
  final int packetRateMs;

  const ModeConfig({
    required this.cpuTarget,
    required this.ramTarget,
    required this.tpTarget,
    required this.latBase,
    required this.errBase,
    required this.packetRateMs,
  });
}

const Map<SimMode, ModeConfig> modeConfigs = {
  SimMode.normal: ModeConfig(cpuTarget: 45, ramTarget: 38, tpTarget: 2.4, latBase: 12, errBase: 0.1, packetRateMs: 1200),
  SimMode.burst:  ModeConfig(cpuTarget: 82, ramTarget: 71, tpTarget: 9.1, latBase: 28, errBase: 0.4, packetRateMs: 500),
  SimMode.stress: ModeConfig(cpuTarget: 97, ramTarget: 93, tpTarget: 14.8, latBase: 64, errBase: 1.8, packetRateMs: 350),
  SimMode.fault:  ModeConfig(cpuTarget: 55, ramTarget: 44, tpTarget: 1.1, latBase: 180, errBase: 12.4, packetRateMs: 2000),
};

const Map<SimMode, List<String>> modeLogs = {
  SimMode.normal: [
    'Nominal throughput maintained',
    'Cache hit rate: 94.2%',
    'Bus arbitration stable',
    'Pipeline efficiency: 97.1%',
    'Prefetch: 12 blocks queued',
  ],
  SimMode.burst: [
    'BURST MODE ACTIVE',
    'Packet queue growing',
    'Thermal throttle: +2%',
    'DMA burst detected on bus',
    'Cache pressure elevated',
  ],
  SimMode.stress: [
    'WARNING: CPU @ 97%',
    'Memory bandwidth saturated',
    'Queue depth: 512 pkts',
    'Thermal limit approaching',
    'Swap pressure: HIGH',
  ],
  SimMode.fault: [
    'ERROR: Node fault injected',
    'Retry storm detected',
    'Dropped packets: 41',
    'Failover path engaged',
    'Recovery in progress...',
  ],
};

class DataPacket {
  final String id;
  double progress; // 0.0 to 1.0
  final int pathIndex; // 0=ram→cpu, 1=cpu→cache, 2=cpu→output
  final double speed;

  DataPacket({
    required this.id,
    required this.pathIndex,
    required this.speed,
    this.progress = 0.0,
  });
}

class SimulationModel extends ChangeNotifier {
  bool _running = false;
  SimMode _mode = SimMode.normal;
  NodeId? _faultNode;
  NodeId? _selectedNode;

  double _cpu = 0;
  double _ram = 0;
  double _throughput = 0;
  int _latency = 0;
  double _errorRate = 0;
  int _packets = 0;
  int _cycles = 0;
  Duration _uptime = Duration.zero;

  String _logText = 'Awaiting simulation start...';
  int _logIndex = 0;

  final List<DataPacket> _dataPackets = [];
  final Random _rng = Random();

  Timer? _metricTimer;
  Timer? _logTimer;
  Timer? _uptimeTimer;
  Timer? _packetTimer;
  DateTime? _startTime;

  // Getters
  bool get running => _running;
  SimMode get mode => _mode;
  NodeId? get faultNode => _faultNode;
  NodeId? get selectedNode => _selectedNode;
  double get cpu => _cpu;
  double get ram => _ram;
  double get throughput => _throughput;
  int get latency => _latency;
  double get errorRate => _errorRate;
  int get packets => _packets;
  int get cycles => _cycles;
  Duration get uptime => _uptime;
  String get logText => _logText;
  List<DataPacket> get dataPackets => List.unmodifiable(_dataPackets);

  void setMode(SimMode m) {
    _mode = m;
    if (_running) _applyModeEffects();
    notifyListeners();
  }

  void selectNode(NodeId? node) {
    _selectedNode = node;
    notifyListeners();
  }

  void toggleSimulation() {
    if (_running) {
      _stopSimulation();
    } else {
      _startSimulation();
    }
  }

  void _startSimulation() {
    _running = true;
    _startTime = DateTime.now();
    _cycles = 0;
    _packets = 0;
    _dataPackets.clear();
    _applyModeEffects();
    _startMetrics();
    _startLog();
    _startUptime();
    _startPackets();
    notifyListeners();
  }

  void _stopSimulation() {
    _running = false;
    _faultNode = null;
    _selectedNode = null;
    _metricTimer?.cancel();
    _logTimer?.cancel();
    _uptimeTimer?.cancel();
    _packetTimer?.cancel();
    _dataPackets.clear();
    _cpu = 0; _ram = 0; _throughput = 0;
    _latency = 0; _errorRate = 0; _packets = 0; _cycles = 0;
    _uptime = Duration.zero;
    _logText = 'Simulation stopped.';
    notifyListeners();
  }

  void _applyModeEffects() {
    if (_mode == SimMode.fault) {
      final nodes = NodeId.values;
      _faultNode = nodes[_rng.nextInt(nodes.length)];
    } else {
      _faultNode = null;
    }
  }

  void _startMetrics() {
    _metricTimer?.cancel();
    _metricTimer = Timer.periodic(const Duration(milliseconds: 300), (_) {
      if (!_running) return;
      final cfg = modeConfigs[_mode]!;
      final jitter = (_rng.nextDouble() - 0.5) * 8;
      _cpu = (_cpu + (cfg.cpuTarget - _cpu) * 0.15 + jitter).clamp(0, 99);
      _ram = (_ram + (cfg.ramTarget - _ram) * 0.1 + (_rng.nextDouble() - 0.5) * 4).clamp(0, 99);
      _throughput = (_throughput + (cfg.tpTarget - _throughput) * 0.2 + (_rng.nextDouble() - 0.5) * 1.2).clamp(0, 99);
      _latency = (cfg.latBase + ((_rng.nextDouble() - 0.5) * cfg.latBase * 0.4)).round();
      _errorRate = (cfg.errBase + (_rng.nextDouble() - 0.5) * cfg.errBase * 0.6).clamp(0, 100);
      _cycles++;
      notifyListeners();
    });
  }

  void _startLog() {
    _logTimer?.cancel();
    _logTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (!_running) return;
      final msgs = modeLogs[_mode]!;
      _logText = '> ${msgs[_logIndex % msgs.length]}';
      _logIndex++;
      notifyListeners();
    });
  }

  void _startUptime() {
    _uptimeTimer?.cancel();
    _uptimeTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running || _startTime == null) return;
      _uptime = DateTime.now().difference(_startTime!);
      notifyListeners();
    });
  }

  void _startPackets() {
    _packetTimer?.cancel();
    final cfg = modeConfigs[_mode]!;
    _packetTimer = Timer.periodic(Duration(milliseconds: cfg.packetRateMs ~/ 3), (_) {
      if (!_running) return;
      // Update existing packets
      final toRemove = <DataPacket>[];
      for (final pkt in _dataPackets) {
        pkt.progress += pkt.speed;
        if (pkt.progress >= 1.0) toRemove.add(pkt);
      }
      for (final pkt in toRemove) {
        _dataPackets.remove(pkt);
      }
      // Spawn new packets on each path
      if (_dataPackets.length < 12) {
        for (int i = 0; i < 3; i++) {
          if (_rng.nextDouble() > 0.5) {
            final speed = (modeConfigs[SimMode.normal]!.packetRateMs / cfg.packetRateMs) * 0.04;
            _dataPackets.add(DataPacket(
              id: '${DateTime.now().microsecondsSinceEpoch}_$i',
              pathIndex: i,
              speed: speed.clamp(0.02, 0.12),
              progress: 0.0,
            ));
            _packets++;
          }
        }
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _metricTimer?.cancel();
    _logTimer?.cancel();
    _uptimeTimer?.cancel();
    _packetTimer?.cancel();
    super.dispose();
  }

  String get uptimeFormatted {
    final m = _uptime.inMinutes.toString().padLeft(2, '0');
    final s = (_uptime.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get modeLabel {
    switch (_mode) {
      case SimMode.normal: return 'NORMAL';
      case SimMode.burst: return 'BURST';
      case SimMode.stress: return 'STRESS';
      case SimMode.fault: return 'FAULT';
    }
  }

  String get globalStatus {
    if (!_running) return 'IDLE';
    switch (_mode) {
      case SimMode.normal: return 'RUNNING';
      case SimMode.burst: return 'BURST';
      case SimMode.stress: return 'STRESS';
      case SimMode.fault: return 'FAULT';
    }
  }
}