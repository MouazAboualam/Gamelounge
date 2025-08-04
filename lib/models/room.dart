// models/room.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class GameRoom {
  final String roomCode;
  final String roomName;
  final String hostId;
  final String createdBy;
  final int maxPlayers;
  final bool isAutoMode;
  final bool gameStarted;
  final bool isActive;
  final DateTime createdAt;
  final int playerCount;

  GameRoom({
    required this.roomCode,
    required this.roomName,
    required this.hostId,
    required this.createdBy,
    required this.maxPlayers,
    required this.isAutoMode,
    required this.gameStarted,
    required this.isActive,
    this.playerCount = 0,
    required this.createdAt,
  });

  // Factory: Create from Firestore document
  factory GameRoom.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final timestamp = data['createdAt'] as Timestamp?;
    return GameRoom(
      roomCode: data['roomCode'] ?? doc.id,
      roomName: data['roomName'] ?? 'Unnamed Room',
      hostId: data['hostId'] ?? '',
      createdBy: data['createdBy'] ?? 'Unknown',
      maxPlayers: _toInt(data['maxPlayers']),
      isAutoMode: data['isAutoMode'] == true,
      gameStarted: data['gameStarted'] == true,
      isActive: data['isActive'] == true,
      playerCount: _toInt(data['playerCount']),
      createdAt: timestamp?.toDate() ?? DateTime.now(),
    );
  }

  // Helper to convert dynamic to int
  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value)?.toInt() ?? 0;
    return 0;
  }

  // Convert back to map for Firestore (if needed)
  Map<String, dynamic> toFirestore() {
    return {
      'roomCode': roomCode,
      'roomName': roomName,
      'hostId': hostId,
      'createdBy': createdBy,
      'maxPlayers': maxPlayers,
      'isAutoMode': isAutoMode,
      'gameStarted': gameStarted,
      'isActive': isActive,
      'playerCount': playerCount,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GameRoom && roomCode == other.roomCode;

  @override
  int get hashCode => roomCode.hashCode;

  @override
  String toString() => 'GameRoom($roomCode, $roomName, $playerCount/$maxPlayers)';
}