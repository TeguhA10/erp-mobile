import 'package:flutter/material.dart';
import '../constants/colors.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color textColor;
    String label = status;

    switch (status.toLowerCase()) {
      // PO Statuses
      case 'draft':
        bgColor = AppColors.slate100;
        textColor = AppColors.slate700;
        label = 'Draft';
        break;
      case 'submitted':
        bgColor = AppColors.primaryLight;
        textColor = AppColors.primary;
        label = 'Submitted';
        break;
      case 'approved':
        bgColor = const Color(0xFFD1FAE5); // Emerald 100
        textColor = const Color(0xFF065F46); // Emerald 800
        label = 'Approved';
        break;
      case 'rejected':
        bgColor = AppColors.roseLight;
        textColor = AppColors.rose;
        label = 'Rejected';
        break;
      case 'received':
        bgColor = AppColors.tealLight;
        textColor = AppColors.tealDark;
        label = 'Received';
        break;
      case 'cancelled':
        bgColor = AppColors.slate200;
        textColor = AppColors.slate500;
        label = 'Cancelled';
        break;
      
      // Employee / User Statuses
      case 'aktif':
      case 'active':
        bgColor = const Color(0xFFD1FAE5);
        textColor = const Color(0xFF065F46);
        label = 'Aktif';
        break;
      case 'nonaktif':
      case 'inactive':
        bgColor = AppColors.roseLight;
        textColor = AppColors.rose;
        label = 'Nonaktif';
        break;

      default:
        bgColor = AppColors.slate100;
        textColor = AppColors.slate800;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: textColor.withOpacity(0.12),
          width: 1.5,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
