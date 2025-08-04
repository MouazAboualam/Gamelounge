// widgets/player_card.dart
import 'package:flutter/material.dart';

class PlayerCard extends StatelessWidget {
  final String userName;
  final String icon;
  final bool isHost;
  final bool isMe;

  const PlayerCard({
    super.key,
    required this.userName,
    required this.icon,
    this.isHost = false,
    this.isMe = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.grey[800],
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            // Icon (Emoji or Avatar)
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isHost ? Colors.red.withOpacity(0.3) : Colors.blue.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text(
                  icon,
                  style: const TextStyle(fontSize: 20),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // User Name
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userName,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: isMe ? FontWeight.bold : FontWeight.normal,
                      fontSize: 16,
                    ),
                  ),
                  if (isHost)
                    const Text(
                      "Host",
                      style: TextStyle(color: Colors.red, fontSize: 12),
                    ),
                ],
              ),
            ),

            // Badge: "You"
            if (isMe)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  "You",
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
          ],
        ),
      ),
    );
  }
}