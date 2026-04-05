import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:math' as math;
import '../config/morotai_colors.dart';
import '../config/api_config.dart';
import 'ujian_page.dart';
import 'profil_page.dart';
import '../widgets/shimmer_skeleton.dart';

// ─────────────────────────────────────────────
//  RESPONSIVE BREAKPOINTS
// ─────────────────────────────────────────────
class _BP {
  /// Phone: < 600
  static bool isPhone(BuildContext ctx) => MediaQuery.of(ctx).size.width < 600;

  /// Tablet portrait: 600 – 900
  static bool isTabletPortrait(BuildContext ctx) {
    final w = MediaQuery.of(ctx).size.width;
    return w >= 600 && w < 900;
  }

  /// Tablet landscape / large: >= 900
  static bool isTabletLarge(BuildContext ctx) =>
      MediaQuery.of(ctx).size.width >= 900;

  /// Any tablet
  static bool isTablet(BuildContext ctx) =>
      MediaQuery.of(ctx).size.width >= 600;

  /// Check landscape orientation
  static bool isLandscape(BuildContext ctx) =>
      MediaQuery.of(ctx).orientation == Orientation.landscape;

  /// Phone landscape: phone-sized but rotated
  static bool isPhoneLandscape(BuildContext ctx) =>
      isPhone(ctx) && isLandscape(ctx);

  /// Grid column count — accounts for orientation
  static int gridColumns(BuildContext ctx) {
    final w = MediaQuery.of(ctx).size.width;
    final landscape = isLandscape(ctx);
    if (w < 600) return landscape ? 4 : 3;
    if (w < 900) return landscape ? 5 : 4;
    return landscape ? 6 : 5;
  }

  /// Grid aspect ratio — must give enough height for card content
  /// (icon + name + badge + time row + padding)
  static double gridAspect(BuildContext ctx) {
    final w = MediaQuery.of(ctx).size.width;
    final landscape = isLandscape(ctx);
    // Lower value = taller card. Content needs room so we go below 1.0.
    if (w < 600) return landscape ? 0.78 : 0.72;
    if (w < 900) return landscape ? 0.80 : 0.75;
    return landscape ? 0.82 : 0.78;
  }

  /// Horizontal padding
  static double hPad(BuildContext ctx) {
    final w = MediaQuery.of(ctx).size.width;
    if (w >= 1200) return 32.0;
    if (w >= 900) return 28.0;
    if (w >= 600) return 24.0;
    return 16.0;
  }

  /// Hero font size
  static double heroFontSize(BuildContext ctx) {
    final w = MediaQuery.of(ctx).size.width;
    if (w >= 1200) return 36.0;
    if (w >= 900) return 32.0;
    if (w >= 600) return 28.0;
    return isLandscape(ctx) ? 20.0 : 24.0;
  }

  /// Navigation rail width
  static double railWidth(BuildContext ctx) {
    if (isTabletLarge(ctx)) return 200.0;
    if (isPhone(ctx) && isLandscape(ctx))
      return 56.0; // phone landscape: minimal
    return 72.0;
  }

  /// Whether to show extended rail labels
  static bool isRailExtended(BuildContext ctx) => isTabletLarge(ctx);
}

// ─────────────────────────────────────────────
//  MAPEL ICON HELPER  (replaces emoji)
// ─────────────────────────────────────────────
class _MapelIcon {
  static IconData getIcon(String mapel) {
    final m = mapel.toLowerCase();
    if (m.contains('mat')) return Icons.calculate_rounded;
    if (m.contains('fis')) return Icons.science_rounded;
    if (m.contains('kim')) return Icons.biotech_rounded;
    if (m.contains('bio')) return Icons.eco_rounded;
    if (m.contains('ipa')) return Icons.science_rounded;
    if (m.contains('ips') || m.contains('sejar')) return Icons.public_rounded;
    if (m.contains('ing')) return Icons.translate_rounded;
    if (m.contains('ind')) return Icons.menu_book_rounded;
    if (m.contains('agam')) return Icons.mosque_rounded;
    if (m.contains('pjok') || m.contains('olah'))
      return Icons.sports_soccer_rounded;
    if (m.contains('seni')) return Icons.palette_rounded;
    if (m.contains('tik') || m.contains('info') || m.contains('komp')) {
      return Icons.computer_rounded;
    }
    if (m.contains('ekonom')) return Icons.trending_up_rounded;
    if (m.contains('geo')) return Icons.travel_explore_rounded;
    return Icons.assignment_rounded;
  }

