import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:slot/game/slot_machine_page.dart';
import 'package:slot/pages/admin_wallet_page.dart';
import 'package:slot/pages/home_page.dart';
import 'package:slot/pages/login_page.dart';
import 'package:slot/pages/register_page.dart';
import 'package:slot/pages/wallet_page.dart';
import 'package:slot/pages/withdraw_page.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        pageBuilder: (context, state) => NoTransitionPage(child: const HomePage()),
      ),
      GoRoute(
        path: AppRoutes.slot,
        name: 'slot',
        builder: (context, state) => const SlotMachinePage(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const RegisterPage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(path: '/wallet', builder: (context, state) => WalletPage()),
      GoRoute(path: '/withdraw', builder: (context, state) => const WithdrawPage()),
      GoRoute(path: '/admin-wallet', builder: (context, state) => const AdminWalletPage()),
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
    ],
  );
}

class AppRoutes {
  static const String home = '/';
  static const String slot = '/slot';
  static const String register = '/register';
  static const String wallet = '/wallet';
  static const String withdraw = '/withdraw';
  static const String adminWallet = '/admin-wallet';
  static const String login = '/login';
}
