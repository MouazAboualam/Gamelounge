// models/player.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class GamePlayer {
  final String userId;
  final String userName;
  final String icon;
  final DateTime createdAt;
  final String? currentRoom;
  final bool isHost; // Derived from room context, not stored in /players
  final bool isAlive;
  final bool isReady; // Useful for game start

  // Will be set during game setup
  String? role;        // e.g., "detective", "mafia"
  String? roleId;      // if using card.id
  bool hasRoleRevealed;

  GamePlayer({
    required this.userId,
    required this.userName,
    required this.icon,
    required this.createdAt,
    this.currentRoom,
    this.isHost = false,
    this.isAlive = true,
    this.isReady = false,
    this.role,
    this.roleId,
    this.hasRoleRevealed = false,
  });

  // Factory: Create from Firestore document
  factory GamePlayer.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final timestamp = data['createdAt'] as Timestamp?;
    return GamePlayer(
      userId: doc.id,
      userName: data['userName'] ?? 'Unknown',
      icon: data['icon'] ?? '👤',
      createdAt: timestamp?.toDate() ?? DateTime.now(),
      currentRoom: data['currentRoom'],
    );
  }

  // Convert back to map for Firestore updates
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userName': userName,
      'icon': icon,
      'currentRoom': currentRoom,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  // For local game use: copyWith to update state
  GamePlayer copyWith({
    String? currentRoom,
    bool? isHost,
    bool? isAlive,
    bool? isReady,
    String? role,
    String? roleId,
    bool? hasRoleRevealed,
  }) {
    return GamePlayer(
      userId: userId,
      userName: userName,
      icon: icon,
      createdAt: createdAt,
      currentRoom: currentRoom ?? this.currentRoom,
      isHost: isHost ?? this.isHost,
      isAlive: isAlive ?? this.isAlive,
      isReady: isReady ?? this.isReady,
      role: role ?? this.role,
      roleId: roleId ?? this.roleId,
      hasRoleRevealed: hasRoleRevealed ?? this.hasRoleRevealed,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GamePlayer && userId == other.userId;

  @override
  int get hashCode => userId.hashCode;

  @override
  String toString() => 'GamePlayer($userName, Role: $role, Alive: $isAlive)';
}