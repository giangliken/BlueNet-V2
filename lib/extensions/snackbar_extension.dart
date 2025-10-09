import 'package:flutter/material.dart';

extension SnackbarExtension on BuildContext {
  void showMessage(String message, {bool isSuccess = false}) {
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
      ),
    );
  }
}
