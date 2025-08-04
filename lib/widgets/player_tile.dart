// widgets/player_tile.dart
import 'package:flutter/material.dart';

class PlayerTile extends StatelessWidget {
  final String? name;
  final bool isHost;
  final bool isMe;

  const PlayerTile({
    super.key,
    this.name,
    required this.isHost,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: isHost ? Colors.red : Colors.blue,
        child: Text(
          (name ?? '??').substring(0, 2).toUpperCase(),
          style: const TextStyle(fontSize: 12, color: Colors.white),
        ),
      ),
      title: Text(
        name ?? "Unknown",
        style: TextStyle(
          color: Colors.white,
          fontWeight: isMe ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: Wrap(
        spacing: 8,
        children: [
          if (isHost)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                "Host",
                style: TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
          if (isMe)
            const Icon(Icons.verified_user, size: 16, color: Colors.green),
        ],
      ),
    );
  }
}