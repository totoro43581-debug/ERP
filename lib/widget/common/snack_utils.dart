// lib/widget/common/snack_utils.dart
import 'package:flutter/material.dart';

class SnackUtils {
  SnackUtils._();

  static void show(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
