import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:slot/models/casino_game.dart';

class GameService {
  static const String _gamesKey = 'casino_games';
  List<CasinoGame> _games = [];
  bool _isLoading = false;

  Future<void> initialize() async {
    if (_isLoading) return;
    _isLoading = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final gamesJson = prefs.getString(_gamesKey);

      if (gamesJson != null) {
        final List<dynamic> decoded = jsonDecode(gamesJson);
        _games = decoded.map((json) => CasinoGame.fromJson(json)).toList();
      } else {
        _games = _getDefaultGames();
        await _saveGames();
      }
    } catch (e) {
      debugPrint('Failed to load games: $e');
      _games = _getDefaultGames();
    } finally {
      _isLoading = false;
    }
  }

  Future<void> _saveGames() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final gamesJson = jsonEncode(_games.map((g) => g.toJson()).toList());
      await prefs.setString(_gamesKey, gamesJson);
    } catch (e) {
      debugPrint('Failed to save games: $e');
    }
  }

  List<CasinoGame> getAllGames() => List.unmodifiable(_games);

  List<CasinoGame> getGamesByCategory(GameCategory category) {
    if (category == GameCategory.all) return getAllGames();
    return _games.where((game) => game.category == category).toList();
  }

  List<CasinoGame> getHotGames() => _games.where((game) => game.isHot).toList();

  List<CasinoGame> getNewGames() => _games.where((game) => game.isNew).toList();

  CasinoGame? getGameById(String id) {
    try {
      return _games.firstWhere((game) => game.id == id);
    } catch (e) {
      return null;
    }
  }

  List<CasinoGame> _getDefaultGames() {
    final now = DateTime.now();
    return [
      CasinoGame(
        id: '1',
        name: 'Mega Fortune Slots',
        description: 'Jackpot progressivo com rodadas bônus incríveis',
        imagePath: 'assets/images/slots.png',
        category: GameCategory.slots,
        minBet: 1.0,
        maxBet: 500.0,
        popularity: 98,
        isHot: true,
        isNew: false,
        createdAt: now,
        updatedAt: now,
      ),

      CasinoGame(
        id: '2',
        name: 'Blackjack Premium',
        description: '21 com dealers ao vivo e múltiplas mãos',
        imagePath: 'assets/images/blackjack.png',
        category: GameCategory.blackjack,
        minBet: 5.0,
        maxBet: 2500.0,
        popularity: 96,
        isHot: true,
        isNew: false,
        createdAt: now,
        updatedAt: now,
      ),
      CasinoGame(
        id: '3',
        name: 'Lightning Dice',
        description: 'Dados com multiplicadores relâmpago',
        imagePath: 'assets/images/dice.png',
        category: GameCategory.dice,
        minBet: 1.0,
        maxBet: 1000.0,
        popularity: 88,
        isHot: false,
        isNew: true,
        createdAt: now,
        updatedAt: now,
      ),

      CasinoGame(
        id: '4',
        name: 'Baccarat Royal',
        description: 'O jogo preferido dos high-rollers',
        imagePath: 'assets/images/baccarat.png',
        category: GameCategory.baccarat,
        minBet: 25.0,
        maxBet: 15000.0,
        popularity: 85,
        isHot: false,
        isNew: false,
        createdAt: now,
        updatedAt: now,
      ),
      CasinoGame(
        id: '5',
        name: 'Craps Master',
        description: 'A emoção dos dados em Las Vegas',
        imagePath: 'assets/images/craps.png',
        category: GameCategory.craps,
        minBet: 5.0,
        maxBet: 5000.0,
        popularity: 82,
        isHot: false,
        isNew: false,
        createdAt: now,
        updatedAt: now,
      ),

      CasinoGame(
        id: '6',
        name: 'Caribbean Poker',
        description: 'Poker progressivo com jackpot',
        imagePath: 'assets/images/caribbeanpoker.png',
        category: GameCategory.poker,
        minBet: 5.0,
        maxBet: 1000.0,
        popularity: 87,
        isHot: false,
        isNew: false,
        createdAt: now,
        updatedAt: now,
      ),
      CasinoGame(
        id: '7',
        name: 'Roleta Americana',
        description: 'Duplo zero para mais emoção',
        imagePath: 'assets/images/roletaamericana.png',
        category: GameCategory.roulette,
        minBet: 2.0,
        maxBet: 3000.0,
        popularity: 89,
        isHot: false,
        isNew: false,
        createdAt: now,
        updatedAt: now,
      ),
    ];
  }
}
