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

// ─────────────────────────────────────────────
//  ISOLATED CARD WIDGET — Fixes rebuild issue
// ─────────────────────────────────────────────
class _UjianCard extends StatefulWidget {
  final Map<String, dynamic> ujian;
  final int index;
  final VoidCallback onTap;

  const _UjianCard({
    Key? key,
    required this.ujian,
    required this.index,
    required this.onTap,
  }) : super(key: key);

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

    // Stagger entry per card
    Future.delayed(Duration(milliseconds: widget.index * 60), () {
      if (mounted) _entryController.forward();
    });
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  String _getMapelEmoji(String mapel) {
    final m = mapel.toLowerCase();
    if (m.contains('mat')) return '📐';
    if (m.contains('fis')) return '⚛️';
    if (m.contains('kim')) return '🧪';
    if (m.contains('bio')) return '🌿';
    if (m.contains('ipa')) return '🔬';
    if (m.contains('ips') || m.contains('sejar')) return '🗺️';
    if (m.contains('ing')) return '🇬🇧';
    if (m.contains('ind')) return '🇮🇩';
    if (m.contains('agam')) return '☪️';
    if (m.contains('pjok') || m.contains('olah')) return '⚽';
    if (m.contains('seni')) return '🎨';
    if (m.contains('tik') || m.contains('info') || m.contains('komp'))
      return '💻';
    if (m.contains('ekonom')) return '📈';
    if (m.contains('geo')) return '🌏';
    return '📝';
  }

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 10),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final styles = _cardStyles[widget.index % _cardStyles.length];
    final c1 = styles[0];
    final c2 = styles[1];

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
            // LayoutBuilder agar semua ukuran relatif terhadap cell grid
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final iconSize = w * 0.42; // ~42% lebar card
                final fontSize = w * 0.09; // teks nama
                final fontSizeSm = w * 0.075; // teks badge & jam
                final padding = w * 0.1;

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
                        // Decorative circles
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
                        // Content
                        Padding(
                          padding: EdgeInsets.all(padding),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Icon gradient box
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
                                  child: Text(
                                    _getMapelEmoji(widget.ujian['mapel'] ?? ''),
                                    style: TextStyle(fontSize: iconSize * 0.48),
                                  ),
                                ),
                              ),
                              SizedBox(height: w * 0.06),
                              // Nama ujian
                              Text(
                                widget.ujian['nama'] ?? '-',
                                style: TextStyle(
                                  color: MorotaiColors.textWhite,
                                  fontSize: fontSize,
                                  fontWeight: FontWeight.w700,
                                  height: 1.25,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: w * 0.04),
                              // Mapel badge
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: w * 0.06,
                                  vertical: w * 0.02,
                                ),
                                decoration: BoxDecoration(
                                  color: c1.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(w * 0.08),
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
                              SizedBox(height: w * 0.04),
                              // Jam mulai
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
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
                          ),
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
//  MAIN DASHBOARD PAGE
// ─────────────────────────────────────────────
class DashboardPage extends StatefulWidget {
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  // Animation controllers
  late AnimationController _shimmerController; // subtle background shimmer
  late AnimationController _waveController; // hero wave
  late AnimationController _heroController; // hero entry animation
  late Animation<double> _heroFade;
  late Animation<Offset> _heroSlide;

  late TabController _tabController;

  int _selectedIndex = 0;
  bool _loading = true;
  bool _loadingRiwayat = true;
  bool _isRefreshing = false;
  String? _error;
  List<dynamic> _ujianList = [];
  List<dynamic> _riwayatList = [];

  // User info (fetched from SharedPreferences or API)
  String _userName = '';
  String _userInitial = '?';

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    // Subtle infinite shimmer for backgrounds (slow)
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    // Wave animation
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    // One-shot hero entry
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

