class CasinoGame {
  final String id;
  final String name;
  final String description;
  final String imagePath;
  final GameCategory category;
  final double minBet;
  final double maxBet;
  final int popularity;
  final bool isNew;
  final bool isHot;
  final DateTime createdAt;
  final DateTime updatedAt;

  CasinoGame({
    required this.id,
    required this.name,
    required this.description,
    required this.imagePath,
    required this.category,
    required this.minBet,
    required this.maxBet,
    required this.popularity,
    this.isNew = false,
    this.isHot = false,
    required this.createdAt,
    required this.updatedAt,
  });

  CasinoGame copyWith({
    String? id,
    String? name,
    String? description,
    String? imagePath,
    GameCategory? category,
    double? minBet,
    double? maxBet,
    int? popularity,
    bool? isNew,
    bool? isHot,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => CasinoGame(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    imagePath: imagePath ?? this.imagePath,
    category: category ?? this.category,
    minBet: minBet ?? this.minBet,
    maxBet: maxBet ?? this.maxBet,
    popularity: popularity ?? this.popularity,
    isNew: isNew ?? this.isNew,
    isHot: isHot ?? this.isHot,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'imagePath': imagePath,
    'category': category.name,
    'minBet': minBet,
    'maxBet': maxBet,
    'popularity': popularity,
    'isNew': isNew,
    'isHot': isHot,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory CasinoGame.fromJson(Map<String, dynamic> json) => CasinoGame(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String,
    imagePath: json['imagePath'] as String,
    category: GameCategory.values.firstWhere((e) => e.name == json['category']),
    minBet: (json['minBet'] as num).toDouble(),
    maxBet: (json['maxBet'] as num).toDouble(),
    popularity: json['popularity'] as int,
    isNew: json['isNew'] as bool? ?? false,
    isHot: json['isHot'] as bool? ?? false,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
}

enum GameCategory { slots, roulette, poker, blackjack, baccarat, dice, craps, all }

extension GameCategoryExtension on GameCategory {
  String get displayName {
    switch (this) {
      case GameCategory.slots:
        return 'Slots';
      case GameCategory.roulette:
        return 'Roleta';
      case GameCategory.poker:
        return 'Poker';
      case GameCategory.blackjack:
        return 'Blackjack';
      case GameCategory.baccarat:
        return 'Baccarat';
      case GameCategory.dice:
        return 'Dados';
      case GameCategory.craps:
        return 'Craps';
      case GameCategory.all:
        return 'Todos';
    }
  }
}
