import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import '../config/morotai_colors.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with TickerProviderStateMixin {
  final PageController _controller = PageController();
  int _currentPage = 0;

  late AnimationController _waveController;
  late AnimationController _floatController;
  late AnimationController _enterController;
  late Animation<double> _enterAnim;

  final List<_OnboardData> _pages = [
    _OnboardData(
      emoji: '🌊',
      title: 'Selamat Datang\ndi SIMORO',
      subtitle: 'Aplikasi Ujian Online',
      desc: 'SMA Negeri 5 Kab. Pulau Morotai\nVersi: Ake Malako Beta',
      accent: const Color(0xFF00B4E6),
      accent2: const Color(0xFF0072AA),
      tag: 'SIMORO • SMANLI',
    ),
    _OnboardData(
      emoji: '📚',
      title: 'Fitur\nLengkap',
      subtitle: 'Semua dalam satu genggaman',
      desc: 'Ujian online, riwayat nilai,\nprofil siswa, dan banyak lagi!',
      accent: const Color(0xFF00D4A8),
      accent2: const Color(0xFF0090C8),
      tag: 'FITUR • UNGGULAN',
    ),
    _OnboardData(
      emoji: '🧪',
      title: 'Masih\nUji Coba',
      subtitle: 'Beta version aktif',
      desc:
          'Aplikasi ini masih dalam tahap\npengembangan. Mohon feedback\ndan dukunganmu!',
      accent: const Color(0xFFFFB347),
      accent2: const Color(0xFF0072AA),
      tag: 'BETA • VERSION',
    ),
    _OnboardData(
      emoji: '🚀',
      title: 'Ayo\nMulai!',
      subtitle: 'Perjalananmu dimulai hari ini',
      desc: 'Siap belajar dan berprestasi\nbersama SIMORO Morotai.',
      accent: const Color(0xFF00E5FF),
      accent2: const Color(0xFF005F8A),
      tag: 'MULAI • BELAJAR',
    ),
  ];

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _enterAnim = CurvedAnimation(
      parent: _enterController,
      curve: Curves.easeOutCubic,
    );
    _enterController.forward();
  }

  @override
  void dispose() {
    _waveController.dispose();
    _floatController.dispose();
    _enterController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _nextPage() {
    HapticFeedback.lightImpact();
    if (_currentPage < _pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  void _skip() {
    HapticFeedback.lightImpact();
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    final data = _pages[_currentPage];
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: MorotaiColors.abyssal,
      body: AnimatedBuilder(
        animation: Listenable.merge([
          _waveController,
          _floatController,
          _enterAnim,
        ]),
        builder: (context, _) {
          return Stack(
            children: [
              // ── Animated BG gradient ──
              AnimatedContainer(
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeInOut,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      MorotaiColors.abyssal,
                      data.accent2.withOpacity(0.6),
                      data.accent.withOpacity(0.25),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
                width: size.width,
                height: size.height,
              ),

              // ── Top blob ──
              Positioned(
                top: -size.height * 0.12,
                right: -size.width * 0.2,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 600),
                  width: size.width * 0.75,
                  height: size.width * 0.75,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        data.accent.withOpacity(0.18),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // ── Bottom waves ──
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: CustomPaint(
                  size: Size(size.width, 180),
                  painter: _TripleWavePainter(
                    _waveController.value,
                    data.accent,
                  ),
                ),
              ),

              // ── Small decorative dots ──
              ..._buildDots(size, data.accent),

              // ── Main content ──
              SafeArea(
                child: Column(
                  children: [
                    // Top bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Logo pill
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Text(
                                  '🌊',
                                  style: TextStyle(fontSize: 13),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'SIMORO',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 2.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Skip
                          if (_currentPage < _pages.length - 1)
                            GestureDetector(
                              onTap: _skip,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.15),
                                  ),
                                ),
                                child: Text(
                                  'Lewati',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.65),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            )
                          else
                            const SizedBox(width: 70),
                        ],
                      ),
                    ),

                    // Page content
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: _pages.length,
                        onPageChanged: (i) {
                          setState(() => _currentPage = i);
                          _enterController.forward(from: 0);
                        },
                        itemBuilder: (context, i) {
                          final p = _pages[i];
                          final isActive = i == _currentPage;
                          return _buildPageContent(p, size, isActive);
                        },
                      ),
                    ),

                    // Bottom controls
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
                      child: Column(
                        children: [
                          // Dots
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(_pages.length, (i) {
                              final isActive = _currentPage == i;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 3.5,
                                ),
                                width: isActive ? 28 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? data.accent
                                      : Colors.white.withOpacity(0.25),
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: isActive
                                      ? [
                                          BoxShadow(
                                            color: data.accent.withOpacity(0.5),
                                            blurRadius: 8,
                                          ),
                                        ]
                                      : null,
                                ),
                              );
                            }),
                          ),

                          const SizedBox(height: 28),

                          // Next button
                          GestureDetector(
                            onTap: _nextPage,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 400),
                              width: double.infinity,
                              height: 58,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [data.accent2, data.accent],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: [
                                  BoxShadow(
                                    color: data.accent.withOpacity(0.45),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _currentPage == _pages.length - 1
                                        ? 'Mulai Sekarang'
                                        : 'Lanjutkan',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPageContent(_OnboardData p, Size size, bool isActive) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tag pill
          FadeTransition(
            opacity: _enterAnim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.3),
                end: Offset.zero,
              ).animate(_enterAnim),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: p.accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.accent.withOpacity(0.35)),
                ),
                child: Text(
                  p.tag,
                  style: TextStyle(
                    color: p.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Floating emoji
          AnimatedBuilder(
            animation: _floatController,
            builder: (_, __) => Transform.translate(
              offset: Offset(0, -8 * _floatController.value),
              child: FadeTransition(
                opacity: _enterAnim,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        p.accent.withOpacity(0.22),
                        p.accent.withOpacity(0.04),
                      ],
                    ),
                    border: Border.all(
                      color: p.accent.withOpacity(0.25),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: p.accent.withOpacity(0.3),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(p.emoji, style: const TextStyle(fontSize: 52)),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 28),

          // Title
          FadeTransition(
            opacity: _enterAnim,
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 0.2),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: _enterController,
                      curve: const Interval(
                        0.1,
                        1.0,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                  ),
              child: Text(
                p.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                  letterSpacing: -1.0,
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Subtitle
          FadeTransition(
            opacity: CurvedAnimation(
              parent: _enterController,
              curve: const Interval(0.2, 1.0),
            ),
            child: Text(
              p.subtitle,
              style: TextStyle(
                color: p.accent,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Divider line
          FadeTransition(
            opacity: _enterAnim,
            child: Container(
              width: 48,
              height: 3,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [p.accent, p.accent.withOpacity(0)],
                ),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Desc
          FadeTransition(
            opacity: CurvedAnimation(
              parent: _enterController,
              curve: const Interval(0.3, 1.0),
            ),
            child: Text(
              p.desc,
              style: TextStyle(
                color: Colors.white.withOpacity(0.65),
                fontSize: 15,
                height: 1.65,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDots(Size size, Color accent) {
    final positions = [
      [0.08, 0.22],
      [0.88, 0.18],
      [0.15, 0.72],
      [0.82, 0.65],
      [0.5, 0.12],
    ];
    final sizes = [5.0, 7.0, 4.0, 6.0, 5.0];
    return List.generate(5, (i) {
      return Positioned(
        left: positions[i][0] * size.width,
        top: positions[i][1] * size.height,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          width: sizes[i],
          height: sizes[i],
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accent.withOpacity(0.35),
          ),
        ),
      );
    });
  }
}

// ── Data model ──
class _OnboardData {
  final String emoji, title, subtitle, desc, tag;
  final Color accent, accent2;
  const _OnboardData({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.desc,
    required this.tag,
    required this.accent,
    required this.accent2,
  });
}

// ── Triple wave painter ──
class _TripleWavePainter extends CustomPainter {
  final double progress;
  final Color color;
  _TripleWavePainter(this.progress, this.color);

  void _drawWave(
    Canvas canvas,
    Size size,
    double yFactor,
    double amp,
    double phase,
    double opacity,
  ) {
    final paint = Paint()
      ..color = color.withOpacity(opacity)
      ..style = PaintingStyle.fill;
    final path = Path();
    path.moveTo(0, size.height * yFactor);
    for (double x = 0; x <= size.width; x += 2) {
      final y =
          size.height * yFactor +
          math.sin(
                (x / size.width * 2.5 * math.pi) +
                    (progress * 2 * math.pi) +
                    phase,
              ) *
              amp;
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    _drawWave(canvas, size, 0.45, 18, 0.0, 0.07);
    _drawWave(canvas, size, 0.55, 14, 1.1, 0.10);
    _drawWave(canvas, size, 0.65, 10, 2.4, 0.14);
  }

  @override
  bool shouldRepaint(_TripleWavePainter old) =>
      old.progress != progress || old.color != color;
}
