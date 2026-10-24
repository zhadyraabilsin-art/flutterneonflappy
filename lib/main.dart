import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const CyberDroneApp());
}

class CyberDroneApp extends StatelessWidget {
  const CyberDroneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Neon Cyber-Drone',
      theme: ThemeData.dark(useMaterial3: true),
      home: const CyberDroneScreen(),
    );
  }
}

class _LaserGate {
  double x; // 0.0 .. 1.2
  double gapCenterY; // 0.22 .. 0.78
  double gapHeight;
  bool scored;

  _LaserGate({
    required this.x,
    required this.gapCenterY,
    required this.gapHeight,
    this.scored = false,
  });
}

class CyberDroneScreen extends StatefulWidget {
  const CyberDroneScreen({super.key});

  @override
  State<CyberDroneScreen> createState() => _CyberDroneScreenState();
}

class _CyberDroneScreenState extends State<CyberDroneScreen> {
  final Random _rng = Random();
  Timer? _timer;

  double _droneY = 0.5;
  double _velocityY = 0.0;
  final List<_LaserGate> _gates = [];
  final List<double> _trail = [];

  int _score = 0;
  int _bestScore = 0;
  bool _isPlaying = false;
  bool _isGameOver = false;

  static const double _droneX = 0.24;
  static const double _gravity = 0.00085;
  static const double _flapImpulse = -0.0145;

  void _startGame() {
    _timer?.cancel();
    setState(() {
      _droneY = 0.5;
      _velocityY = _flapImpulse * 0.7;
      _gates.clear();
      _trail.clear();
      _score = 0;
      _isPlaying = true;
      _isGameOver = false;
      _spawnGate(1.05);
      _spawnGate(1.62);
    });

    _timer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!mounted || !_isPlaying) return;
      _stepPhysics();
    });
  }

  void _spawnGate(double startX) {
    final gap = (0.26 - (_score * 0.002)).clamp(0.18, 0.26);
    _gates.add(
      _LaserGate(
        x: startX,
        gapCenterY: 0.22 + _rng.nextDouble() * 0.56,
        gapHeight: gap,
      ),
    );
  }

  void _boostDrone() {
    if (!_isPlaying) {
      _startGame();
      return;
    }
    setState(() {
      _velocityY = _flapImpulse;
    });
  }

  void _stepPhysics() {
    _velocityY += _gravity;
    _droneY += _velocityY;

    _trail.add(_droneY);
    if (_trail.length > 18) {
      _trail.removeAt(0);
    }

    if (_droneY <= 0.03 || _droneY >= 0.97) {
      _triggerGameOver();
      return;
    }

    final speed = (0.0062 + (_score * 0.00012)).clamp(0.0062, 0.0115);

    for (final g in _gates) {
      g.x -= speed;

      // Score check
      if (!g.scored && g.x < _droneX) {
        g.scored = true;
        _score++;
        if (_score > _bestScore) {
          _bestScore = _score;
        }
      }

      // Collision check (gate half-width ~ 0.038, drone radius ~ 0.024)
      final inHorizontalRange = (g.x - _droneX).abs() < 0.056;
      if (inHorizontalRange) {
        final topLimit = g.gapCenterY - g.gapHeight / 2;
        final bottomLimit = g.gapCenterY + g.gapHeight / 2;
        if (_droneY - 0.022 < topLimit || _droneY + 0.022 > bottomLimit) {
          _triggerGameOver();
          return;
        }
      }
    }

    if (_gates.isNotEmpty && _gates.first.x < -0.1) {
      _gates.removeAt(0);
      _spawnGate(_gates.last.x + 0.56);
    }

    setState(() {});
  }

  void _triggerGameOver() {
    _timer?.cancel();
    setState(() {
      _isPlaying = false;
      _isGameOver = true;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060911),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Neon Cyber-Drone',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _statChip('GATES', '$_score', Colors.cyanAccent),
                _statChip('BEST', '$_bestScore', Colors.amberAccent),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: GestureDetector(
                onTapDown: (_) => _boostDrone(),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A0F1D),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.cyanAccent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      children: [
                        CustomPaint(
                          painter: _DroneArenaPainter(
                            droneX: _droneX,
                            droneY: _droneY,
                            velocityY: _velocityY,
                            gates: _gates,
                            trail: _trail,
                          ),
                          size: Size.infinite,
                        ),
                        if (!_isPlaying)
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF0E1528,
                                ).withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.cyanAccent.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _isGameOver
                                        ? 'DRONE CRASHED'
                                        : 'CYBER-DRONE READY',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: _isGameOver
                                          ? Colors.pinkAccent
                                          : Colors.cyanAccent,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _isGameOver
                                        ? 'Gates Cleared: $_score'
                                        : 'Tap anywhere to fire thrusters\n& weave through laser gates',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.white70,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  FilledButton.icon(
                                    onPressed: _startGame,
                                    icon: const Icon(Icons.bolt),
                                    label: Text(
                                      _isGameOver
                                          ? 'Retry Flight'
                                          : 'Launch Drone',
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.cyanAccent,
                                      foregroundColor: Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statChip(String label, String val, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF101728),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontSize: 12, color: Colors.white60),
          ),
          Text(
            val,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _DroneArenaPainter extends CustomPainter {
  final double droneX;
  final double droneY;
  final double velocityY;
  final List<_LaserGate> gates;
  final List<double> trail;

  _DroneArenaPainter({
    required this.droneX,
    required this.droneY,
    required this.velocityY,
    required this.gates,
    required this.trail,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle background grid
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 1.0;
    for (double x = 0; x < size.width; x += 36) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 36) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Laser gates
    final gateFill = Paint()..color = Colors.pinkAccent.withValues(alpha: 0.22);
    final gateStroke = Paint()
      ..color = Colors.pinkAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    for (final g in gates) {
      final gx = g.x * size.width;
      const halfW = 14.0;
      final topH = (g.gapCenterY - g.gapHeight / 2) * size.height;
      final bottomY = (g.gapCenterY + g.gapHeight / 2) * size.height;

      final topRect = Rect.fromLTWH(
        gx - halfW,
        0,
        halfW * 2,
        topH.clamp(0.0, size.height),
      );
      final bottomRect = Rect.fromLTWH(
        gx - halfW,
        bottomY,
        halfW * 2,
        (size.height - bottomY).clamp(0.0, size.height),
      );

      canvas.drawRect(topRect, gateFill);
      canvas.drawRect(topRect, gateStroke);
      canvas.drawRect(bottomRect, gateFill);
      canvas.drawRect(bottomRect, gateStroke);
    }

    // Thruster ribbon trail
    final dx = droneX * size.width;
    for (int i = 0; i < trail.length; i++) {
      final t = i / max(1, trail.length);
      final tx = dx - (trail.length - i) * 5.0;
      final ty = trail[i] * size.height;
      canvas.drawCircle(
        Offset(tx, ty),
        2.0 + t * 3.5,
        Paint()..color = Colors.cyanAccent.withValues(alpha: t * 0.45),
      );
    }

    // Cyber-Drone body
    final dy = droneY * size.height;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.rotate((velocityY * 22).clamp(-0.55, 0.65));

    canvas.drawCircle(
      Offset.zero,
      18,
      Paint()..color = Colors.cyanAccent.withValues(alpha: 0.2),
    );

    final bodyPath = Path()
      ..moveTo(16, 0)
      ..lineTo(-12, -11)
      ..lineTo(-7, 0)
      ..lineTo(-12, 11)
      ..close();

    canvas.drawPath(bodyPath, Paint()..color = Colors.cyanAccent);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DroneArenaPainter oldDelegate) => true;
}
