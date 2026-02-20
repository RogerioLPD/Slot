import 'dart:math';
import 'package:flutter/material.dart';
import 'package:slot/service/auth_service.dart';

enum GameStatus { idle, spinning, win, lose }

class SlotSymbol {
  final String id;
  final String assetPath;
  final double multiplier;
  final Color color;

  const SlotSymbol({
    required this.id,
    required this.assetPath,
    required this.multiplier,
    required this.color,
  });
}

class SlotController extends ChangeNotifier {
  static const double minBet = 10.0;
  static const double maxBet = 1000.0;

  final AuthService _authService = AuthService();

  double _walletMain = 0.0;
  double _walletBonus = 0.0;
  double _currentBet = 50.0;
  double _lastWin = 0.0;

  GameStatus _status = GameStatus.idle;

  double _betFromMain = 0.0;
  double _betFromBonus = 0.0;

  List<int> _targetIndices = [0, 0, 0];

  // Getters
  double get walletMain => _walletMain;
  double get walletBonus => _walletBonus;
  double get totalBalance => _walletMain + _walletBonus;
  double get currentBet => _currentBet;
  double get lastWin => _lastWin;
  GameStatus get status => _status;
  List<int> get targetIndices => _targetIndices;
  bool get isSpinning => _status == GameStatus.spinning;

  // ===============================
  // 🔥 LOAD REAL BALANCE
  // ===============================
  Future<void> loadBalances() async {
    final balances = await _authService.getUserBalances();
    _walletMain = balances['main'] ?? 0;
    _walletBonus = balances['bonus'] ?? 0;
    notifyListeners();
  }

  final List<SlotSymbol> symbols = [
    SlotSymbol(
      id: 'cherry',
      assetPath: 'assets/images/berry.png',
      multiplier: 2,
      color: Colors.red,
    ),
    SlotSymbol(
      id: 'lemon',
      assetPath: 'assets/images/lemon.png',
      multiplier: 3,
      color: Colors.yellow,
    ),
    SlotSymbol(
      id: 'grapes',
      assetPath: 'assets/images/graple.png',
      multiplier: 5,
      color: Colors.purple,
    ),
    SlotSymbol(id: 'bell', assetPath: 'assets/images/bar.png', multiplier: 10, color: Colors.amber),
    SlotSymbol(
      id: 'seven',
      assetPath: 'assets/images/seven.png',
      multiplier: 20,
      color: Colors.redAccent,
    ),
    SlotSymbol(
      id: 'diamond',
      assetPath: 'assets/images/diamond.png',
      multiplier: 50,
      color: Colors.blueAccent,
    ),
  ];

  void increaseBet() {
    if (_currentBet < maxBet && !isSpinning) {
      _currentBet += 10;
      notifyListeners();
    }
  }

  void decreaseBet() {
    if (_currentBet > minBet && !isSpinning) {
      _currentBet -= 10;
      notifyListeners();
    }
  }

  void maxBetBtn() {
    if (!isSpinning) {
      _currentBet = maxBet;
      notifyListeners();
    }
  }

  // ===============================
  // 🔥 START SPIN (REAL DEBIT)
  // ===============================
  Future<List<int>> startSpin() async {
    if (isSpinning || totalBalance < _currentBet) {
      return _targetIndices;
    }

    _status = GameStatus.spinning;
    _lastWin = 0;
    notifyListeners();

    double remaining = _currentBet;
    _betFromMain = 0;
    _betFromBonus = 0;

    if (_walletMain > 0) {
      final fromMain = remaining <= _walletMain ? remaining : _walletMain;
      remaining -= fromMain;
      _betFromMain = fromMain;
    }

    if (remaining > 0 && _walletBonus > 0) {
      final fromBonus = remaining <= _walletBonus ? remaining : _walletBonus;
      remaining -= fromBonus;
      _betFromBonus = fromBonus;
    }

    if (remaining > 0) {
      _status = GameStatus.idle;
      notifyListeners();
      return _targetIndices;
    }

    // 🔥 DEBITA NO BANCO
    await _authService.debitBet(_currentBet);

    // Atualiza saldo local após debitar
    await loadBalances();

    final random = Random();
    _targetIndices = [
      random.nextInt(symbols.length),
      random.nextInt(symbols.length),
      random.nextInt(symbols.length),
    ];

    return _targetIndices;
  }

  // ===============================
  // 🔥 COMPLETE SPIN (REAL CREDIT)
  // ===============================
  Future<void> completeSpin() async {
    if (!isSpinning) return;

    await _calculateWin();
    notifyListeners();
  }

  Future<void> _calculateWin() async {
    final s1 = symbols[_targetIndices[0]];
    final s2 = symbols[_targetIndices[1]];
    final s3 = symbols[_targetIndices[2]];

    double winAmount = 0;

    if (s1.id == s2.id && s2.id == s3.id) {
      winAmount = _currentBet * s1.multiplier;
      _status = GameStatus.win;
    } else if (s1.id == s2.id) {
      winAmount = _currentBet * (s1.multiplier * 0.5);
      _status = GameStatus.win;
    } else if (s2.id == s3.id) {
      winAmount = _currentBet * (s2.multiplier * 0.5);
      _status = GameStatus.win;
    } else {
      _status = GameStatus.lose;
    }

    if (winAmount > 0) {
      final totalBet = _betFromMain + _betFromBonus;

      double toMain = winAmount;
      double toBonus = 0;

      if (totalBet > 0) {
        final bonusRatio = _betFromBonus / totalBet;
        toBonus = winAmount * bonusRatio;
        toMain = winAmount - toBonus;
      }

      // 🔥 CREDITA NO BANCO
      await _authService.creditWin(toMain, toBonus);

      _lastWin = winAmount;

      // Atualiza saldo após ganhar
      await loadBalances();
    }

    _betFromMain = 0;
    _betFromBonus = 0;
  }

  SlotSymbol getSymbol(int index) => symbols[index % symbols.length];
}
