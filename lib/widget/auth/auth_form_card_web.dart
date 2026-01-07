// lib/widget/auth/auth_form_card_web.dart
import 'package:flutter/material.dart';

class AuthFormCardWeb extends StatelessWidget {
  final String title;
  final double width;
  final Widget child;

  const AuthFormCardWeb({
    super.key,
    required this.title,
    required this.child,
    this.width = 450,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: width,
        padding: const EdgeInsets.all(32.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6.0),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 10.0,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18.0, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            child,
          ],
        ),
      ),
    );
  }
}
