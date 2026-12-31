import 'package:flutter/material.dart';

Color diagnosticCategoryColor(String category) {
  switch (category) {
    case 'rest':
      return Colors.blueAccent;
    case 'database':
      return Colors.deepPurpleAccent;
    case 'migration':
      return Colors.amber;
    case 'sync':
      return Colors.tealAccent;
    case 'cache':
      return Colors.orangeAccent;
    case 'realtime':
      return Colors.indigoAccent;
    case 'state':
      return Colors.cyanAccent;
    case 'identity':
      return Colors.greenAccent;
    case 'security':
      return Colors.redAccent;
    case 'contracts':
      return Colors.pinkAccent;
    case 'operations':
      return Colors.lightBlueAccent;
    default:
      return Colors.blueGrey;
  }
}

IconData diagnosticCategoryIcon(String category) {
  switch (category) {
    case 'rest':
      return Icons.http;
    case 'database':
      return Icons.storage_outlined;
    case 'migration':
      return Icons.swap_horiz;
    case 'sync':
      return Icons.sync;
    case 'cache':
      return Icons.cached;
    case 'realtime':
      return Icons.wifi_tethering;
    case 'state':
      return Icons.account_tree_outlined;
    case 'identity':
      return Icons.badge_outlined;
    case 'security':
      return Icons.shield_outlined;
    case 'contracts':
      return Icons.rule_folder_outlined;
    case 'operations':
      return Icons.monitor_heart_outlined;
    default:
      return Icons.monitor_heart_outlined;
  }
}
