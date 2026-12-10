import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/session_model.dart';

class SessionCalendarWidget extends StatelessWidget {
  const SessionCalendarWidget({
    super.key,
    required this.displayedMonth,
    required this.selectedDate,
    required this.sessions,
    required this.onSelectDate,
    required this.onPreviousMonth,
    required this.onNextMonth,
    this.availabilityFilter,
    this.disablePastDates = false,
  });

  final DateTime displayedMonth;
  final DateTime selectedDate;
  final List<SessionModel> sessions;
  final ValueChanged<DateTime> onSelectDate;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final String? availabilityFilter;
  final bool disablePastDates;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstOfMonth = DateTime(displayedMonth.year, displayedMonth.month, 1);
    final daysInMonth = DateTime(
      displayedMonth.year,
      displayedMonth.month + 1,
      0,
    ).day;
    final leadingEmpty = firstOfMonth.weekday % 7; // Sunday = 0
    final totalCells = leadingEmpty + daysInMonth;
    final rowCount = (totalCells / 7).ceil();

    final sessionStatusByDay = <int, String>{};
    for (final s in sessions) {
      if (s.startTime.year == displayedMonth.year &&
          s.startTime.month == displayedMonth.month &&
          !s.isCancelled) {
        final existing = sessionStatusByDay[s.startTime.day];
        if (existing != SessionStatus.scheduled) {
          sessionStatusByDay[s.startTime.day] = s.status;
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppDecorations.card(radius: 20, withShadow: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous Month',
                onPressed: onPreviousMonth,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.softIvory,
                ),
                icon: const Icon(
                  Icons.chevron_left_rounded,
                  color: AppColors.royalPlum,
                ),
              ),
              Expanded(
                child: Text(
                  _monthYearLabel(displayedMonth),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.darkPlum,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next Month',
                onPressed: onNextMonth,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.softIvory,
                ),
                icon: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.royalPlum,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              _WeekdayLabel('Sun'),
              _WeekdayLabel('Mon'),
              _WeekdayLabel('Tue'),
              _WeekdayLabel('Wed'),
              _WeekdayLabel('Thu'),
              _WeekdayLabel('Fri'),
              _WeekdayLabel('Sat'),
            ],
          ),
          const SizedBox(height: 6),
          Column(
            children: List.generate(rowCount, (row) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: List.generate(7, (col) {
                    final cellIndex = row * 7 + col;
                    final dayNumber = cellIndex - leadingEmpty + 1;
                    if (dayNumber < 1 || dayNumber > daysInMonth) {
                      return const Expanded(child: SizedBox(height: 40));
                    }

                    final date = DateTime(
                      displayedMonth.year,
                      displayedMonth.month,
                      dayNumber,
                    );
                    final isSelected = _isSameDay(date, selectedDate);
                    final isToday = _isSameDay(date, today);
                    final isPast = date.isBefore(today);
                    final isAvailable = availabilityFilter != null &&
                        SessionAvailabilityHelper.isDateAvailable(
                          date,
                          availability: availabilityFilter!,
                          now: now,
                        );
                    final dayStatus = sessionStatusByDay[dayNumber];
                    final isDisabled = disablePastDates && isPast;

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: InkWell(
                          onTap: isDisabled ? null : () => onSelectDate(date),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            height: 40,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.royalPlum
                                  : isAvailable && !isPast
                                      ? AppColors.paleLavender.withValues(
                                          alpha: 0.45,
                                        )
                                      : AppColors.pureWhite,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.royalPlum
                                    : isToday
                                        ? AppColors.champagneGold
                                        : isAvailable && !isPast
                                            ? AppColors.dustyLavender
                                                .withValues(alpha: 0.45)
                                            : AppColors.warmBeige
                                                .withValues(alpha: 0.5),
                                width: isToday && !isSelected ? 1.6 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$dayNumber',
                                  style: TextStyle(
                                    color: isSelected
                                        ? AppColors.pureWhite
                                        : isDisabled || isPast
                                            ? AppColors.mutedGrey
                                            : AppColors.darkPlum,
                                    fontSize: 13,
                                    fontWeight: isSelected || isToday
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                ),
                                if (dayStatus != null) ...[
                                  const SizedBox(height: 2),
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.champagneGold
                                          : dayStatus == SessionStatus.completed
                                              ? AppColors.sageGreen
                                              : AppColors.terracotta,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              if (availabilityFilter != null)
                const _LegendItem(
                  color: AppColors.paleLavender,
                  label: 'Available',
                ),
              const _LegendItem(
                color: AppColors.royalPlum,
                label: 'Selected',
              ),
              const _LegendItem(
                color: AppColors.terracotta,
                label: 'Scheduled',
              ),
              const _LegendItem(
                color: AppColors.sageGreen,
                label: 'Completed',
              ),
            ],
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _monthYearLabel(DateTime dt) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[dt.month - 1]} ${dt.year}';
  }
}

class _WeekdayLabel extends StatelessWidget {
  const _WeekdayLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: AppColors.mutedGrey,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.warmBeige),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.mutedGrey,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
