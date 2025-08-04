// screens/game_screen.dart
import 'package:flutter/material.dart';

class GameScreen extends StatelessWidget {
  final String roomCode;

  const GameScreen({super.key, required this.roomCode});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text("Game - $roomCode")),
      body: const Center(
        child: Text(
          "Game Started!",
          style: TextStyle(color: Colors.white, fontSize: 24),
        ),
      ),
    );
  }
}