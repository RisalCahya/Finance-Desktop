import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_layout_tokens.dart';

class JournalCalendar extends StatelessWidget {
  final DateTime month;
  final DateTime? selectedDate;
  final Map<DateTime, int> counts;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<int> onMonthChanged;

  const JournalCalendar({
    super.key,
    required this.month,
    required this.selectedDate,
    required this.counts,
    required this.onDateSelected,
    required this.onMonthChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final firstDay = DateTime(month.year, month.month);
    final dayCount = DateTime(month.year, month.month + 1, 0).day;
    final leadingCells = firstDay.weekday % 7;
    final cells = leadingCells + dayCount;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.cardRadius,
        border: Border.all(color: colors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Bulan sebelumnya',
                onPressed: () => onMonthChanged(-1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  _monthLabel(firstDay),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Bulan berikutnya',
                onPressed: () => onMonthChanged(1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              _Weekday('MIN'),
              _Weekday('SEN'),
              _Weekday('SEL'),
              _Weekday('RAB'),
              _Weekday('KAM'),
              _Weekday('JUM'),
              _Weekday('SAB'),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final cellHeight = constraints.maxWidth < 420 ? 40.0 : 48.0;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemCount: cells,
                itemBuilder: (context, index) {
                  if (index < leadingCells) {
                    return const SizedBox();
                  }
                  final date = DateTime(
                    month.year,
                    month.month,
                    index - leadingCells + 1,
                  );
                  final count = counts[date] ?? 0;
                  final selected =
                      selectedDate != null &&
                      _dateOnly(selectedDate!) == _dateOnly(date);
                  return SizedBox(
                    height: cellHeight,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => onDateSelected(date),
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected
                                ? colors.primary
                                : count > 0
                                ? colors.primary.withValues(alpha: 0.1)
                                : null,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${date.day}',
                                style: TextStyle(
                                  color: selected
                                      ? colors.onPrimary
                                      : null,
                                  fontWeight: count > 0 || selected
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                              if (count > 0)
                                Container(
                                  width: 4,
                                  height: 4,
                                  margin: const EdgeInsets.only(top: 3),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? colors.onPrimary
                                        : colors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Weekday extends StatelessWidget {
  final String label;

  const _Weekday(this.label);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Expanded(
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: colors.secondaryText,
          fontSize: 10,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String _monthLabel(DateTime date) {
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  return '${months[date.month - 1]} ${date.year}';
}
