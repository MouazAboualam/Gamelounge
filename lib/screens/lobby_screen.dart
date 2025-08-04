// screens/lobby_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../screens/room_screen.dart';
import '../widgets/room_card.dart';
import '../models/player.dart'; // <-- Make sure this exists

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final CollectionReference roomsRef = FirebaseFirestore.instance.collection('rooms');
  final FirebaseAuth auth = FirebaseAuth.instance;

  GamePlayer? _currentUser; // ✅ Now using full player model
  Timer? _cleanupTimer;

  @override
void initState() {
  super.initState();
  _initializeUser();

  WidgetsBinding.instance.addPostFrameCallback((_) {
    _statusChange();
    Future.delayed(const Duration(seconds: 1), _statusDelete);
  });

  _cleanupTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
    if (mounted) {
      _statusChange();
      Future.delayed(const Duration(seconds: 1), _statusDelete);
    }
  });
}

  @override
  void dispose() {
    _cleanupTimer?.cancel();
    super.dispose();
  }

  // === Initialize or load the current user ===
  void _initializeUser() async {
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }
    final user = auth.currentUser!;
    final userId = user.uid;

    final playerDoc = await FirebaseFirestore.instance.collection('players').doc(userId).get();

    GamePlayer player;
    if (!playerDoc.exists) {
      // Create new player profile
      final userName = "Guest_${userId.substring(0, 4)}";
      final icon = '👤';
      await FirebaseFirestore.instance.collection('players').doc(userId).set({
        'userId': userId,
        'userName': userName,
        'icon': icon,
        'currentRoom': null,
        'createdAt': FieldValue.serverTimestamp(),
      });

      player = GamePlayer(
        userId: userId,
        userName: userName,
        icon: icon,
        createdAt: DateTime.now(),
        currentRoom: null,
      );
    } else {
      // Load existing
      player = GamePlayer.fromFirestore(playerDoc);
    }

    // Save to local state
    if (mounted) {
      setState(() {
        _currentUser = player;
      });
    }
  }

  // Helper to safely convert dynamic values to int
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

  // === AUTO CLEANUP 1: Deactivate empty rooms ===
  void _statusChange() async {
    try {
      print("🔍 Starting _statusChange...");
      final QuerySnapshot querySnapshot = await roomsRef.where('isActive', isEqualTo: true).get();
      print("Found ${querySnapshot.docs.length} active rooms.");

      final batch = FirebaseFirestore.instance.batch();
      int updatedCount = 0;

      for (final doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        final playerCount = _toInt(data['playerCount']);
        final roomId = data['roomCode'] ?? doc.id;

        print("Room $roomId has playerCount = $playerCount");

        if (playerCount <= 0) {
          final docRef = roomsRef.doc(doc.id);
          batch.update(docRef, {'isActive': false});
          updatedCount++;
          print("✅ Marking room $roomId for deactivation");
        }
      }

      if (updatedCount > 0) {
        await batch.commit();
        print("✅ Successfully deactivated $updatedCount rooms.");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Closed $updatedCount empty rooms")),
          );
        }
      } else {
        print("🟢 No rooms to deactivate.");
      }
    } catch (e, s) {
      print("❌ Error in _statusChange: $e\n$s");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Update failed: $e")),
        );
      }
    }
  }

  // === AUTO CLEANUP 2: Delete inactive rooms ===
  void _statusDelete() async {
    try {
      final QuerySnapshot querySnapshot = await roomsRef.where('isActive', isEqualTo: false).get();
      if (querySnapshot.docs.isEmpty) {
        print("No inactive rooms to delete.");
        return;
      }

      final batch = FirebaseFirestore.instance.batch();

      for (final doc in querySnapshot.docs) {
        final playersSubcollection = doc.reference.collection('players');
        final playersSnapshot = await playersSubcollection.get();
        for (final playerDoc in playersSnapshot.docs) {
          batch.delete(playerDoc.reference);
        }
        batch.delete(doc.reference);
      }

      await batch.commit();
      print("Deleted ${querySnapshot.docs.length} inactive rooms.");
    } catch (e) {
      print("Error in _statusDelete: $e");
    }
  }

  // === CREATE ROOM DIALOG ===
  void _createRoom() {
    if (_currentUser == null) return;

    String roomName = "Game ${TimeOfDay.now().format(context)}";
    int maxPlayers = 5;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text("Create New Game"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "You are: ${_currentUser?.userName}",
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 12),
              const Text("Room Name:"),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  autofocus: true,
                  maxLength: 20,
                  textAlign: TextAlign.start,
                  onChanged: (value) {
                    setStateDialog(() {
                      roomName = value.trim().isNotEmpty ? value : "Unnamed Game";
                    });
                  },
                  controller: TextEditingController(text: roomName),
                  textDirection: TextDirection.ltr,
                ),
              ),
              const SizedBox(height: 16),
              const Text("Max Players:"),
              Slider(
                value: maxPlayers.toDouble(),
                min: 3,
                max: 12,
                divisions: 9,
                label: maxPlayers.toString(),
                onChanged: (v) => setStateDialog(() => maxPlayers = v.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                final userId = _currentUser!.userId;
                final roomCode = 'ROOM${DateTime.now().millisecondsSinceEpoch % 100000}';
                final roomDoc = roomsRef.doc(roomCode);

                try {
                  // Create the room
                  await roomDoc.set({
                    'roomCode': roomCode,
                    'roomName': roomName,
                    'hostId': userId,
                    'createdBy': _currentUser!.userName,
                    'maxPlayers': maxPlayers,
                    'isAutoMode': true,
                    'gameStarted': false,
                    'isActive': true,
                    'createdAt': FieldValue.serverTimestamp(),
                    'playerCount': 0,
                  });

                  // Add host to room players
                  await roomDoc.collection('players').doc(userId).set({
                    'userId': userId,
                    'userName': _currentUser!.userName,
                    'icon': _currentUser!.icon,
                    'isHost': true,
                    'joinedAt': FieldValue.serverTimestamp(),
                  });

                  // Update player's currentRoom
                  await FirebaseFirestore.instance
                      .collection('players')
                      .doc(userId)
                      .update({'currentRoom': roomCode});

                  // Close dialog
                  if (ctx.mounted) Navigator.pop(ctx);
                  await Future.delayed(const Duration(milliseconds: 100));

                  // Navigate to RoomScreen
                  if (context.mounted) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RoomScreen(roomCode: roomCode),
                      ),
                    );
                  }
                } on FirebaseException catch (e) {
                  if (ctx.mounted) Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Error: ${e.message ?? 'Unknown'}")),
                  );
                } catch (e) {
                  if (ctx.mounted) Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Failed: $e")),
                  );
                }
              },
              child: const Text("Create"),
            ),
          ],
        ),
      ),
    );
  }

  // === JOIN ROOM DIALOG ===
  void _joinRoom() async {
    if (_currentUser == null) return;

    final TextEditingController codeController = TextEditingController();
    final result = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Join Room"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Enter the Room Code",
              style: TextStyle(color: Colors.grey[700]),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: codeController,
              autofocus: true,
              maxLength: 10,
              decoration: const InputDecoration(
                hintText: "e.g. ROOM12345",
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                if (value.isNotEmpty) {
                  codeController.value = TextEditingValue(
                    text: value.toUpperCase(),
                    selection: codeController.selection,
                  );
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              final code = codeController.text.trim().toUpperCase();
              if (code.isEmpty) return;
              Navigator.pop(ctx, code);
            },
            child: const Text("Join"),
          ),
        ],
      ),
    );

    if (result == null || result == false) return;
    final String roomCode = result;
    final userId = _currentUser!.userId;

    try {
      final roomRef = roomsRef.doc(roomCode);
      final roomSnap = await roomRef.get();

      if (!roomSnap.exists) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Room not found.")));
        return;
      }

      final data = roomSnap.data() as Map<String, dynamic>?;
      if (data == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Invalid room data.")));
        return;
      }

      if (data['isActive'] == false) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Room is closed.")));
        return;
      }

      final maxPlayers = _toInt(data['maxPlayers']);
      final playerCount = _toInt(data['playerCount']);
      if (playerCount >= maxPlayers) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Room is full!")));
        return;
      }

      // Add player to room
      await roomRef.collection('players').doc(userId).set({
        'userId': userId,
        'userName': _currentUser!.userName,
        'icon': _currentUser!.icon,
        'isHost': false,
        'joinedAt': FieldValue.serverTimestamp(),
      });

      // Increment player count
      await roomRef.update({'playerCount': FieldValue.increment(1)});

      // Update player's currentRoom
      await FirebaseFirestore.instance.collection('players').doc(userId).update({
        'currentRoom': roomCode,
      });

      // Navigate
      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RoomScreen(roomCode: roomCode),
          ),
        );
      }
    } on FirebaseException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${e.message ?? 'Unknown'}")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to join: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      body: Stack(
        children: [
          // === USER INFO HEADER ===
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey[850],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[700]!, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // User Icon
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _currentUser?.userName.isNotEmpty ?? false
                          ? _currentUser!.userName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Username
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "You are",
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          _currentUser?.userName ?? "Loading...",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // === ROOM LIST WITH PADDING ===
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 80, 16, 16),
            child: Container(
              margin: const EdgeInsets.only(top: 16),
              decoration: BoxDecoration(
                color: Colors.grey[850],
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey[700]!, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: StreamBuilder<QuerySnapshot>(
                  stream: roomsRef
                      .where('isActive', isEqualTo: true)
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: Colors.white));
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          "Error: ${snapshot.error}",
                          style: const TextStyle(color: Colors.red),
                        ),
                      );
                    }

                    final querySnapshot = snapshot.data;
                    if (!snapshot.hasData || querySnapshot == null || querySnapshot.docs.isEmpty) {
                      return const Center(
                        child: Text(
                          "No active rooms.\nCreate one to get started!",
                          style: TextStyle(color: Colors.white70, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                      );
                    }

                    final validRooms = querySnapshot.docs.where((doc) {
                      if (!doc.exists) return false;
                      final data = doc.data();
                      return data is Map<String, dynamic> && data['roomCode'] != null;
                    }).toList();

                    if (validRooms.isEmpty) {
                      return const Center(
                        child: Text(
                          "No rooms available.",
                          style: TextStyle(color: Colors.white70),
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: EdgeInsets.zero,
                      itemCount: validRooms.length,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        color: Colors.grey[700],
                        indent: 16,
                        endIndent: 16,
                      ),
                      itemBuilder: (ctx, index) {
                        final doc = validRooms[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final roomCode = data['roomCode'] as String? ?? "Unknown";
                        final roomName = data['roomName'] as String? ?? "Unnamed Room";
                        final hostName = data['createdBy'] as String? ?? "Host";
                        final playerCount = _toInt(data['playerCount']);
                        final maxPlayers = _toInt(data['maxPlayers']);
                        final isAutoMode = data['isAutoMode'] as bool? ?? true;

                        DateTime? createdAt;
                        final timestamp = data['createdAt'] as Timestamp?;
                        if (timestamp != null) {
                          createdAt = timestamp.toDate();
                        }

                        return RoomCard(
                          roomCode: roomCode,
                          roomName: roomName,
                          hostName: hostName,
                          playerCount: playerCount,
                          maxPlayers: maxPlayers,
                          isAutoMode: isAutoMode,
                          createdAt: createdAt,
                          onJoined: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RoomScreen(roomCode: roomCode),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),

          // === TOP RIGHT BUTTONS ===
          Positioned(
            top: 16,
            right: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.small(
                  heroTag: 'join_btn',
                  backgroundColor: Colors.blue,
                  onPressed: _joinRoom,
                  child: const Text("Join", style: TextStyle(fontSize: 12)),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'create_btn',
                  backgroundColor: Colors.red,
                  onPressed: _createRoom,
                  child: const Text("Create", style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}