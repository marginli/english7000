import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/daily_record.dart';
import '../providers/calendar_provider.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(calendarProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('學習日曆')),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Simple custom calendar
            _SimpleCalendar(
              focusedDay: _focusedDay,
              selectedDay: _selectedDay,
              records: records,
              onDaySelected: (day) {
                setState(() {
                  _selectedDay = day;
                });
                final dateStr = _dateStr(day);
                final record = records[dateStr];
                _showDayDetails(context, day, record);
              },
              onMonthChanged: (month) {
                setState(() => _focusedDay = month);
              },
            ),
            const SizedBox(height: 8),
            // Legend
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _LegendItem(color: Colors.blue.shade100, label: '少量學習'),
                  const SizedBox(width: 16),
                  _LegendItem(color: Colors.blue.shade400, label: '中量學習'),
                  const SizedBox(width: 16),
                  _LegendItem(color: Colors.blue.shade700, label: '大量學習'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Monthly summary
            _MonthlySummary(
              focusedDay: _focusedDay,
              records: records,
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  void _showDayDetails(
      BuildContext context, DateTime day, DailyRecord? record) {
    final dateStr = _dateStr(day);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$dateStr 學習記錄',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            if (record == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: Text('這天沒有學習記錄')),
              )
            else ...[
              _DetailRow(
                icon: Icons.book,
                label: '學習單字',
                value: '${record.wordsStudied} 個',
              ),
              _DetailRow(
                icon: Icons.quiz,
                label: '測驗次數',
                value: '${record.quizzesTaken} 次',
              ),
              if (record.totalQuizCount > 0) ...[
                _DetailRow(
                  icon: Icons.check_circle,
                  label: '答題正確率',
                  value:
                      '${record.correctCount}/${record.totalQuizCount} (${record.accuracy}%)',
                ),
              ],
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  String _dateStr(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DetailRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const Spacer(),
          Text(value,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration:
              BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

// ── Simple custom calendar (no external package) ───────────────────────────────
class _SimpleCalendar extends StatelessWidget {
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final Map<String, DailyRecord> records;
  final void Function(DateTime) onDaySelected;
  final void Function(DateTime) onMonthChanged;

  const _SimpleCalendar({
    required this.focusedDay,
    required this.selectedDay,
    required this.records,
    required this.onDaySelected,
    required this.onMonthChanged,
  });

  String _dateStr(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Color _dayColor(int wordsStudied) {
    if (wordsStudied == 0) return Colors.transparent;
    if (wordsStudied < 5) return Colors.blue.shade100;
    if (wordsStudied < 15) return Colors.blue.shade400;
    return Colors.blue.shade700;
  }

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(focusedDay.year, focusedDay.month, 1);
    final lastDay = DateTime(focusedDay.year, focusedDay.month + 1, 0);
    final startOffset = firstDay.weekday % 7; // 0 = Sunday

    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            // Month header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => onMonthChanged(
                    DateTime(focusedDay.year, focusedDay.month - 1),
                  ),
                ),
                Text(
                  '${focusedDay.year} 年 ${focusedDay.month} 月',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => onMonthChanged(
                    DateTime(focusedDay.year, focusedDay.month + 1),
                  ),
                ),
              ],
            ),
            // Weekday headers
            const Row(
              children: [
                _WeekLabel('日'),
                _WeekLabel('一'),
                _WeekLabel('二'),
                _WeekLabel('三'),
                _WeekLabel('四'),
                _WeekLabel('五'),
                _WeekLabel('六'),
              ],
            ),
            // Days grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: startOffset + lastDay.day,
              itemBuilder: (context, i) {
                if (i < startOffset) return const SizedBox.shrink();
                final day = i - startOffset + 1;
                final date = DateTime(focusedDay.year, focusedDay.month, day);
                final dateStr = _dateStr(date);
                final record = records[dateStr];
                final wordsStudied = record?.wordsStudied ?? 0;
                final bgColor = _dayColor(wordsStudied);
                final isSelected = selectedDay != null &&
                    _dateStr(selectedDay!) == dateStr;
                final isToday = _dateStr(DateTime.now()) == dateStr;

                return GestureDetector(
                  onTap: () => onDaySelected(date),
                  child: Container(
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(6),
                      border: isSelected
                          ? Border.all(
                              color: Theme.of(context).colorScheme.primary,
                              width: 2)
                          : isToday
                              ? Border.all(color: Colors.orange, width: 2)
                              : null,
                    ),
                    child: Center(
                      child: Text(
                        '$day',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isToday ? FontWeight.bold : null,
                          color: wordsStudied >= 15
                              ? Colors.white
                              : isToday
                                  ? Colors.orange
                                  : null,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekLabel extends StatelessWidget {
  final String label;
  const _WeekLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey)),
      ),
    );
  }
}

class _MonthlySummary extends StatelessWidget {
  final DateTime focusedDay;
  final Map<String, DailyRecord> records;

  const _MonthlySummary({required this.focusedDay, required this.records});

  @override
  Widget build(BuildContext context) {
    // Filter records for the focused month
    final monthRecords = records.entries.where((e) {
      try {
        final d = DateTime.parse(e.key);
        return d.year == focusedDay.year && d.month == focusedDay.month;
      } catch (_) {
        return false;
      }
    }).toList();

    int totalWords = 0;
    int totalQuizzes = 0;
    int activeDays = 0;
    for (final e in monthRecords) {
      totalWords += e.value.wordsStudied;
      totalQuizzes += e.value.quizzesTaken;
      if (e.value.wordsStudied > 0 || e.value.quizzesTaken > 0) activeDays++;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${focusedDay.month} 月學習摘要',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _SummaryItem(
                      value: '$activeDays', label: '學習天數', color: Colors.blue),
                  _SummaryItem(
                      value: '$totalWords', label: '學習單字', color: Colors.green),
                  _SummaryItem(
                      value: '$totalQuizzes',
                      label: '測驗次數',
                      color: Colors.orange),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const _SummaryItem(
      {required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: color, fontWeight: FontWeight.bold)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
