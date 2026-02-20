import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:slot/components/category_chip.dart';
import 'package:slot/components/game_card.dart';
import 'package:slot/models/casino_game.dart';
import 'package:slot/service/auth_service.dart';
import 'package:slot/service/game_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GameService _gameService = GameService();
  final AuthService _authService = AuthService();
  GameCategory _selectedCategory = GameCategory.all;
  List<CasinoGame> _displayedGames = [];
  bool _isLoading = true;
  double _walletMain = 0.0;
  double _walletBonus = 0.0;

  String? _userRole;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    setState(() => _isLoading = true);

    await _gameService.initialize();

    if (_authService.isLoggedIn) {
      final balances = await _authService.getUserBalances();

      _walletMain = balances['main'] ?? 0.0;
      _walletBonus = balances['bonus'] ?? 0.0;

      _userRole = await _authService.getUserRole();
    }

    setState(() {
      _displayedGames = _gameService.getAllGames();
      _isLoading = false;
    });
  }

  void _filterByCategory(GameCategory category) {
    setState(() {
      _selectedCategory = category;
      _displayedGames = _gameService.getGamesByCategory(category);
    });
  }

  void _showVipDialog(BuildContext context) {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary.withOpacity(0.1),
                  theme.colorScheme.secondary.withOpacity(0.1),
                ],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock, size: 60, color: Colors.amber),
                const SizedBox(height: 16),
                Text(
                  "Conteúdo VIP",
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(
                  "Para acessar este jogo torne-se VIP 👑",
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    context.push('/vip'); // opcional
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text("Tornar-se VIP"),
                ),
                const SizedBox(height: 8),
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Fechar")),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 900;
    final isTablet = size.width > 600 && size.width <= 900;

    return Scaffold(
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 80,
                    height: 80,
                    child: CircularProgressIndicator(
                      strokeWidth: 6,
                      valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                    ),
                  ).animate(onPlay: (controller) => controller.repeat()).shimmer(duration: 1500.ms),
                  const SizedBox(height: 24),
                  Text(
                    'Carregando o cassino...',
                    style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onSurface),
                  ),
                ],
              ),
            )
          : CustomScrollView(
              slivers: [
                _buildAppBar(theme, isDesktop),
                SliverToBoxAdapter(child: _buildHeroSection(theme, size)),
                SliverToBoxAdapter(child: _buildCategoryFilter(theme)),
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 80 : (isTablet ? 40 : 20),
                    vertical: 40,
                  ),
                  sliver: _buildGameGrid(isDesktop, isTablet),
                ),
              ],
            ),
    );
  }

  Widget _buildAppBar(ThemeData theme, bool isDesktop) {
    final user = _authService.currentUser;

    return SliverAppBar(
      expandedHeight: 0,
      floating: true,
      pinned: true,
      backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.95),
      elevation: 0,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [theme.colorScheme.primary, theme.colorScheme.secondary],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.casino, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Text(
            'LAS VEGAS',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
      actions: [
        if (user != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(Icons.account_balance_wallet, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Saldo: \$${_walletMain.toStringAsFixed(2)}',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Bônus: \$${_walletBonus.toStringAsFixed(2)}',
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            icon: Icon(Icons.person, color: theme.colorScheme.primary),
            onPressed: () async {
              final isAdmin = await _authService.isAdmin();

              if (isAdmin) {
                context.push('/admin-wallet');
              } else {
                context.push('/wallet');
              }
            },
          ),
        ] else ...[
          TextButton(
            onPressed: () => context.push('/login'),
            style: TextButton.styleFrom(foregroundColor: theme.colorScheme.primary),
            child: const Text('ENTRAR'),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => context.push('/register'),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
            ),
            child: const Text('CADASTRAR'),
          ),
        ],
        const SizedBox(width: 16),
      ],
    );
  }

  Widget _buildHeroSection(ThemeData theme, Size size) {
    final isDesktop = size.width > 900;

    return Container(
      constraints: BoxConstraints(minHeight: isDesktop ? 500 : 400),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.2),
            theme.colorScheme.secondary.withValues(alpha: 0.2),
            theme.colorScheme.tertiary.withValues(alpha: 0.2),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: CasinoPatternPainter(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('🎰', style: TextStyle(fontSize: isDesktop ? 80 : 60))
                      .animate(onPlay: (controller) => controller.repeat())
                      .shake(duration: 2000.ms, hz: 2, rotation: 0.05),
                  const SizedBox(height: 24),
                  Text(
                    'BEM-VINDO AO',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      letterSpacing: 4,
                      fontWeight: FontWeight.w600,
                    ),
                  ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.3, end: 0),
                  const SizedBox(height: 8),
                  Text(
                    'CASSINO SABOR LAS VEGAS',
                    style: theme.textTheme.displayMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(duration: 800.ms, delay: 200.ms).slideY(begin: -0.3, end: 0),
                  const SizedBox(height: 16),
                  Text(
                    'A emoção de Vegas na palma da sua mão',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(duration: 800.ms, delay: 400.ms),
                  const SizedBox(height: 40),
                  ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: ElevatedButton(
                          onPressed: () => context.push('/register'),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(
                              horizontal: isDesktop ? 48 : 24,
                              vertical: isDesktop ? 20 : 14,
                            ),
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                            elevation: 8,
                            shadowColor: theme.colorScheme.primary.withValues(alpha: 0.5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star, size: 24),
                              const SizedBox(width: 12),
                              Text(
                                'COMEÇAR AGORA',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .animate()
                      .fadeIn(duration: 1000.ms, delay: 600.ms)
                      .scale(begin: const Offset(0.8, 0.8)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryFilter(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: GameCategory.values.map((category) {
            return Padding(
              padding: const EdgeInsets.only(right: 12),
              child: CategoryChip(
                category: category,
                isSelected: _selectedCategory == category,
                onTap: () => _filterByCategory(category),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildGameGrid(bool isDesktop, bool isTablet) {
    final crossAxisCount = isDesktop ? 3 : (isTablet ? 2 : 1);

    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: isDesktop ? 0.85 : (isTablet ? 0.8 : 0.75),
        crossAxisSpacing: 24,
        mainAxisSpacing: 24,
      ),
      delegate: SliverChildBuilderDelegate((context, index) {
        final game = _displayedGames[index];
        final theme = Theme.of(context);
        return GameCard(
          game: game,
          onTap: () {
            if (index == 0) {
              context.push('/slot');
            } else {
              _showVipDialog(context);
            }
          },

          /*onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Iniciando ${game.name}...'),
                backgroundColor: theme.colorScheme.primary,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
          },*/
        ).animate().fadeIn(duration: 400.ms, delay: (50 * index).ms).slideY(begin: 0.2, end: 0);
      }, childCount: _displayedGames.length),
    );
  }
}

class CasinoPatternPainter extends CustomPainter {
  final Color color;

  CasinoPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    for (var i = 0; i < size.width; i += 60) {
      for (var j = 0; j < size.height; j += 60) {
        canvas.drawCircle(Offset(i.toDouble(), j.toDouble()), 3, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
