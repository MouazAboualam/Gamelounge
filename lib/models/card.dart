// models/card.dart

class GameCard {
  /// Unique, stable identifier for the card (used in code, saving, logic)
  final String id;

  /// Display name shown to players (can be localized or styled)
  final String name;

  /// Team affiliation: "Good", "Evil", "Neutral"
  final String team;

  /// Short description of the ability
  final String ability;

  /// Full description of the role
  final String description;

  /// Whether this role acts during the night phase
  final bool isNightAction;

  /// Order of action in the night phase (lower = earlier)
  final int actionOrder;

  /// Whether the role can target themselves
  final bool canTargetSelf;

  GameCard({
    required this.id,
    required this.name,
    required this.team,
    required this.ability,
    required this.description,
    this.isNightAction = true,
    this.actionOrder = 99,
    this.canTargetSelf = false,
  });

  /// Convert to JSON for saving or network transfer
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'team': team,
      'ability': ability,
      'description': description,
      'isNightAction': isNightAction,
      'actionOrder': actionOrder,
      'canTargetSelf': canTargetSelf,
    };
  }

  /// Reconstruct from JSON
  static GameCard fromJson(Map<String, dynamic> json) {
    return GameCard(
      id: json['id'],
      name: json['name'],
      team: json['team'],
      ability: json['ability'],
      description: json['description'],
      isNightAction: json['isNightAction'] ?? true,
      actionOrder: json['actionOrder'] ?? 99,
      canTargetSelf: json['canTargetSelf'] ?? false,
    );
  }

  /// Equality check based on ID (important for comparisons)
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GameCard && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'GameCard($id)';
}