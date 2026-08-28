import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

void main() {
  runApp(const FlowDropApp());
}

class FlowDropApp extends StatelessWidget {
  const FlowDropApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FlowDrop - Liquid Glass Pomodoro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF06080F),
        fontFamily: 'Tajawal',
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00F0FF),
          secondary: Color(0xFF9200FF),
          surface: Color(0xFF101424),
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: LiquidPomodoroScreen(),
      ),
    );
  }
}

class LiquidPomodoroScreen extends StatefulWidget {
  const LiquidPomodoroScreen({super.key});

  @override
  State<LiquidPomodoroScreen> createState() => _LiquidPomodoroScreenState();
}

class _LiquidPomodoroScreenState extends State<LiquidPomodoroScreen>
    with TickerProviderStateMixin {
  int _modeIndex = 0; // 0: Focus (25m), 1: Short (5m), 2: Long (15m)
  int _durationSec = 1500;
  int _remainingSec = 1500;
  bool _isRunning = false;
  Timer? _timer;
  int _completedDrops = 0;
  int _totalFocusMinutes = 0;

  ui.FragmentShader? _shader;
  late AnimationController _animController;
  late AnimationController _springController;

  Offset _touchPoint = Offset.zero;
  double _wobble = 0.0;

  @override
  void initState() {
    super.initState();
    _loadShader();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _springController = AnimationController.unbounded(vsync: this);
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/liquid_glass.frag',
      );
      setState(() {
        _shader = program.fragmentShader();
      });
    } catch (e) {
      debugPrint('Shader load fallback: $e');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animController.dispose();
    _springController.dispose();
    super.dispose();
  }

  void _setMode(int index) {
    if (_modeIndex == index && _isRunning) return;

    setState(() {
      _modeIndex = index;
      if (index == 0) {
        _durationSec = 25 * 60;
      } else if (index == 1) {
        _durationSec = 5 * 60;
      } else {
        _durationSec = 15 * 60;
      }
      _remainingSec = _durationSec;
      _isRunning = false;
      _timer?.cancel();
      _wobble = 35.0;
    });
  }

  void _toggleTimer() {
    setState(() {
      _isRunning = !_isRunning;
      _wobble = 25.0;

      if (_isRunning) {
        _timer = Timer.periodic(const Duration(seconds: 1), (t) {
          setState(() {
            if (_remainingSec > 0) {
              _remainingSec--;
              if (_modeIndex == 0) {
                _totalFocusMinutes = (_durationSec - _remainingSec) ~/ 60;
              }
            } else {
              _onComplete();
            }
          });
        });
      } else {
        _timer?.cancel();
      }
    });
  }

  void _onComplete() {
    _timer?.cancel();
    _isRunning = false;
    if (_modeIndex == 0) {
      _completedDrops++;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🎉 اكتملت قطرة التركيز بنجاح! +1 💧'),
          backgroundColor: Color(0xFF00F0FF),
        ),
      );
    }
    _remainingSec = _durationSec;
    _wobble = 50.0;
  }

  void _resetTimer() {
    setState(() {
      _isRunning = false;
      _timer?.cancel();
      _remainingSec = _durationSec;
      _wobble = 20.0;
    });
  }

  String _formatTime(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_durationSec - _remainingSec) / _durationSec;

    return Scaffold(
      body: Stack(
        children: [
          // 1. Dynamic Studio Lighting / Ambient Background
          Positioned(
            top: 40,
            right: -20,
            child: _buildGlowOrb(
              340,
              const [Color(0xFF00D4FF), Color(0xFF0051FF)],
              0.55,
            ),
          ),
          Positioned(
            bottom: 40,
            left: -40,
            child: _buildGlowOrb(
              380,
              const [Color(0xFFB000FF), Color(0xFFFF007A)],
              0.45,
            ),
          ),
          Positioned(
            top: 280,
            left: 100,
            child: _buildGlowOrb(
              220,
              const [Color(0xFF00FFB2), Color(0xFF0091FF)],
              0.3,
            ),
          ),

          // 2. Liquid Glass Card Shell
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(44),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 35, sigmaY: 35),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 440),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 30,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D1222).withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(44),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.5),
                            blurRadius: 50,
                            offset: const Offset(0, 25),
                          ),
                          BoxShadow(
                            color: const Color(0xFF00F0FF).withValues(alpha: 0.08),
                            blurRadius: 40,
                            spreadRadius: -10,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildHeader(),
                          const SizedBox(height: 24),
                          _buildLiquidMetaballDock(),
                          const SizedBox(height: 32),
                          _buildCrystalWaterDroplet(progress),
                          const SizedBox(height: 32),
                          _buildControls(),
                          const SizedBox(height: 26),
                          _buildStats(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlowOrb(double size, List<Color> colors, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: colors),
      ),
      child: ClipOval(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 80, sigmaY: 80),
          child: Container(
            color: Colors.black.withValues(alpha: 1.0 - opacity),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.4),
                    const Color(0xFF00F0FF).withValues(alpha: 0.15),
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.35),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00F0FF).withValues(alpha: 0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Text('💧', style: TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 10),
            const Text(
              'FlowDrop',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF00F0FF).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF00F0FF).withValues(alpha: 0.35),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00F0FF).withValues(alpha: 0.2),
                blurRadius: 12,
              ),
            ],
          ),
          child: const Text(
            'LIQUID GLASS',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Color(0xFF00F0FF),
              letterSpacing: 1.0,
            ),
          ),
        ),
      ],
    );
  }

  // iOS 26 Style Liquid Glass Metaball Dock
  Widget _buildLiquidMetaballDock() {
    final modes = ['التركيز 25د', 'استراحة 5د', 'طويلة 15د'];

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFF060914).withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: List.generate(modes.length, (index) {
          final isSelected = _modeIndex == index;
          return Expanded(
            child: GestureDetector(
              onTap: () => _setMode(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 380),
                curve: const Cubic(0.2, 0.9, 0.3, 1.2), // Spring overshoot
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.35),
                            const Color(0xFF00D4FF).withValues(alpha: 0.25),
                            const Color(0xFF4E65FF).withValues(alpha: 0.15),
                          ],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(22),
                  border: isSelected
                      ? Border.all(
                          color: Colors.white.withValues(alpha: 0.6),
                          width: 1.2,
                        )
                      : Border.all(color: Colors.transparent),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(0xFF00F0FF).withValues(alpha: 0.3),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.2),
                            blurRadius: 6,
                            spreadRadius: -2,
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  modes[index],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? Colors.white : Colors.white60,
                    shadows: isSelected
                        ? [
                            const Shadow(
                              color: Color(0xFF00F0FF),
                              blurRadius: 12,
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // Pure Crystal-Clear Water Droplet Lens
  Widget _buildCrystalWaterDroplet(double progress) {
    return GestureDetector(
      onPanDown: (details) {
        setState(() {
          _touchPoint = details.localPosition;
          _wobble = 28.0;
        });
      },
      onPanUpdate: (details) {
        setState(() {
          _touchPoint = details.localPosition;
        });
      },
      child: SizedBox(
        width: 260,
        height: 260,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 1. Crystal Liquid Glass Custom Painter (Refraction & Specular Glare)
            AnimatedBuilder(
              animation: _animController,
              builder: (context, child) {
                return CustomPaint(
                  size: const Size(260, 260),
                  painter: CrystalLiquidGlassPainter(
                    shader: _shader,
                    time: _animController.value * math.pi * 2,
                    wobble: _wobble,
                    touch: _touchPoint,
                    progress: progress,
                    modeIndex: _modeIndex,
                  ),
                );
              },
            ),

            // 2. Countdown Typography (Floating crystal clear inside water)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(_remainingSec),
                  style: TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 50,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.8,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        color: const Color(0xFF00F0FF).withValues(alpha: 0.8),
                        blurRadius: 28,
                      ),
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.8),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        _modeIndex == 0
                            ? 'جلسة تركيز'
                            : _modeIndex == 1
                            ? 'استراحة قصيرة'
                            : 'استراحة طويلة',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${(progress * 100).toInt()}% مكتمل',
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00F0FF),
                    shadows: [
                      Shadow(color: Color(0xFF00F0FF), blurRadius: 8),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildGlassIconButton(
          icon: Icons.refresh_rounded,
          onTap: _resetTimer,
          tooltip: 'إعادة ضبط',
        ),
        const SizedBox(width: 14),

        LiquidSpringGlassButton(
          isRunning: _isRunning,
          onTap: _toggleTimer,
          label: _isRunning ? 'إيقاف مؤقت' : 'بدء التركيز',
        ),
        const SizedBox(width: 14),

        _buildGlassIconButton(
          icon: Icons.skip_next_rounded,
          onTap: () {
            _setMode((_modeIndex + 1) % 3);
          },
          tooltip: 'التالي',
        ),
      ],
    );
  }

  Widget _buildGlassIconButton({
    required IconData icon,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _buildStats() {
    return Container(
      padding: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Expanded(child: _buildStatCard('$_completedDrops 💧', 'قطرات مكتملة')),
          Expanded(child: _buildStatCard('$_totalFocusMinutes د', 'وقت التركيز')),
          Expanded(child: _buildStatCard('1 🔥', 'أيام الاستمرار')),
        ],
      ),
    );
  }

  Widget _buildStatCard(String val, String label) {
    return Column(
      children: [
        Text(
          val,
          style: const TextStyle(
            fontFamily: 'JetBrains Mono',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.45),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// Liquid Spring Glass Button (iOS 26 Style Crystal Water Pill)
class LiquidSpringGlassButton extends StatefulWidget {
  final bool isRunning;
  final VoidCallback onTap;
  final String label;

  const LiquidSpringGlassButton({
    super.key,
    required this.isRunning,
    required this.onTap,
    required this.label,
  });

  @override
  State<LiquidSpringGlassButton> createState() =>
      _LiquidSpringGlassButtonState();
}

class _LiquidSpringGlassButtonState extends State<LiquidSpringGlassButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _springCtrl;

  @override
  void initState() {
    super.initState();
    _springCtrl = AnimationController.unbounded(vsync: this);
  }

  @override
  void dispose() {
    _springCtrl.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails d) {
    _springCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1.0, stiffness: 350, damping: 16),
        _springCtrl.value,
        1.0,
        0,
      ),
    );
  }

  void _handleTapUp(TapUpDetails d) {
    _springCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1.0, stiffness: 200, damping: 14),
        _springCtrl.value,
        0.0,
        0,
      ),
    );
    widget.onTap();
  }

  void _handleTapCancel() {
    _springCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1.0, stiffness: 200, damping: 14),
        _springCtrl.value,
        0.0,
        0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: AnimatedBuilder(
        animation: _springCtrl,
        builder: (context, child) {
          final scaleX = 1.0 + (_springCtrl.value * 0.08);
          final scaleY = 1.0 - (_springCtrl.value * 0.07);

          return Transform.scale(
            scaleX: scaleX,
            scaleY: scaleY,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: widget.isRunning
                      ? [
                          Colors.white.withValues(alpha: 0.4),
                          const Color(0xFFFF3366).withValues(alpha: 0.8),
                          const Color(0xFFFF0033).withValues(alpha: 0.9),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.5),
                          const Color(0xFF00F0FF).withValues(alpha: 0.8),
                          const Color(0xFF6C00FF).withValues(alpha: 0.9),
                        ],
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: (widget.isRunning
                            ? const Color(0xFFFF0055)
                            : const Color(0xFF00F0FF))
                        .withValues(alpha: 0.5),
                    blurRadius: 25,
                    offset: const Offset(0, 8),
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.6),
                  width: 1.4,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    widget.isRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// Ultra-Realistic Crystal Water Droplet Painter
class CrystalLiquidGlassPainter extends CustomPainter {
  final ui.FragmentShader? shader;
  final double time;
  final double wobble;
  final Offset touch;
  final double progress;
  final int modeIndex;

  CrystalLiquidGlassPainter({
    required this.shader,
    required this.time,
    required this.wobble,
    required this.touch,
    required this.progress,
    required this.modeIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.45;

    // 1. Build organic water droplet contour
    final path = Path();
    const numPoints = 18;
    final pts = <Offset>[];

    for (int i = 0; i < numPoints; i++) {
      final angle = (i / numPoints) * math.pi * 2;
      final noise =
          math.sin(time * 2 + i) * 5 +
          math.cos(time * 1.5 + i * 2) * 3 +
          (wobble * 0.25 * math.sin(angle * 3 + time * 3.5));
      final r = radius + noise;
      pts.add(
        Offset(
          center.dx + math.cos(angle) * r,
          center.dy + math.sin(angle) * r,
        ),
      );
    }

    path.moveTo((pts[0].dx + pts.last.dx) / 2, (pts[0].dy + pts.last.dy) / 2);
    for (int i = 0; i < numPoints; i++) {
      final next = pts[(i + 1) % numPoints];
      final mid = Offset((pts[i].dx + next.dx) / 2, (pts[i].dy + next.dy) / 2);
      path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
    }
    path.close();

    // 2. Crystal Water Dome Background Fill (Ultra-Clear Refraction Tint)
    final waterBasePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.25, -0.35),
        radius: 0.95,
        colors: [
          Colors.white.withValues(alpha: 0.25),
          const Color(0xFF00F0FF).withValues(alpha: 0.15),
          const Color(0xFF4E65FF).withValues(alpha: 0.22),
          const Color(0xFF000000).withValues(alpha: 0.45),
        ],
        stops: const [0.0, 0.4, 0.75, 1.0],
      ).createShader(Offset.zero & size);

    canvas.drawPath(path, waterBasePaint);

    // 3. Chromatic Fringe / Outer Glass Bevel Stroke
    final outerBevelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..shader = SweepGradient(
        colors: [
          Colors.white.withValues(alpha: 0.8),
          const Color(0xFF00F0FF).withValues(alpha: 0.6),
          const Color(0xFFB000FF).withValues(alpha: 0.5),
          Colors.white.withValues(alpha: 0.8),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, outerBevelPaint);

    // 4. Clip Inside for Internal Water Caustics and Specular Glare
    canvas.save();
    canvas.clipPath(path);

    // Dynamic Internal Water Fill Level
    final fillH = size.height * (1.0 - progress * 0.78);
    final waterLevelPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.35),
          const Color(0xFF00F0FF).withValues(alpha: 0.25),
          const Color(0xFF060914).withValues(alpha: 0.6),
        ],
      ).createShader(Rect.fromLTWH(0, fillH, size.width, size.height));
    canvas.drawRect(
      Rect.fromLTWH(0, fillH, size.width, size.height),
      waterLevelPaint,
    );

    // Top Specular Reflection Glare (Crucial for iOS Water Drop realism)
    final topGlarePath = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(center.dx - 35, center.dy - 60),
          width: 95,
          height: 38,
        ),
      );

    final topGlarePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.75),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCenter(
          center: Offset(center.dx - 35, center.dy - 60),
          width: 95,
          height: 38,
        ),
      );
    canvas.drawPath(topGlarePath, topGlarePaint);

    // Bottom Rim Caustic Light
    final bottomGlarePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..shader = RadialGradient(
        center: const Alignment(0.0, 0.8),
        colors: [
          const Color(0xFF00F0FF).withValues(alpha: 0.6),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, bottomGlarePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CrystalLiquidGlassPainter oldDelegate) => true;
}
