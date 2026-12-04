import 'package:flutter/material.dart';
import 'package:frontend/cors/colores.dart';

class ChatHeader extends StatelessWidget {
  const ChatHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 12),
        Container(
          width: 42,
          height: 4.5,
          decoration: BoxDecoration(
            color: ColoresApp.border,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: ColoresApp.surfaceVariant,
                child: Icon(
                  Icons.shopping_bag_rounded,
                  color: ColoresApp.primary,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Calzado Mar&Paz',
                    style: TextStyle(
                      color: ColoresApp.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    'Asistente virtual de la tienda',
                    style: TextStyle(color: ColoresApp.success, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: ColoresApp.border),
      ],
    );
  }
}
