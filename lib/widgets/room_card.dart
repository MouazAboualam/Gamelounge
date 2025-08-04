// widgets/room_card.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RoomCard extends StatelessWidget {
  final String roomCode;
  final String roomName;
  final String hostName;
  final int playerCount;
  final int maxPlayers;
  final bool isAutoMode;
  final DateTime? createdAt;

  // Callback to trigger when join is successful (to navigate)
  final VoidCallback onJoined;

  const RoomCard({
    super.key,
    required this.roomCode,
    required this.roomName,
    required this.hostName,
    required this.playerCount,
    required this.maxPlayers,
    required this.isAutoMode,
    this.createdAt,
    required this.onJoined,
  });



@override
Widget build(BuildContext context) {
  final isFull = playerCount >= maxPlayers;

  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.grey[850],
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.grey[700]!, width: 1),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.1),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Row(
      children: [
        // Left Section: Room Info
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Room Name
              Text(
                roomName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),

            
              const SizedBox(height: 4),
              Text(
                "Players: $playerCount / $maxPlayers",
                style: TextStyle(
                  fontSize: 13,
                  color: isFull ? Colors.redAccent : Colors.white,
                  fontWeight: isFull ? FontWeight.bold : null,
                ),
              ),
              if (createdAt != null)
                Text(
                  "Created ${_formatTime(createdAt!)}",
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
            ],
          ),
        ),

        // Right Section: Mode Badge + Join Button (Same Row)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Mode Badge (Auto / Manual)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: isAutoMode ? Colors.green : Colors.orange,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isAutoMode ? "Auto" : "Manual",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            // Join Button
            SizedBox(
              width: 70,
              child: ElevatedButton(
                onPressed: isFull ? null : () => _joinRoom(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isFull ? Colors.grey : Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  "Join",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

  // Format time as HH:MM
  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  // Safe int converter
  int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.round();
    if (value is String) {
      final parsed = double.tryParse(value);
      return parsed?.round() ?? 0;
    }
    return 0;
  }

  // Join Room Logic
  Future<void> _joinRoom(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Authentication error.")),
      );
      return;
    }
    final userId = user.uid;

    try {
      // Get player data
      final playerDoc = await FirebaseFirestore.instance
          .collection('players')
          .doc(userId)
          .get();

      final String userName = playerDoc.get('userName') ?? 'Guest';
      final String icon = playerDoc.get('icon') ?? '👤';

      final roomRef = FirebaseFirestore.instance.collection('rooms').doc(roomCode);

      // Check if room exists
      final roomSnap = await roomRef.get();
      if (!roomSnap.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Room no longer exists.")),
        );
        return;
      }

      final data = roomSnap.data();
      final currentCount = data?['playerCount'] ?? 0;
      final max = data?['maxPlayers'] ?? 6;

      final int playerCount = _toInt(currentCount);
      final int maxPlayers = _toInt(max);

      if (playerCount >= maxPlayers) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Room is full!")),
        );
        return;
      }

      // Add user to room's players subcollection
      await roomRef.collection('players').doc(userId).set({
        'userId': userId,
        'userName': userName,
        'icon': icon,
        'isHost': false,
        'joinedAt': FieldValue.serverTimestamp(),
      });

      // Increment player count
      await roomRef.update({'playerCount': FieldValue.increment(1)});

      // Update player's current room
      await FirebaseFirestore.instance.collection('players').doc(userId).update({
        'currentRoom': roomCode,
      });

      // Notify parent (LobbyScreen) to navigate
      onJoined();
    } on FirebaseException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Join failed: ${e.message ?? 'Unknown'}")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }
}