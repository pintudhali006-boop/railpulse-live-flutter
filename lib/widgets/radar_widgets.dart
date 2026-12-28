import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/railway_models.dart';
import '../theme/radar_theme.dart';

class DelayBadge extends StatelessWidget {
  const DelayBadge({super.key, required this.delayMinutes, this.compact = false});

  final int delayMinutes;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = RadarColors.forDelay(delayMinutes);
    final label = delayMinutes <= 0
        ? 'ON TIME'
        : delayMinutes < 60
            ? '+${delayMinutes}m'
            : '+${delayMinutes ~/ 60}h ${delayMinutes % 60}m';

    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 10, vertical: compact ? 2.5 : 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class TrainCategoryChip extends StatelessWidget {
  const TrainCategoryChip({super.key, required this.category});

  final TrainCategory category;

  @override
  Widget build(BuildContext context) {
    final color = switch (category) {
      TrainCategory.vandeBharat => RadarColors.vandeBharat,
      TrainCategory.rajdhani => const Color(0xFFF472B6),
      TrainCategory.shatabdi => const Color(0xFFA78BFA),
      TrainCategory.duronto => const Color(0xFF34D399),
      TrainCategory.express => const Color(0xFF60A5FA),
      TrainCategory.mail => const Color(0xFFFBBF24),
      TrainCategory.suburban => const Color(0xFF22C55E),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        category.shortCode,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class CoachStrip extends StatelessWidget {
  const CoachStrip({super.key, required this.coaches});

  final List<Coach> coaches;

  Color _coachColor(String type) {
    return switch (type) {
      'LOCO' => const Color(0xFFEF4444),
      'EXEC' => const Color(0xFF0EA5E9),
      '1A' => const Color(0xFFEC4899),
      '2A' => const Color(0xFF8B5CF6),
      '3A' => const Color(0xFF3B82F6),
      'CC' => const Color(0xFF06B6D4),
      'SL' => const Color(0xFF10B981),
      'PC' => const Color(0xFFF59E0B),
      'EOG' => const Color(0xFF475569),
      _ => const Color(0xFF64748B),
    };
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: coaches.length,
        separatorBuilder: (_, _) => const SizedBox(width: 5),
        itemBuilder: (context, index) {
          final coach = coaches[index];
          final color = _coachColor(coach.type);
          final isLoco = coach.type == 'LOCO';
          return Container(
            width: isLoco ? 54 : 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.horizontal(
                left: Radius.circular(isLoco ? 12 : 6),
                right: const Radius.circular(6),
              ),
              border: Border.all(color: color.withValues(alpha: 0.65)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  coach.code,
                  style: const TextStyle(
                    color: RadarColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  coach.type,
                  style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class TrainRadarMarker extends StatelessWidget {
  const TrainRadarMarker({
    super.key,
    required this.train,
    required this.isSelected,
    required this.isSharing,
    required this.onTap,
  });

  final LiveTrain train;
  final bool isSelected;
  final bool isSharing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSharing ? RadarColors.primary : RadarColors.forDelay(train.delayMinutes);
    final size = isSelected ? 34.0 : 26.0;

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Radar glow ring
          Container(
            width: size + (isSelected ? 14 : 8),
            height: size + (isSelected ? 14 : 8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: isSelected ? 0.28 : 0.16),
              border: isSelected ? Border.all(color: color, width: 1.5) : null,
            ),
          ),
          // Directional arrow badge
          Transform.rotate(
            angle: train.bearingDegrees * math.pi / 180.0,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: RadarColors.bg,
                shape: BoxShape.circle,
                border: Border.all(color: color, width: isSelected ? 2.4 : 1.8),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.45),
                    blurRadius: isSelected ? 12 : 6,
                  ),
                ],
              ),
              child: Icon(
                Icons.navigation_rounded,
                color: color,
                size: isSelected ? 17 : 13,
              ),
            ),
          ),
          if (isSelected)
            Positioned(
              top: -20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: RadarColors.bg.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: color.withValues(alpha: 0.7)),
                ),
                child: Text(
                  train.template.number,
                  style: const TextStyle(
                    color: RadarColors.textPrimary,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class StatPill extends StatelessWidget {
  const StatPill({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.color = RadarColors.primary,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: RadarColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: RadarColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: const TextStyle(color: RadarColors.textSecondary, fontSize: 10)),
              Text(
                value,
                style: const TextStyle(
                  color: RadarColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
