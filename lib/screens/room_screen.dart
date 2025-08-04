// screens/room_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import '../widgets/player_card.dart';
import '../screens/game_screen.dart';

class RoomScreen extends StatefulWidget {
  final String roomCode;
  const RoomScreen({super.key, required this.roomCode});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late String _myName;
  late String _myIcon;
  late DocumentReference _roomRef;
  bool _isLeaving = false;

  @override
  void initState() {
    super.initState();
    _initializeUser();
    _roomRef = _firestore.collection('rooms').doc(widget.roomCode);
    // Delay join to avoid setState() during build
    Future.delayed(Duration.zero, _joinRoom);
  }
  
  // Safe int converter
int _toInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is double) return value.toInt();
  if (value is String) return int.tryParse(value)?.toInt() ?? 0;
  return 0;
}

  // Initialize user (anonymous login + profile setup)
  void _initializeUser() async {
    if (_auth.currentUser == null) {
      await _auth.signInAnonymously();
    }
    final user = _auth.currentUser!;
    final userId = user.uid;

    final playerDoc = await _firestore.collection('players').doc(userId).get();

    setState(() {
      _myName = playerDoc.data()?['userName'] ?? 'Guest';
      _myIcon = playerDoc.data()?['icon'] ?? '👤';
    });

    // Ensure player document exists
    await _firestore.collection('players').doc(userId).set({
      'userId': userId,
      'userName': _myName,
      'icon': _myIcon,
      'currentRoom': null,
      'isHost': false,
    }, SetOptions(merge: true));
  }

  // Join the room and update player/room data
  Future<void> _joinRoom() async {
    final user = _auth.currentUser;
    if (user == null || _isLeaving) return;
    final userId = user.uid;

    try {
      final roomSnap = await _roomRef.get();
      if (!roomSnap.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Room not found.")),
          );
          Navigator.pop(context);
        }
        return;
      }

      final roomData = roomSnap.data() as Map<String, dynamic>?;
      final isHost = roomData?['hostId'] == userId;

      // Update local player status
      await _firestore.collection('players').doc(userId).update({
        'currentRoom': widget.roomCode,
        'isHost': isHost,
      });

      // Add to room's players collection
      await _roomRef.collection('players').doc(userId).set({
        'userId': userId,
        'userName': _myName,
        'icon': _myIcon,
        'isHost': isHost,
        'joinedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Update player count
      final playerCount = (await _roomRef.collection('players').get()).size;
      await _roomRef.update({'playerCount': playerCount});
    } on FirebaseException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Join failed: ${e.message}")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    }
  }

  // Leave room and handle host transfer
  Future<void> _leaveRoom() async {
  if (_isLeaving) return;
  setState(() => _isLeaving = true);

  final user = _auth.currentUser;
  if (user == null) {
    if (mounted) Navigator.pop(context);
    return;
  }
  final userId = user.uid;

  try {
    final roomSnap = await _roomRef.get();
    if (!roomSnap.exists) {
      if (mounted) Navigator.pop(context);
      return;
    }

    final data = roomSnap.data() as Map<String, dynamic>?;
    final hostId = data?['hostId'] as String?;

    // Get remaining players ordered by join time (oldest first)
    final playerQuery = await _roomRef
        .collection('players')
        .orderBy('joinedAt', descending: false)
        .get();

    final remainingPlayers = playerQuery.docs
        .where((doc) => doc.id != userId) // Exclude leaving user
        .toList();

    // Remove leaving user from room
    await _roomRef.collection('players').doc(userId).delete();

    // Update player count
    await _roomRef.update({'playerCount': remainingPlayers.length});

    // If current user is host and there are remaining players
    if (hostId == userId && remainingPlayers.isNotEmpty) {
      final newHostDoc = remainingPlayers.first;
      final newHostId = newHostDoc.get('userId') as String;

      // Update room host
      await _roomRef.update({'hostId': newHostId});

      // Update new host status in global players collection
      await _firestore.collection('players').doc(newHostId).update({'isHost': true});

      // Update new host status in room's players subcollection
      await _roomRef.collection('players').doc(newHostId).update({'isHost': true});
    }

    // Clear current room and host status for leaving user
    await _firestore.collection('players').doc(userId).update({
      'currentRoom': null,
      'isHost': false,
    });
  } catch (e) {
    // Silently ignore cleanup errors
  } finally {
    if (mounted) Navigator.pop(context);
  }
}

  // Start game (host only)
  Future<void> _startGame() async {
    final user = _auth.currentUser;
    if (user == null || _isLeaving) return;

    try {
      final roomSnap = await _roomRef.get();
      if (!roomSnap.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Room not found.")),
          );
          Navigator.pop(context);
        }
        return;
      }

      final data = roomSnap.data() as Map<String, dynamic>?;
      if (data?['hostId'] != user.uid) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Only the host can start the game.")),
          );
        }
        return;
      }

      final playerCount = (await _roomRef.collection('players').get()).size;
      if (playerCount < 2) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Need at least 2 players to start.")),
          );
        }
        return;
      }

      // Start the game
      await _roomRef.update({
        'gameStarted': true,
        'startedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => GameScreen(roomCode: widget.roomCode),
          ),
          (route) => false,
        );
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Start failed: ${e.message}")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    }
  }

  @override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: Colors.grey[900],
    // ✅ AppBar removed completely
    body: WillPopScope(
      onWillPop: () async {
        _leaveRoom();
        return false;
      },
      child: Column(
        children: [
          // === ROOM HEADER (Now acts as header) ===
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[800],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Room Name
                StreamBuilder<DocumentSnapshot>(
                  stream: _roomRef.snapshots(),
                  builder: (context, roomSnapshot) {
                    if (!roomSnapshot.hasData || !roomSnapshot.data!.exists) {
                      return const Text(
                        "Room",
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      );
                    }
                    final data = roomSnapshot.data!.data() as Map<String, dynamic>?;
                    final roomName = data?['roomName'] as String? ?? "Unnamed Room";
                    return Text(
                      roomName,
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    );
                  },
                ),
                const SizedBox(height: 4),
                // Host & Player Info
                Row(
                  children: [
                    Expanded(
                      child: StreamBuilder<DocumentSnapshot>(
                        stream: _roomRef.snapshots(),
                        builder: (context, roomSnapshot) {
                          if (!roomSnapshot.hasData || !roomSnapshot.data!.exists) {
                            return const SizedBox.shrink();
                          }
                          final data = roomSnapshot.data!.data() as Map<String, dynamic>?;
                          final maxPlayers = _toInt(data?['maxPlayers']);

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              
                              const SizedBox(height: 4),
                              StreamBuilder<QuerySnapshot>(
                                stream: _roomRef.collection('players').snapshots(),
                                builder: (context, playerSnapshot) {
                                  final playerCount = playerSnapshot.hasData ? playerSnapshot.data!.docs.length : 0;
                                  return Text(
                                    "Players: $playerCount / $maxPlayers",
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                  );
                                },
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    // "You're Host" badge
                    StreamBuilder<DocumentSnapshot>(
                      stream: _roomRef.snapshots(),
                      builder: (context, roomSnapshot) {
                        if (!roomSnapshot.hasData || !roomSnapshot.data!.exists) {
                          return const SizedBox.shrink();
                        }
                        final data = roomSnapshot.data!.data() as Map<String, dynamic>?;
                        final hostId = data?['hostId'] as String?;
                        final isCurrentUserHost = hostId != null && _auth.currentUser?.uid == hostId;

                        if (isCurrentUserHost) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              "You're Host",
                              style: TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Room Code with Copy Button
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.grey[700],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[500]!, width: 1),
                        ),
                        child: Text(
                          widget.roomCode,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'monospace',
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.content_copy, size: 20, color: Colors.white70),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: widget.roomCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Room code copied: ${widget.roomCode}")),
                        );
                      },
                      tooltip: "Copy Room Code",
                    ),
                  ],
                ),
              ],
            ),
          ),

          // === PLAYER LIST IN STYLED CONTAINER ===
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[850],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[700]!, width: 1),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: StreamBuilder<QuerySnapshot>(
                  stream: _roomRef.collection('players').orderBy('joinedAt').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: Colors.white));
                    }
                    if (snapshot.hasError) {
                      return const Center(child: Text("Failed to load players", style: TextStyle(color: Colors.red)));
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Text("No players joined yet...", style: TextStyle(color: Colors.white70)),
                      );
                    }

                    return ListView(
                      children: snapshot.data!.docs.map((doc) {
                        if (!doc.exists) return const SizedBox.shrink();
                        final data = doc.data() as Map<String, dynamic>;
                        final userName = data['userName'] as String? ?? "Unknown";
                        final icon = data['icon'] as String? ?? '👤';
                        final isHost = data['isHost'] as bool? ?? false;
                        final userId = data['userId'] as String?;
                        final isMe = userId == _auth.currentUser?.uid;

                        return PlayerCard(
                          userName: userName,
                          icon: icon,
                          isHost: isHost,
                          isMe: isMe,
                        );
                      }).toList(),
                    );
                  },
                ),
              ),
            ),
          ),

          // === ACTION BUTTONS (Start Game & Leave Room) ===
          StreamBuilder<DocumentSnapshot>(
            stream: _roomRef.snapshots(),
            builder: (context, roomSnapshot) {
              if (!roomSnapshot.hasData || !roomSnapshot.data!.exists) {
                return const SizedBox.shrink();
              }
              final data = roomSnapshot.data!.data() as Map<String, dynamic>?;
              final isHost = data?['hostId'] == _auth.currentUser?.uid;

              return Container(
                padding: const EdgeInsets.all(16),
                color: Colors.grey[850],
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Start Game Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isHost
                            ? _startGame
                            : () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text("Only the host can start the game.")),
                                );
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isHost ? Colors.red : Colors.grey[600],
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text(
                          "Start Game",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Leave Room Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _leaveRoom,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white70),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text(
                          "Leave Room",
                          style: TextStyle(color: Colors.white70, fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    ),
  );
}

  @override
  void dispose() {
    super.dispose();
  }
}