    // Delay hero entry slightly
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

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    final newIndex = _tabController.index;
    if (newIndex != _selectedIndex) {
      setState(() => _selectedIndex = newIndex);
      HapticFeedback.lightImpact();
      if (newIndex == 1) {
        _fetchUjianAktif(silent: true);
        _fetchRiwayat(silent: true);
      }
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _tabController
      ..removeListener(_onTabChanged)
      ..dispose();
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
        // Silently refresh data on resume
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
      if (!silent && mounted)
        setState(() => _error = 'Koneksi timeout, coba lagi');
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
      // Silent fail — riwayat is non-critical
    } finally {
      if (!silent && mounted) setState(() => _loadingRiwayat = false);
    }
  }

  int get _ujianSelesai => _riwayatList.length;

  void _onNavTapped(int index) {
    _tabController.animateTo(index);
    HapticFeedback.lightImpact();
  }

  // ── BUILD ──────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MorotaiColors.abyssal,
      appBar: _selectedIndex == 0 ? _buildDashboardAppBar() : _buildTabAppBar(),
      body: IndexedStack(
        index: _selectedIndex,
        children: [_buildDashboardBody(), UjianPage(), ProfilPage()],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ── APP BARS ───────────────────────────────

  PreferredSizeWidget _buildDashboardAppBar() {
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
          Container(
            width: 34,
            height: 34,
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
              child: Text('🌊', style: TextStyle(fontSize: 17)),
            ),
          ),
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
        // Notification bell — ready for future implementation
        IconButton(
          icon: const Icon(
            Icons.notifications_rounded,
            color: MorotaiColors.foam,
            size: 22,
          ),
          onPressed: () {
            // TODO: Navigate to notifications page
            HapticFeedback.lightImpact();
          },
        ),
        // Avatar — shows real user initial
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
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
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
                  _userInitial, // ✅ Dynamic, not hard-coded 'S'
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

  PreferredSizeWidget _buildTabAppBar() {
    const titles = ['Dashboard', 'Ujian', 'Profil'];
    return AppBar(
      backgroundColor: MorotaiColors.deep,
      elevation: 0,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      title: Text(
        titles[_selectedIndex],
        style: const TextStyle(
          color: MorotaiColors.textWhite,
          fontWeight: FontWeight.w700,
          fontSize: 18,
          letterSpacing: 0.3,
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: MorotaiColors.shallows.withOpacity(0.25),
        ),
      ),
    );
  }

  // ── DASHBOARD BODY ─────────────────────────

  Widget _buildDashboardBody() {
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
        // Top-right ambient glow — animates subtly
        Positioned(
          top: -60,
          right: -60,
          child: AnimatedBuilder(
            animation: _shimmerController,
            builder: (_, __) => Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    MorotaiColors.lagoon.withOpacity(
                      0.08 + 0.05 * _shimmerController.value,
                    ),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        // Bottom-left ambient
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
        CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildHeroHeader()),
            SliverToBoxAdapter(child: _buildStatsRow()),
            SliverToBoxAdapter(child: _buildSectionHeader()),
            if (_loading)
              SliverToBoxAdapter(child: _buildLoadingState())
            else if (_error != null)
              SliverToBoxAdapter(child: _buildErrorState())
            else if (_ujianList.isEmpty)
              SliverToBoxAdapter(child: _buildEmptyState())
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.crossAxisExtent;
                    // Responsive columns: phone=3, tablet portrait=4, tablet landscape=5
                    final crossAxisCount = width < 500
                        ? 3
                        : width < 800
                        ? 4
                        : 5;
                    // Aspect ratio: cukup ruang untuk icon + teks 2 baris + badge + jam
                    final aspectRatio = width < 500 ? 0.72 : 0.78;

                    return SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: aspectRatio,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) => _UjianCard(
                          ujian: _ujianList[i],
                          index: i,
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/ujian-detail',
                            arguments: _ujianList[i],
                          ),
                        ),
                        childCount: _ujianList.length,
                      ),
                    );
                  },
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ],
    );
  }

  // ── HERO HEADER ────────────────────────────

  Widget _buildHeroHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth > 500;
        final hPad = isTablet ? 24.0 : 16.0;
        final heroFontSize = isTablet ? 30.0 : 24.0;
        return Padding(
          padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 0),
          child: FadeTransition(
            opacity: _heroFade,
            child: SlideTransition(
              position: _heroSlide,
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF0A5F8A),
                      Color(0xFF0090C8),
                      Color(0xFF00B4E6),
                    ],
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
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Animated wave — isolated so only this widget rebuilds
                    Positioned(
                      right: -8,
                      bottom: -12,
                      child: AnimatedBuilder(
                        animation: _waveController,
                        builder: (_, __) => CustomPaint(
                          size: const Size(120, 55),
                          painter: _WavePainter(
                            _waveController.value,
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Location badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.25),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('🏝️', style: TextStyle(fontSize: 12)),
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
                        // Greeting with dynamic name
                        if (_userName.isNotEmpty)
                          Text(
                            'Halo, $_userName! 👋',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.85),
                              fontSize: isTablet ? 16 : 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        if (_userName.isNotEmpty) const SizedBox(height: 4),
                        Text(
                          'Selami Ilmu,\nRaih Prestasi! 🌊',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: heroFontSize,
                            fontWeight: FontWeight.w900,
                            height: 1.2,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Seperti laut Morotai yang dalam,\npengetahuanmu tak berbatas.',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.78),
                            fontSize: isTablet ? 14 : 12,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        GestureDetector(
                          onTap: () => _onNavTapped(1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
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
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }, // close LayoutBuilder builder
    ); // close LayoutBuilder
  } // close _buildHeroHeader

  // ── STATS ROW ──────────────────────────────

  Widget _buildStatsRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth > 500;
        final hPad = isTablet ? 24.0 : 16.0;
        return Padding(
          padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 0),
          child: Row(
            children: [
              _statCard(
                emoji: '📋',
                label: 'Aktif',
                value: '${_ujianList.length}',
                accent: MorotaiColors.sky,
                isTablet: isTablet,
              ),
              SizedBox(width: isTablet ? 14 : 10),
              _statCard(
                emoji: '✅',
                label: 'Selesai',
                value: '$_ujianSelesai',
                accent: MorotaiColors.palm,
                isTablet: isTablet,
              ),
              SizedBox(width: isTablet ? 14 : 10),
              _statCard(
                emoji: '⏳',
                label: 'Menunggu',
                value: '0',
                accent: MorotaiColors.sand,
                isTablet: isTablet,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statCard({
    required String emoji,
    required String label,
    required String value,
    required Color accent,
    bool isTablet = false,
  }) {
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
            Text(emoji, style: TextStyle(fontSize: isTablet ? 26 : 20)),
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

  // ── SECTION HEADER ─────────────────────────

  Widget _buildSectionHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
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
          // Refresh indicator — only shows when actually refreshing
          if (_isRefreshing)
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  MorotaiColors.sky.withOpacity(0.7),
                ),
                backgroundColor: Colors.transparent,
              ),
            ),
          const Spacer(),
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              _fetchUjianAktif();
              _fetchRiwayat();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: MorotaiColors.shallows.withOpacity(0.2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MorotaiColors.sky.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.refresh_rounded,
                    color: MorotaiColors.sky,
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Refresh',
                    style: TextStyle(
                      color: MorotaiColors.sky,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── STATES (loading / error / empty) ───────

  Widget _buildLoadingState() {
    return SizedBox(
      height: 220,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 44,
              height: 44,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  MorotaiColors.sky,
                ),
                backgroundColor: MorotaiColors.shallows.withOpacity(0.3),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Menyelami data ujian... 🌊',
              style: TextStyle(color: MorotaiColors.textMuted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: MorotaiColors.ocean,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: MorotaiColors.coral.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            const Text('🌪️', style: TextStyle(fontSize: 40)),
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
              _error!,
              style: const TextStyle(
                color: MorotaiColors.textMuted,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                _fetchUjianAktif();
                _fetchRiwayat();
              },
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
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: MorotaiColors.ocean,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: MorotaiColors.shallows.withOpacity(0.4)),
        ),
        child: const Column(
          children: [
            Text('🏖️', style: TextStyle(fontSize: 48)),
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
              'Belum ada ujian aktif saat ini.\nNikmati angin Morotai dulu ya! 🌴',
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

  // ── BOTTOM NAV ─────────────────────────────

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
            children: [
              _navItem(0, Icons.home_rounded, Icons.home_outlined, 'Beranda'),
              _navItem(
                1,
                Icons.assignment_rounded,
                Icons.assignment_outlined,
                'Ujian',
              ),
              _navItem(
                2,
                Icons.person_rounded,
                Icons.person_outline_rounded,
                'Profil',
              ),
            ],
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
                fontSize: 10,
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
