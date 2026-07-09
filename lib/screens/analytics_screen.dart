import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/study_session_model.dart';
import '../models/task_model.dart';

class AnalyticsScreen extends StatelessWidget {
  final List<TaskModel> tasks;
  final List<StudySessionModel> studySessions;
  final int totalFocusMinutes;

  const AnalyticsScreen({
    super.key,
    required this.tasks,
    required this.studySessions,
    required this.totalFocusMinutes,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF111827) : Colors.white;
    final mutedText = isDark ? const Color(0xFF94A3B8) : _StatsColors.muted;
    final primaryText = theme.colorScheme.onSurface;
    final int totalTasks = tasks.length;
    final int completedTasks = tasks.where((task) => task.isCompleted).length;
    final int pendingTasks = totalTasks - completedTasks;
    final int overdueTasks = tasks.where((task) {
      return !task.isCompleted && task.deadline.isBefore(DateTime.now());
    }).length;

    final double productivityPercent = totalTasks == 0
        ? 0
        : (completedTasks / totalTasks) * 100;
    final double productivityValue = totalTasks == 0
        ? 0
        : (completedTasks / totalTasks);

    final DateTime now = DateTime.now();
    final int todayTasks = tasks.where((task) {
      return task.deadline.year == now.year &&
          task.deadline.month == now.month &&
          task.deadline.day == now.day;
    }).length;

    final String focusDisplay = totalFocusMinutes >= 60
        ? '${(totalFocusMinutes / 60).toStringAsFixed(1)} h'
        : '$totalFocusMinutes min';

    final String focusSummaryText = totalFocusMinutes >= 60
        ? '${(totalFocusMinutes / 60).toStringAsFixed(1)} hours'
        : '$totalFocusMinutes minutes';

    final DateTime today = DateTime(now.year, now.month, now.day);
    final weekDays = List<DateTime>.generate(
      7,
      (index) => today.subtract(Duration(days: 6 - index)),
    );
    final weeklyFocusSeconds = weekDays.map((day) {
      return studySessions
          .where((session) {
            final completedAt = session.completedAt;
            return completedAt.year == day.year &&
                completedAt.month == day.month &&
                completedAt.day == day.day;
          })
          .fold<int>(0, (total, session) => total + session.focusSeconds);
    }).toList();
    final maxWeeklyFocus = weeklyFocusSeconds.fold<int>(
      0,
      (maxValue, value) => value > maxValue ? value : maxValue,
    );

    final Map<String, int> completedBySubject = {};
    for (final task in tasks.where((task) => task.isCompleted)) {
      final subject = task.subject.trim().isEmpty ? 'Unknown' : task.subject;
      completedBySubject[subject] = (completedBySubject[subject] ?? 0) + 1;
    }

    String bestSubject = 'N/A';
    int bestSubjectCount = 0;
    if (completedBySubject.isNotEmpty) {
      final bestEntry = completedBySubject.entries.reduce(
        (a, b) => a.value >= b.value ? a : b,
      );
      bestSubject = bestEntry.key;
      bestSubjectCount = bestEntry.value;
    }

    final Set<DateTime> completedDates = tasks
        .where((task) => task.isCompleted)
        .map(
          (task) => DateTime(
            task.deadline.year,
            task.deadline.month,
            task.deadline.day,
          ),
        )
        .toSet();

    int streakDays = 0;
    DateTime checkDay = DateTime(now.year, now.month, now.day);
    while (completedDates.contains(checkDay)) {
      streakDays++;
      checkDay = checkDay.subtract(const Duration(days: 1));
    }

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 450),
      tween: Tween<double>(begin: 0, end: 1),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 132),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 500),
              tween: Tween<double>(begin: 0.96, end: 1),
              curve: Curves.easeOut,
              builder: (context, value, child) {
                return Transform.scale(scale: value, child: child);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _StatsColors.ink,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: _StatsColors.coral,
                      blurRadius: 0,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    _StatsMark(),
                    SizedBox(height: 8),
                    Text(
                      'Study Stats',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Track task progress, focus time, and study momentum.',
                      style: TextStyle(
                        color: Color(0xFFDADADA),
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.2,
              children: [
                _AnimatedEntry(
                  delay: 0,
                  child: _CompactStatCard(
                    title: 'Total Tasks',
                    value: '$totalTasks',
                    icon: Icons.list_alt_rounded,
                    color: _StatsColors.blue,
                  ),
                ),
                _AnimatedEntry(
                  delay: 1,
                  child: _CompactStatCard(
                    title: 'Completed',
                    value: '$completedTasks',
                    icon: Icons.check_circle_rounded,
                    color: _StatsColors.teal,
                  ),
                ),
                _AnimatedEntry(
                  delay: 2,
                  child: _CompactStatCard(
                    title: 'Pending',
                    value: '$pendingTasks',
                    icon: Icons.pending_actions_rounded,
                    color: _StatsColors.yellow,
                  ),
                ),
                _AnimatedEntry(
                  delay: 3,
                  child: _CompactStatCard(
                    title: 'Focus Time',
                    value: focusDisplay,
                    icon: Icons.timer_rounded,
                    color: _StatsColors.coral,
                  ),
                ),
                _AnimatedEntry(
                  delay: 4,
                  child: _CompactStatCard(
                    title: 'Productivity',
                    value: '${productivityPercent.toStringAsFixed(0)}%',
                    icon: Icons.trending_up_rounded,
                    color: _StatsColors.teal,
                  ),
                ),
                _AnimatedEntry(
                  delay: 5,
                  child: _CompactStatCard(
                    title: 'Today',
                    value: '$todayTasks',
                    icon: Icons.today_rounded,
                    color: _StatsColors.blue,
                  ),
                ),
                _AnimatedEntry(
                  delay: 6,
                  child: _CompactStatCard(
                    title: 'Streak',
                    value: '$streakDays days',
                    icon: Icons.local_fire_department_rounded,
                    color: _StatsColors.coral,
                  ),
                ),
                _AnimatedEntry(
                  delay: 7,
                  child: _CompactStatCard(
                    title: 'Best Subject',
                    value: bestSubject,
                    icon: Icons.menu_book_rounded,
                    color: _StatsColors.yellow,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            _AnimatedEntry(
              delay: 8,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : _StatsColors.ink,
                    width: 1.4,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: _StatsColors.ink,
                      blurRadius: 0,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Completion Rate',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your completed tasks compared to all current tasks.',
                      style: TextStyle(color: mutedText, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: productivityValue,
                        minHeight: 10,
                        backgroundColor: isDark
                            ? const Color(0xFF334155)
                            : _StatsColors.soft,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          _StatsColors.teal,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${productivityPercent.toStringAsFixed(0)}% completion rate',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            _AnimatedEntry(
              delay: 9,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : _StatsColors.ink,
                    width: 1.4,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: _StatsColors.ink,
                      blurRadius: 0,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Focus This Week',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Time saved from completed focus sessions.',
                      style: TextStyle(color: mutedText, fontSize: 13),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 190,
                      child: maxWeeklyFocus == 0
                          ? Center(
                              child: Text(
                                'Complete a focus session to build your weekly chart',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: mutedText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          : BarChart(
                              BarChartData(
                                alignment: BarChartAlignment.spaceAround,
                                maxY: (maxWeeklyFocus * 1.25).toDouble(),
                                gridData: FlGridData(
                                  show: true,
                                  drawVerticalLine: false,
                                  getDrawingHorizontalLine: (value) {
                                    return FlLine(
                                      color: isDark
                                          ? const Color(0xFF334155)
                                          : _StatsColors.soft,
                                      strokeWidth: 1,
                                    );
                                  },
                                ),
                                borderData: FlBorderData(show: false),
                                titlesData: FlTitlesData(
                                  leftTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  topTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  rightTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (value, meta) {
                                        final index = value.toInt();
                                        if (index < 0 ||
                                            index >= weekDays.length) {
                                          return const SizedBox.shrink();
                                        }
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            top: 8,
                                          ),
                                          child: Text(
                                            _weekdayLabel(
                                              weekDays[index].weekday,
                                            ),
                                            style: TextStyle(
                                              color: mutedText,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                barGroups: List.generate(7, (index) {
                                  return BarChartGroupData(
                                    x: index,
                                    barRods: [
                                      BarChartRodData(
                                        toY: weeklyFocusSeconds[index]
                                            .toDouble(),
                                        width: 16,
                                        borderRadius: BorderRadius.circular(6),
                                        color: _StatsColors.coral,
                                        backDrawRodData:
                                            BackgroundBarChartRodData(
                                              show: true,
                                              toY: (maxWeeklyFocus * 1.25)
                                                  .toDouble(),
                                              color: isDark
                                                  ? const Color(0xFF1E293B)
                                                  : const Color(0xFFFFE8E4),
                                            ),
                                      ),
                                    ],
                                  );
                                }),
                                barTouchData: BarTouchData(
                                  touchTooltipData: BarTouchTooltipData(
                                    getTooltipItem:
                                        (group, groupIndex, rod, rodIndex) {
                                          return BarTooltipItem(
                                            _formatDurationLabel(
                                              weeklyFocusSeconds[group.x],
                                            ),
                                            const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          );
                                        },
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            _AnimatedEntry(
              delay: 10,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : _StatsColors.ink,
                    width: 1.4,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: _StatsColors.ink,
                      blurRadius: 0,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Task Overview',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'See how many tasks are completed versus pending.',
                      style: TextStyle(color: mutedText, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 240,
                      child: totalTasks == 0
                          ? Center(
                              child: Text(
                                'No task data available',
                                style: TextStyle(
                                  color: mutedText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          : TweenAnimationBuilder<double>(
                              duration: const Duration(milliseconds: 700),
                              tween: Tween<double>(begin: 0, end: 1),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, child) {
                                return PieChart(
                                  PieChartData(
                                    sectionsSpace: 4,
                                    centerSpaceRadius: 50,
                                    sections: [
                                      PieChartSectionData(
                                        value:
                                            completedTasks.toDouble() * value,
                                        title: completedTasks == 0
                                            ? ''
                                            : '$completedTasks',
                                        radius: 72,
                                        color: _StatsColors.teal,
                                        titleStyle: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                      PieChartSectionData(
                                        value: pendingTasks.toDouble() * value,
                                        title: pendingTasks == 0
                                            ? ''
                                            : '$pendingTasks',
                                        radius: 72,
                                        color: _StatsColors.yellow,
                                        titleStyle: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        _LegendItem(
                          color: _StatsColors.teal,
                          label: 'Completed',
                        ),
                        SizedBox(width: 20),
                        _LegendItem(
                          color: _StatsColors.yellow,
                          label: 'Pending',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            _AnimatedEntry(
              delay: 11,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : _StatsColors.ink,
                    width: 1.4,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: _StatsColors.ink,
                      blurRadius: 0,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick Summary',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SummaryTile(
                      icon: Icons.task_alt_rounded,
                      iconColor: _StatsColors.teal,
                      title: 'Completed Tasks',
                      subtitle: totalTasks == 0
                          ? 'No tasks yet. Add your first task to start tracking progress.'
                          : 'You have completed $completedTasks out of $totalTasks tasks.',
                    ),
                    const SizedBox(height: 10),
                    _SummaryTile(
                      icon: Icons.schedule_rounded,
                      iconColor: _StatsColors.coral,
                      title: 'Focus Time',
                      subtitle: totalFocusMinutes == 0
                          ? 'No focus session completed yet.'
                          : 'You have focused for $focusSummaryText.',
                    ),
                    const SizedBox(height: 10),
                    _SummaryTile(
                      icon: Icons.flag_rounded,
                      iconColor: _StatsColors.yellow,
                      title: 'Pending Work',
                      subtitle: pendingTasks == 0
                          ? 'Great job! No pending tasks right now.'
                          : 'You still have $pendingTasks task(s) remaining.',
                    ),
                    const SizedBox(height: 10),
                    _SummaryTile(
                      icon: Icons.local_fire_department_rounded,
                      iconColor: _StatsColors.coral,
                      title: 'Study Streak',
                      subtitle: streakDays == 0
                          ? 'Complete tasks today to start your streak.'
                          : 'You are on a $streakDays day study streak.',
                    ),
                    const SizedBox(height: 10),
                    _SummaryTile(
                      icon: Icons.auto_stories_rounded,
                      iconColor: _StatsColors.blue,
                      title: 'Best Subject',
                      subtitle: bestSubject == 'N/A'
                          ? 'Complete tasks to discover your strongest subject.'
                          : '$bestSubject leads with $bestSubjectCount completed task(s).',
                    ),
                    const SizedBox(height: 10),
                    _SummaryTile(
                      icon: Icons.warning_amber_rounded,
                      iconColor: _StatsColors.coral,
                      title: 'Overdue Tasks',
                      subtitle: overdueTasks == 0
                          ? 'Nice work. You have no overdue tasks right now.'
                          : 'You currently have $overdueTasks overdue task(s).',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _weekdayLabel(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Mon';
      case DateTime.tuesday:
        return 'Tue';
      case DateTime.wednesday:
        return 'Wed';
      case DateTime.thursday:
        return 'Thu';
      case DateTime.friday:
        return 'Fri';
      case DateTime.saturday:
        return 'Sat';
      case DateTime.sunday:
        return 'Sun';
      default:
        return '';
    }
  }

  String _formatDurationLabel(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainingSeconds = seconds % 60;
    final parts = <String>[];

    if (hours > 0) {
      parts.add(hours == 1 ? '1 hr' : '$hours hr');
    }
    if (minutes > 0) {
      parts.add(minutes == 1 ? '1 min' : '$minutes min');
    }
    if (remainingSeconds > 0 || parts.isEmpty) {
      parts.add(remainingSeconds == 1 ? '1 sec' : '$remainingSeconds sec');
    }

    return parts.join(' ');
  }
}

class _AnimatedEntry extends StatelessWidget {
  final Widget child;
  final int delay;

  const _AnimatedEntry({required this.child, required this.delay});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 260 + (delay * 70)),
      tween: Tween<double>(begin: 0, end: 1),
      curve: Curves.easeOut,
      builder: (context, value, animatedChild) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: animatedChild,
          ),
        );
      },
      child: child,
    );
  }
}

class _CompactStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _CompactStatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF111827) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : _StatsColors.ink,
          width: 1.3,
        ),
        boxShadow: const [
          BoxShadow(
            color: _StatsColors.ink,
            blurRadius: 0,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark ? const Color(0xFF334155) : _StatsColors.ink,
                width: 1.1,
              ),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  style: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                    height: 1.12,
                  ),
                ),
              ],
            ),
          ),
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
    final theme = Theme.of(context);
    return Row(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 12,
          width: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _SummaryTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : _StatsColors.soft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : _StatsColors.ink,
          width: 1.1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsMark extends StatelessWidget {
  const _StatsMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: _StatsColors.yellow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(
        Icons.insights_rounded,
        color: _StatsColors.ink,
        size: 22,
      ),
    );
  }
}

class _StatsColors {
  static const soft = Color(0xFFF1F1F1);
  static const ink = Color(0xFF050505);
  static const muted = Color(0xFF777777);
  static const coral = Color(0xFFFF654F);
  static const yellow = Color(0xFFFFC34B);
  static const teal = Color(0xFF47B8AC);
  static const blue = Color(0xFF4B7FEE);
}