  static Color getAccentColor(int index) {
    const colors = [
      MorotaiColors.sky,
      MorotaiColors.lagoon,
      MorotaiColors.foam,
      Color(0xFF0072AA),
    ];
    return colors[index % colors.length];
  }
}

// ─────────────────────────────────────────────
//  ISOLATED CARD WIDGET
// ─────────────────────────────────────────────
class _UjianCard extends StatefulWidget {
  final Map<String, dynamic> ujian;
  final int index;
  final VoidCallback onTap;

  const _UjianCard({
    super.key,
    required this.ujian,
    required this.index,
    required this.onTap,
  });

  @override
  State<_UjianCard> createState() => _UjianCardState();
}

class _UjianCardState extends State<_UjianCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _entryController;
  late Animation<double> _fadeIn;
  late Animation<Offset> _slideIn;
  bool _pressed = false;

  static const _cardStyles = [
    [MorotaiColors.sky, MorotaiColors.foam],
    [MorotaiColors.lagoon, MorotaiColors.sky],
    [MorotaiColors.foam, Color(0xFF00D4FF)],
    [Color(0xFF0072AA), MorotaiColors.lagoon],
  ];

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 350 + widget.index * 80),
    );
    _fadeIn = CurvedAnimation(parent: _entryController, curve: Curves.easeOut);
    _slideIn = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entryController, curve: Curves.easeOut));

    Future.delayed(Duration(milliseconds: widget.index * 60), () {
      if (mounted) _entryController.forward();
    });
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final styles = _cardStyles[widget.index % _cardStyles.length];
    final c1 = styles[0];
    final c2 = styles[1];
    final mapelIcon = _MapelIcon.getIcon(widget.ujian['mapel'] ?? '');

    return FadeTransition(
      opacity: _fadeIn,
      child: SlideTransition(
        position: _slideIn,
        child: GestureDetector(
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) {
            setState(() => _pressed = false);
            HapticFeedback.mediumImpact();
            widget.onTap();
          },
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedScale(
            scale: _pressed ? 0.95 : 1.0,
            duration: const Duration(milliseconds: 120),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final iconSize = w * 0.40; // slightly smaller icon
                final fontSize = w * 0.088;
                final fontSizeSm = w * 0.072;
                final padding = w * 0.09; // tighter padding

                return Container(
                  decoration: BoxDecoration(
                    color: MorotaiColors.ocean,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: c1.withOpacity(_pressed ? 0.5 : 0.25),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: c1.withOpacity(_pressed ? 0.25 : 0.12),
                        blurRadius: _pressed ? 18 : 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      children: [
                        // Background circles
                        Positioned(
                          right: -w * 0.2,
                          bottom: -w * 0.2,
                          child: Container(
                            width: w * 0.6,
                            height: w * 0.6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: c1.withOpacity(0.07),
                            ),
                          ),
                        ),
                        Positioned(
                          left: -w * 0.1,
                          top: -w * 0.1,
                          child: Container(
                            width: w * 0.4,
                            height: w * 0.4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: c2.withOpacity(0.05),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: EdgeInsets.all(padding),
                              child: SizedBox(
                                width: w,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Icon box (replaces emoji)
                                    Container(
                                      width: iconSize,
                                      height: iconSize,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [c1, c2],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          iconSize * 0.28,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: c1.withOpacity(0.4),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: Icon(
                                          mapelIcon,
                                          color: Colors.white,
                                          size: iconSize * 0.52,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      height: w * 0.045,
                                    ), // icon → name gap
                                    Text(
                                      widget.ujian['nama'] ?? '-',
                                      style: TextStyle(
                                        color: MorotaiColors.textWhite,
                                        fontSize: fontSize,
                                        fontWeight: FontWeight.w700,
                                        height: 1.2,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                    ),
                                    SizedBox(
                                      height: w * 0.03,
                                    ), // name → badge gap
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: w * 0.06,
                                        vertical: w * 0.02,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c1.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(
                                          w * 0.08,
                                        ),
                                        border: Border.all(
                                          color: c1.withOpacity(0.3),
                                        ),
                                      ),
                                      child: Text(
                                        widget.ujian['mapel'] ?? '-',
                                        style: TextStyle(
                                          color: c1,
                                          fontSize: fontSizeSm,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    SizedBox(
                                      height: w * 0.03,
                                    ), // badge → time gap
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.schedule_rounded,
                                          color: MorotaiColors.textMuted,
                                          size: fontSizeSm,
                                        ),
                                        SizedBox(width: w * 0.02),
                                        Flexible(
                                          child: Text(
                                            widget.ujian['jam_mulai'] ?? '-',
                                            style: TextStyle(
                                              color: MorotaiColors.textMuted,
                                              fontSize: fontSizeSm,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ), // Column
                              ), // SizedBox
                            ), // Padding
                          ), // FittedBox
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  DASHBOARD HOME TAB
// ─────────────────────────────────────────────
class _DashboardHomeTab extends StatelessWidget {
  final AnimationController shimmerController;
  final AnimationController waveController;
  final Animation<double> heroFade;
  final Animation<Offset> heroSlide;
  final bool loading;
  final String? error;
  final List<dynamic> ujianList;
  final List<dynamic> riwayatList;
  final String userName;
  final bool isRefreshing;
  final VoidCallback onRefresh;
  final VoidCallback onNavUjian;

  const _DashboardHomeTab({
    super.key,
    required this.shimmerController,
    required this.waveController,
    required this.heroFade,
    required this.heroSlide,
    required this.loading,
    required this.error,
    required this.ujianList,
    required this.riwayatList,
    required this.userName,
    required this.isRefreshing,
    required this.onRefresh,
    required this.onNavUjian,
  });

  double get _avgScore {
    final scored = riwayatList.where((r) => r['nilai'] != null).toList();
    if (scored.isEmpty) return 0;
    return scored.fold<double>(
          0,
          (sum, r) => sum + (r['nilai'] as num).toDouble(),
        ) /
        scored.length;
  }

  @override
  Widget build(BuildContext context) {
    final isLandscape = _BP.isLandscape(context);
    final isTablet = _BP.isTablet(context);

    return Stack(
      children: [
        // Background gradient
        Positioned.fill(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  MorotaiColors.abyssal,
                  MorotaiColors.deep,
                  MorotaiColors.ocean,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),
        ),
        // Ambient glow top-right
        Positioned(
          top: -60,
          right: -60,
          child: AnimatedBuilder(
            animation: shimmerController,
            builder: (_, __) => Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    MorotaiColors.lagoon.withOpacity(
                      0.08 + 0.05 * shimmerController.value,
                    ),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        // Ambient glow bottom-left
        Positioned(
          bottom: 80,
          left: -40,
          child: Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  MorotaiColors.sky.withOpacity(0.05),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        // ── Phone Landscape: side-by-side hero + content
        if (!isTablet && isLandscape)
          _buildPhoneLandscapeLayout(context)
        else
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _buildHero(context)),
              SliverToBoxAdapter(child: _buildStats(context)),
              SliverToBoxAdapter(child: _buildSectionHeader(context)),
              if (loading)
                SliverToBoxAdapter(child: _buildLoading(context))
              else if (error != null)
                SliverToBoxAdapter(child: _buildError(context))
              else if (ujianList.isEmpty)
                SliverToBoxAdapter(child: _buildEmpty(context))
              else
                _buildGrid(context),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
      ],
    );
  }

  /// Phone landscape: hero on left (1/3), scrollable content on right (2/3)
  Widget _buildPhoneLandscapeLayout(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: MediaQuery.of(context).size.width * 0.35,
          child: _buildHeroCompact(context),
        ),
        Expanded(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _buildStats(context)),
              SliverToBoxAdapter(child: _buildSectionHeader(context)),
              if (loading)
                SliverToBoxAdapter(child: _buildLoading(context))
              else if (error != null)
                SliverToBoxAdapter(child: _buildError(context))
              else if (ujianList.isEmpty)
                SliverToBoxAdapter(child: _buildEmpty(context))
              else
                _buildGrid(context),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ],
    );
  }

  /// Compact hero for phone landscape sidebar
  Widget _buildHeroCompact(BuildContext context) {
    final hPad = _BP.hPad(context);
    return FadeTransition(
      opacity: heroFade,
      child: SlideTransition(
        position: heroSlide,
        child: Container(
          margin: EdgeInsets.fromLTRB(hPad, 16, 8, 16),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: [Color(0xFF0A5F8A), Color(0xFF0090C8), Color(0xFF00B4E6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: MorotaiColors.lagoon.withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Location badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.place_rounded,
                      color: Colors.white,
                      size: 10,
                    ),
                    const SizedBox(width: 4),
                    const Flexible(
                      child: Text(
                        'Pulau Morotai',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (userName.isNotEmpty) ...[
                Text(
                  'Halo, $userName! 👋',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
              ],
              const Text(
                'Selami Ilmu,\nRaih Prestasi!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: onNavUjian,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(
                        Icons.play_arrow_rounded,
                        color: MorotaiColors.lagoon,
                        size: 14,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Lihat Ujian',
                        style: TextStyle(
                          color: MorotaiColors.lagoon,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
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
    );
  }

  // ── Hero (portrait / tablet)
  Widget _buildHero(BuildContext context) {
    final isLarge = _BP.isTabletLarge(context);
    final isTablet = _BP.isTablet(context);
    final hPad = _BP.hPad(context);
    final fontSize = _BP.heroFontSize(context);

    final decoration = BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(
        colors: [Color(0xFF0A5F8A), Color(0xFF0090C8), Color(0xFF00B4E6)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      boxShadow: [
        BoxShadow(
          color: MorotaiColors.lagoon.withOpacity(0.4),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ],
    );

    Widget content = _heroContent(context, fontSize, isTablet);

    Widget heroInner = isLarge
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 3, child: content),
              const SizedBox(width: 24),
              Expanded(flex: 2, child: _heroIllustration()),
            ],
          )
        : Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: -8,
                bottom: -12,
                child: AnimatedBuilder(
                  animation: waveController,
                  builder: (_, __) => CustomPaint(
                    size: const Size(120, 55),
                    painter: _WavePainter(
                      waveController.value,
                      Colors.white.withOpacity(0.08),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -16,
                top: -16,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.06),
                  ),
                ),
              ),
              content,
            ],
          );

    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, isTablet ? 20 : 16, hPad, 0),
      child: FadeTransition(
        opacity: heroFade,
        child: SlideTransition(
          position: heroSlide,
          child: Container(
            padding: EdgeInsets.all(isTablet ? 28 : 22),
            decoration: decoration,
            child: heroInner,
          ),
        ),
      ),
    );
  }

  Widget _heroContent(BuildContext context, double fontSize, bool isTablet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Location badge — Icon instead of emoji
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.place_rounded, color: Colors.white, size: 12),
              SizedBox(width: 5),
              Text(
                'Pulau Morotai, Maluku Utara',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (userName.isNotEmpty) ...[
          Row(
            children: [
              Text(
                'Halo, $userName!',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: isTablet ? 15 : 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.waving_hand_rounded,
                color: Colors.white,
                size: 16,
              ),
            ],
          ),
          const SizedBox(height: 4),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: Text(
                'Selami Ilmu,\nRaih Prestasi!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Icon(Icons.waves_rounded, color: Colors.white, size: 24),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Seperti laut Morotai yang dalam,\npengetahuanmu tak berbatas.',
          style: TextStyle(
            color: Colors.white.withOpacity(0.78),
            fontSize: isTablet ? 13 : 12,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: onNavUjian,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(
                  Icons.play_arrow_rounded,
                  color: MorotaiColors.lagoon,
                  size: 16,
                ),
                SizedBox(width: 5),
                Text(
                  'Lihat Ujian',
                  style: TextStyle(
                    color: MorotaiColors.lagoon,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _heroIllustration() {
    return SizedBox(
      height: 180,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: waveController,
            builder: (_, __) => CustomPaint(
              size: const Size(double.infinity, 180),
              painter: _WavePainter(
                waveController.value,
                Colors.white.withOpacity(0.12),
              ),
            ),
          ),
          // Wave icon replaces emoji
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.12),
            ),
            child: const Center(
              child: Icon(Icons.waves_rounded, color: Colors.white, size: 56),
            ),
          ),
        ],
      ),
    );
  }

  // ── Stats
  Widget _buildStats(BuildContext context) {
    final isTablet = _BP.isTablet(context);
    final hPad = _BP.hPad(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 0),
      child: Row(
        children: [
          _statCard(
            Icons.assignment_rounded,
            'Aktif',
            '${ujianList.length}',
            MorotaiColors.sky,
            isTablet,
          ),
          SizedBox(width: isTablet ? 14 : 10),
          _statCard(
            Icons.check_circle_rounded,
            'Selesai',
            '${riwayatList.length}',
            MorotaiColors.palm,
            isTablet,
          ),
          SizedBox(width: isTablet ? 14 : 10),
          _statCard(
            Icons.star_rounded,
            'Rata-rata',
            _avgScore > 0 ? _avgScore.toStringAsFixed(1) : '-',
            MorotaiColors.sand,
            isTablet,
          ),
        ],
      ),
    );
  }

  Widget _statCard(
    IconData icon,
    String label,
    String value,
    Color accent,
    bool isTablet,
  ) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: isTablet ? 18 : 12,
          horizontal: isTablet ? 16 : 12,
        ),
        decoration: BoxDecoration(
          color: MorotaiColors.ocean,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MorotaiColors.shallows.withOpacity(0.4)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: accent, size: isTablet ? 26 : 20),
            SizedBox(height: isTablet ? 8 : 6),
            Text(
              value,
              style: TextStyle(
                color: accent,
                fontSize: isTablet ? 28 : 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: MorotaiColors.textMuted,
                fontSize: isTablet ? 13 : 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Section header
  Widget _buildSectionHeader(BuildContext context) {
    final hPad = _BP.hPad(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 0),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [MorotaiColors.sky, MorotaiColors.foam],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'Ujian Aktif',
            style: TextStyle(
              color: MorotaiColors.textWhite,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 8),
          if (isRefreshing)
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  MorotaiColors.sky.withOpacity(0.7),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Grid
  Widget _buildGrid(BuildContext context) {
    final cols = _BP.gridColumns(context);
    final aspect = _BP.gridAspect(context);
    final hPad = _BP.hPad(context);
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 24),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: aspect,
        ),
        delegate: SliverChildBuilderDelegate(
          (ctx, i) => _UjianCard(
            ujian: ujianList[i],
            index: i,
            onTap: () => Navigator.pushNamed(
              ctx,
              '/ujian-detail',
              arguments: ujianList[i],
            ),
          ),
          childCount: ujianList.length,
        ),
      ),
    );
  }

  // ── States
  Widget _buildLoading(BuildContext context) => Padding(
    padding: EdgeInsets.all(_BP.hPad(context)),
    child: ShimmerCardGrid(count: 8),
  );

  Widget _buildError(BuildContext context) => Padding(
    padding: EdgeInsets.all(_BP.hPad(context)),
    child: Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: MorotaiColors.ocean,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MorotaiColors.coral.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            color: MorotaiColors.coral,
            size: 48,
          ),
          const SizedBox(height: 10),
          const Text(
            'Ombak Menghalangi!',
            style: TextStyle(
              color: MorotaiColors.textWhite,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            error ?? 'Terjadi kesalahan',
            style: const TextStyle(
              color: MorotaiColors.textMuted,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Coba Lagi'),
            style: ElevatedButton.styleFrom(
              backgroundColor: MorotaiColors.lagoon,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildEmpty(BuildContext context) => Padding(
    padding: EdgeInsets.all(_BP.hPad(context)),
    child: Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: MorotaiColors.ocean,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MorotaiColors.shallows.withOpacity(0.4)),
      ),
      child: Column(
        children: const [
          Icon(Icons.beach_access_rounded, color: MorotaiColors.sand, size: 56),
          SizedBox(height: 12),
          Text(
            'Pantai Masih Tenang',
            style: TextStyle(
              color: MorotaiColors.textWhite,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Belum ada ujian aktif saat ini.\nNikmati angin Morotai dulu ya!',
            style: TextStyle(
              color: MorotaiColors.textMuted,
              fontSize: 12,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

// ─────────────────────────────────────────────
//  MAIN DASHBOARD PAGE
// ─────────────────────────────────────────────
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _shimmerController;
  late AnimationController _waveController;
  late AnimationController _heroController;
  late Animation<double> _heroFade;
  late Animation<Offset> _heroSlide;

  int _selectedIndex = 0;
  bool _loading = true;
  bool _loadingRiwayat = true;
  bool _isRefreshing = false;
  String? _error;
  List<dynamic> _ujianList = [];
  List<dynamic> _riwayatList = [];

  String _userName = '';
  String _userInitial = '?';

  Timer? _refreshTimer;

  // ── Nav destinations shared between Rail & BottomNav
  static const _navDestinations = [
    (icon: Icons.home_rounded, outIcon: Icons.home_outlined, label: 'Beranda'),
    (
      icon: Icons.assignment_rounded,
      outIcon: Icons.assignment_outlined,
      label: 'Ujian',
    ),
    (
      icon: Icons.person_rounded,
      outIcon: Icons.person_outline_rounded,
      label: 'Profil',
    ),
  ];

  static const _tabTitles = ['Beranda', 'Ujian', 'Profil'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _heroController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _heroFade = CurvedAnimation(parent: _heroController, curve: Curves.easeOut);
    _heroSlide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _heroController, curve: Curves.easeOut));

    _loadUserInfo();
    _fetchUjianAktif();
    _fetchRiwayat();
    _startRefreshTimer();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _heroController.forward();
    });
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('nama') ?? prefs.getString('name') ?? '';
    if (mounted) {
      setState(() {
        _userName = name;
        _userInitial = name.isNotEmpty ? name.trim()[0].toUpperCase() : '?';
      });
    }
  }

  void _startRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) _autoRefresh();
    });
  }

  Future<void> _autoRefresh() async {
    if (_isRefreshing || !mounted) return;
    setState(() => _isRefreshing = true);
    await Future.wait([
      _fetchUjianAktif(silent: true),
      _fetchRiwayat(silent: true),
    ]);
    if (mounted) setState(() => _isRefreshing = false);
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _shimmerController.dispose();
    _waveController.dispose();
    _heroController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('token');
    }
    if (state == AppLifecycleState.resumed) {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if ((token == null || token.isEmpty) && mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      } else {
        _autoRefresh();
      }
    }
  }

  Future<void> _fetchUjianAktif({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    final url = Uri.parse('${ApiConfig.baseUrl}/api/siswa/ujian/aktif');
    try {
      final response = await http
          .get(url, headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 15));
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        if (mounted) setState(() => _ujianList = data['data']);
      } else {
        if (!silent && mounted) {
          setState(() => _error = data['message'] ?? 'Gagal ambil data ujian');
        }
      }
    } on TimeoutException {
      if (!silent && mounted) {
        setState(() => _error = 'Koneksi timeout, coba lagi');
      }
    } catch (e) {
      if (!silent && mounted) setState(() => _error = 'Terjadi error: $e');
    } finally {
      if (!silent && mounted) setState(() => _loading = false);
    }
  }

  Future<void> _fetchRiwayat({bool silent = false}) async {
    if (!silent && mounted) setState(() => _loadingRiwayat = true);
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    final url = Uri.parse('${ApiConfig.baseUrl}/api/siswa/ujian/riwayat');
    try {
      final response = await http
          .get(url, headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 15));
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        if (mounted) setState(() => _riwayatList = data['data']);
      }
    } catch (_) {
    } finally {
      if (!silent && mounted) setState(() => _loadingRiwayat = false);
    }
  }

  void _onNavTapped(int index) {
    if (_selectedIndex == index) return;
    HapticFeedback.lightImpact();
    setState(() => _selectedIndex = index);
    if (index == 0) _autoRefresh();
  }

  // ─────────────────────────────────────────
  //  BUILD ROOT
  // ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isTablet = _BP.isTablet(context);
    final isLarge = _BP.isTabletLarge(context);
    final isLandscape = _BP.isLandscape(context);

    // ── Tablet OR Phone-landscape → NavigationRail layout
    if (isTablet || (isLandscape && !isTablet)) {
      return Scaffold(
        backgroundColor: MorotaiColors.abyssal,
        body: SafeArea(
          // SafeArea here so NavigationRail + content respect notch/status bar
          // The rail's own SafeArea handles its internal padding separately
          bottom: false,
          child: Row(
            children: [
              _buildNavigationRail(isLarge),
              Container(
                width: 1,
                color: MorotaiColors.shallows.withOpacity(0.25),
              ),
              Expanded(
                child: Column(
                  children: [
                    _buildTabletTopBar(),
                    Expanded(child: _buildBody()),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // ── Phone portrait → AppBar + BottomNav
    return Scaffold(
      backgroundColor: MorotaiColors.abyssal,
      appBar: _buildPhoneAppBar(),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ─────────────────────────────────────────
  //  NAVIGATION RAIL
  // ─────────────────────────────────────────
  Widget _buildNavigationRail(bool isLarge) {
    final double railWidth = _BP.railWidth(context);
    final isLandscape = _BP.isLandscape(context);
    final isPhone = _BP.isPhone(context);

    // Phone landscape: use compact rail
    final bool showExtended = isLarge && !(isPhone && isLandscape);
    // Use compact logo when width is too narrow for text
    final bool showFullLogo = showExtended;

    return Container(
      width: railWidth,
      color: MorotaiColors.deep,
      child: SafeArea(
        top: false, // parent SafeArea already handles top inset
        child: Column(
          children: [
            // ── Logo
            Padding(
              padding: EdgeInsets.fromLTRB(
                showFullLogo ? 16 : 8,
                12,
                showFullLogo ? 16 : 8,
                8,
              ),
              child: showFullLogo
                  ? _buildRailLogoFull()
                  : _buildRailLogoCompact(),
            ),

            // ── Destinations
            Expanded(
              child: NavigationRail(
                backgroundColor: Colors.transparent,
                extended: showExtended,
                // Do NOT set minWidth/minExtendedWidth — the outer Container
                // already constrains the width. Setting these to railWidth
                // caused RenderFlex overflow when Flutter adds extra internal
                // padding. Use Flutter's defaults (56 compact, 256 extended).
                selectedIndex: _selectedIndex,
                onDestinationSelected: _onNavTapped,
                labelType: showExtended
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.selected,
                destinations: _navDestinations
                    .map(
                      (n) => NavigationRailDestination(
                        icon: Icon(
                          n.outIcon,
                          color: MorotaiColors.textDim,
                          size: 22,
                        ),
                        selectedIcon: Icon(
                          n.icon,
                          color: MorotaiColors.sky,
                          size: 22,
                        ),
                        label: Text(
                          n.label,
                          style: const TextStyle(
                            color: MorotaiColors.textWhite,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 4),
                      ),
                    )
                    .toList(),
                selectedIconTheme: const IconThemeData(
                  color: MorotaiColors.sky,
                ),
                unselectedIconTheme: const IconThemeData(
                  color: MorotaiColors.textDim,
                ),
                indicatorColor: MorotaiColors.lagoon.withOpacity(0.18),
                indicatorShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: MorotaiColors.sky.withOpacity(0.3),
                    width: 1,
                  ),
                ),
              ),
            ),

            // ── Avatar pinned to bottom
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _buildRailAvatar(showExtended),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRailLogoFull() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _logoBox(),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'SIMORO',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: MorotaiColors.textWhite,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                ),
              ),
              Text(
                'SMANLI',
                style: TextStyle(
                  color: MorotaiColors.foam,
                  fontSize: 8,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRailLogoCompact() => _logoBox();

  Widget _logoBox() {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [MorotaiColors.lagoon, MorotaiColors.foam],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: MorotaiColors.lagoon.withOpacity(0.5),
            blurRadius: 10,
          ),
        ],
      ),
      child: const Center(
        child: Icon(Icons.waves_rounded, color: Colors.white, size: 18),
      ),
    );
  }

  Widget _buildRailAvatar(bool isLarge) {
    final avatar = GestureDetector(
      onTap: () => _onNavTapped(2),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [MorotaiColors.lagoon, MorotaiColors.sky],
          ),
          border: Border.all(
            color: MorotaiColors.foam.withOpacity(0.4),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: MorotaiColors.sky.withOpacity(0.35),
              blurRadius: 8,
            ),
          ],
        ),
        child: Center(
          child: Text(
            _userInitial,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );

    if (!isLarge) return avatar;

    // Extended rail: show name beside avatar
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          avatar,
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _userName.isNotEmpty ? _userName : 'Siswa',
                  style: const TextStyle(
                    color: MorotaiColors.textWhite,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const Text(
                  'Lihat profil',
                  style: TextStyle(
                    color: MorotaiColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  //  TABLET / LANDSCAPE TOP BAR
  // ─────────────────────────────────────────
  Widget _buildTabletTopBar() {
    final topPad = MediaQuery.of(context).padding.top;
    final isPhoneLandscape = _BP.isPhone(context) && _BP.isLandscape(context);
    // Phone landscape: body SafeArea already handles top padding, bar is shorter
    final barHeight = isPhoneLandscape ? 48.0 : 56.0 + topPad;
    final contentTopPad = isPhoneLandscape ? 0.0 : topPad;

    return Container(
      height: barHeight,
      padding: EdgeInsets.only(top: contentTopPad, left: 16, right: 8),
      decoration: BoxDecoration(
        color: MorotaiColors.deep,
        border: Border(
          bottom: BorderSide(color: MorotaiColors.shallows.withOpacity(0.25)),
        ),
      ),
      child: Row(
        children: [
          Text(
            _tabTitles[_selectedIndex],
            style: const TextStyle(
              color: MorotaiColors.textWhite,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
          if (_isRefreshing) ...[
            const SizedBox(width: 12),
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  MorotaiColors.sky.withOpacity(0.7),
                ),
              ),
            ),
          ],
          const Spacer(),
          // Refresh button only on Beranda tab
          if (_selectedIndex == 0)
            _topBarButton(
              icon: Icons.refresh_rounded,
              label: 'Refresh',
              onTap: () {
                HapticFeedback.lightImpact();
                _fetchUjianAktif();
                _fetchRiwayat();
              },
            ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(
              Icons.notifications_rounded,
              color: MorotaiColors.foam,
              size: 22,
            ),
            onPressed: () => HapticFeedback.lightImpact(),
          ),
        ],
      ),
    );
  }

  Widget _topBarButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: MorotaiColors.shallows.withOpacity(0.2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MorotaiColors.sky.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: MorotaiColors.sky, size: 14),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: MorotaiColors.sky,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  //  PHONE APP BAR  (portrait only)
  // ─────────────────────────────────────────
  PreferredSizeWidget _buildPhoneAppBar() {
    return AppBar(
      backgroundColor: MorotaiColors.deep,
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      titleSpacing: 20,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: MorotaiColors.shallows.withOpacity(0.25),
        ),
      ),
      title: Row(
        children: [
          _logoBox(),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'SIMORO',
                style: TextStyle(
                  color: MorotaiColors.textWhite,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                  height: 1,
                ),
              ),
              Text(
                'SMANLI',
                style: TextStyle(
                  color: MorotaiColors.foam,
                  fontSize: 8,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 4,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(
            Icons.notifications_rounded,
            color: MorotaiColors.foam,
            size: 22,
          ),
          onPressed: () => HapticFeedback.lightImpact(),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: GestureDetector(
            onTap: () => _onNavTapped(2),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [MorotaiColors.lagoon, MorotaiColors.sky],
                ),
                border: Border.all(
                  color: MorotaiColors.foam.withOpacity(0.4),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: MorotaiColors.sky.withOpacity(0.35),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  _userInitial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────
  //  BODY SWITCHER (IndexedStack)
  // ─────────────────────────────────────────
  Widget _buildBody() {
    return IndexedStack(
      index: _selectedIndex,
      children: [
        _DashboardHomeTab(
          key: const ValueKey('page_dashboard'),
          shimmerController: _shimmerController,
          waveController: _waveController,
          heroFade: _heroFade,
          heroSlide: _heroSlide,
          loading: _loading,
          error: _error,
          ujianList: _ujianList,
          riwayatList: _riwayatList,
          userName: _userName,
          isRefreshing: _isRefreshing,
          onRefresh: () {
            _fetchUjianAktif();
            _fetchRiwayat();
          },
          onNavUjian: () => _onNavTapped(1),
        ),
        KeyedSubtree(key: const ValueKey('page_ujian'), child: UjianPage()),
        KeyedSubtree(key: const ValueKey('page_profil'), child: ProfilPage()),
      ],
    );
  }

  // ─────────────────────────────────────────
  //  BOTTOM NAV  (phone portrait only)
  // ─────────────────────────────────────────
  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: MorotaiColors.deep,
        border: Border(
          top: BorderSide(color: MorotaiColors.shallows.withOpacity(0.3)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _navDestinations
                .asMap()
                .entries
                .map(
                  (e) => _navItem(
                    e.key,
                    e.value.icon,
                    e.value.outIcon,
                    e.value.label,
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int idx, IconData active, IconData inactive, String label) {
    final isActive = _selectedIndex == idx;
    return GestureDetector(
      onTap: () => _onNavTapped(idx),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
        decoration: BoxDecoration(
          gradient: isActive
              ? LinearGradient(
                  colors: [
                    MorotaiColors.lagoon.withOpacity(0.2),
                    MorotaiColors.sky.withOpacity(0.12),
                  ],
                )
              : null,
          borderRadius: BorderRadius.circular(14),
          border: isActive
              ? Border.all(color: MorotaiColors.sky.withOpacity(0.35))
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? active : inactive,
              color: isActive ? MorotaiColors.sky : MorotaiColors.textDim,
              size: 22,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: isActive ? MorotaiColors.sky : MorotaiColors.textDim,
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  WAVE PAINTER
// ─────────────────────────────────────────────
class _WavePainter extends CustomPainter {
  final double progress;
  final Color color;
  const _WavePainter(this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    _drawWave(canvas, size, 0.6, 0.2, 0.0, color);
    _drawWave(canvas, size, 0.7, 0.15, 1.2, color.withOpacity(0.5));
  }

  void _drawWave(
    Canvas canvas,
    Size size,
    double yBase,
    double amplitude,
    double phaseOffset,
    Color c,
  ) {
    final paint = Paint()
      ..color = c
      ..style = PaintingStyle.fill;
    final path = Path();
    path.moveTo(0, size.height * yBase);
    for (double x = 0; x <= size.width; x++) {
      final y =
          size.height * yBase +
          math.sin(
                (x / size.width * 2 * math.pi) +
                    (progress * 2 * math.pi) +
                    phaseOffset,
              ) *
              size.height *
              amplitude;
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.progress != progress || old.color != color;
}
