import 'package:flutter/material.dart';
import 'admin_screen.dart';

/// Backward-compatible alias delegating to the rebuilt Enterprise SaaS [AdminScreen].
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AdminScreen();
  }
}
