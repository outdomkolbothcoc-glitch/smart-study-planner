import 'package:flutter/material.dart';
import '../models/task_model.dart';
import 'add_task_screen.dart';

enum TaskFilter { all, pending, completed, overdue }

enum TaskSort { deadline, priority, az }

class TaskListScreen extends StatefulWidget {
  final List<TaskModel> tasks;
  final String userId;
  final Function(TaskModel) onAddTask;
  final Function(TaskModel) onUpdateTask;
  final Function(TaskModel) onToggleTaskStatus;
  final Function(String) onDeleteTask;
  final Function(String title, String message) onNotify;
  final bool Function(TaskModel task) shouldNotifyOverdueTask;

  const TaskListScreen({
    super.key,
    required this.tasks,
    required this.userId,
    required this.onAddTask,
    required this.onUpdateTask,
    required this.onToggleTaskStatus,
    required this.onDeleteTask,
    required this.onNotify,
    required this.shouldNotifyOverdueTask,
  });

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  TaskFilter selectedFilter = TaskFilter.all;
  TaskSort selectedSort = TaskSort.deadline;
  String searchQuery = '';

  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant TaskListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      for (final task in widget.tasks) {
        if (widget.shouldNotifyOverdueTask(task)) {
          widget.onNotify('Task Overdue', '${task.title} is overdue.');
        }
      }
    });
  }

  Future<void> _goToAddTaskScreen(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddTaskScreen(userId: widget.userId)),
    );

    if (result != null && result is TaskModel) {
      widget.onAddTask(result);
      widget.onNotify('Task Added', '${result.title} was added successfully.');
    }
  }

  Future<void> _goToEditTaskScreen(BuildContext context, TaskModel task) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AddTaskScreen(userId: widget.userId, existingTask: task),
      ),
    );

    if (result != null && result is TaskModel) {
      widget.onUpdateTask(result);
      widget.onNotify('Task Updated', '${result.title} was updated.');
    }
  }

  Future<void> _toggleTask(TaskModel task) async {
    widget.onToggleTaskStatus(task);

    widget.onNotify(
      task.isCompleted ? 'Task Reopened' : 'Task Completed',
      task.isCompleted
          ? '${task.title} was marked as pending.'
          : '${task.title} was marked as completed.',
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          task.isCompleted
              ? 'Task marked as pending'
              : 'Task marked as completed',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  bool _isOverdue(TaskModel task) {
    return task.deadline.isBefore(DateTime.now());
  }

  bool _isActiveOverdue(TaskModel task) {
    return _isOverdue(task) && !task.isCompleted;
  }

  Color _priorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return const Color(0xFFEF4444);
      case 'medium':
        return const Color(0xFFF59E0B);
      case 'low':
        return const Color(0xFF10B981);
      default:
        return const Color(0xFF6B7280);
    }
  }

  int _priorityRank(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return 3;
      case 'medium':
        return 2;
      case 'low':
        return 1;
      default:
        return 0;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  List<TaskModel> _filteredAndSortedTasks() {
    List<TaskModel> result = [...widget.tasks];
    final normalizedQuery = searchQuery.trim().toLowerCase();

    if (normalizedQuery.isNotEmpty) {
      result = result.where((task) {
        return task.title.toLowerCase().contains(normalizedQuery) ||
            task.subject.toLowerCase().contains(normalizedQuery) ||
            task.description.toLowerCase().contains(normalizedQuery) ||
            task.priority.toLowerCase().contains(normalizedQuery);
      }).toList();
    }

    switch (selectedFilter) {
      case TaskFilter.all:
        break;
      case TaskFilter.pending:
        result = result.where((task) => !task.isCompleted).toList();
        break;
      case TaskFilter.completed:
        result = result.where((task) => task.isCompleted).toList();
        break;
      case TaskFilter.overdue:
        result = result.where(_isOverdue).toList();
        break;
    }

    switch (selectedSort) {
      case TaskSort.deadline:
        result.sort((a, b) => a.deadline.compareTo(b.deadline));
        break;
      case TaskSort.priority:
        result.sort(
          (a, b) =>
              _priorityRank(b.priority).compareTo(_priorityRank(a.priority)),
        );
        break;
      case TaskSort.az:
        result.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
        break;
    }

    return result;
  }

  String _sortLabel(TaskSort sort) {
    switch (sort) {
      case TaskSort.deadline:
        return 'Deadline';
      case TaskSort.priority:
        return 'Priority';
      case TaskSort.az:
        return 'A-Z';
    }
  }

  Widget _swipeLeftBackground() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444),
        borderRadius: BorderRadius.circular(22),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.delete_outline_rounded, color: Colors.white, size: 28),
          SizedBox(height: 4),
          Text(
            'Delete',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _swipeRightBackground(TaskModel task) {
    final isCompleted = task.isCompleted;
    return Container(
      decoration: BoxDecoration(
        color: isCompleted ? const Color(0xFFF59E0B) : const Color(0xFF10B981),
        borderRadius: BorderRadius.circular(22),
      ),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isCompleted ? Icons.undo_rounded : Icons.check_circle_outline,
            color: Colors.white,
            size: 28,
          ),
          const SizedBox(height: 4),
          Text(
            isCompleted ? 'Undo' : 'Complete',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Future<bool?> _handleDismiss(
    BuildContext context,
    DismissDirection direction,
    TaskModel task,
  ) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    if (direction == DismissDirection.startToEnd) {
      await _toggleTask(task);
      return false;
    }

    if (direction == DismissDirection.endToStart) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('Delete Task'),
            content: const Text('Are you sure you want to delete this task?'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context, false);
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444),
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.pop(context, true);
                },
                child: const Text('Delete'),
              ),
            ],
          );
        },
      );

      if (confirm == true) {
        widget.onDeleteTask(task.id);

        widget.onNotify('Task Deleted', '${task.title} was deleted.');

        scaffoldMessenger.hideCurrentSnackBar();
        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Text('Task deleted'),
            duration: Duration(seconds: 2),
          ),
        );

        return true;
      }

      return false;
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF111827) : Colors.white;
    final surfaceColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFE9D5FF);
    final mutedText = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF6B7280);
    final titleText = theme.colorScheme.onSurface;
    final displayTasks = _filteredAndSortedTasks();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            children: [
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _TopChip(
                      label: 'All',
                      selected: selectedFilter == TaskFilter.all,
                      onTap: () {
                        setState(() {
                          selectedFilter = TaskFilter.all;
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _TopChip(
                      label: 'Pending',
                      selected: selectedFilter == TaskFilter.pending,
                      onTap: () {
                        setState(() {
                          selectedFilter = TaskFilter.pending;
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _TopChip(
                      label: 'Completed',
                      selected: selectedFilter == TaskFilter.completed,
                      onTap: () {
                        setState(() {
                          selectedFilter = TaskFilter.completed;
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _TopChip(
                      label: 'Overdue',
                      selected: selectedFilter == TaskFilter.overdue,
                      onTap: () {
                        setState(() {
                          selectedFilter = TaskFilter.overdue;
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                  boxShadow: isDark
                      ? null
                      : const [
                          BoxShadow(
                            color: Color(0x12000000),
                            blurRadius: 12,
                            offset: Offset(0, 5),
                          ),
                        ],
                ),
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(color: titleText),
                  onChanged: (value) {
                    setState(() {
                      searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search tasks, subjects, notes...',
                    hintStyle: TextStyle(color: mutedText),
                    prefixIcon: Icon(Icons.search_rounded, color: mutedText),
                    suffixIcon: searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                searchQuery = '';
                              });
                            },
                            icon: Icon(Icons.close_rounded, color: mutedText),
                          ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                        boxShadow: isDark
                            ? null
                            : const [
                                BoxShadow(
                                  color: Color(0x12000000),
                                  blurRadius: 12,
                                  offset: Offset(0, 5),
                                ),
                              ],
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<TaskSort>(
                          value: selectedSort,
                          isDense: true,
                          dropdownColor: cardColor,
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: mutedText,
                          ),
                          style: TextStyle(color: titleText, fontSize: 14),
                          borderRadius: BorderRadius.circular(16),
                          items: TaskSort.values.map((sort) {
                            return DropdownMenuItem<TaskSort>(
                              value: sort,
                              child: Text('Sort: ${_sortLabel(sort)}'),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              selectedSort = value;
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: () => _goToAddTaskScreen(context),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text(
                      'Add',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(86, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) {
              final slideAnimation = Tween<Offset>(
                begin: const Offset(0.02, 0),
                end: Offset.zero,
              ).animate(animation);

              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slideAnimation, child: child),
              );
            },
            child: displayTasks.isEmpty
                ? Center(
                    key: const ValueKey('empty_state'),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 300),
                      opacity: 1,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.assignment_outlined,
                            size: 72,
                            color: mutedText,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            searchQuery.trim().isEmpty
                                ? 'No tasks found'
                                : 'No matching tasks',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: titleText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            searchQuery.trim().isEmpty
                                ? 'Try another filter or add a new task.'
                                : 'Try a different search or clear the field.',
                            style: TextStyle(fontSize: 14, color: mutedText),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    key: ValueKey(
                      '${selectedFilter.name}-${selectedSort.name}-$searchQuery-${displayTasks.length}',
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    itemCount: displayTasks.length,
                    itemBuilder: (context, index) {
                      final task = displayTasks[index];
                      final priorityColor = _priorityColor(task.priority);
                      final isOverdue = _isOverdue(task);
                      final isActiveOverdue = _isActiveOverdue(task);

                      return TweenAnimationBuilder<double>(
                        key: ValueKey('task_${task.id}_${task.isCompleted}'),
                        duration: Duration(milliseconds: 220 + (index * 40)),
                        tween: Tween<double>(begin: 0, end: 1),
                        curve: Curves.easeOut,
                        builder: (context, value, child) {
                          return Opacity(
                            opacity: value,
                            child: Transform.translate(
                              offset: Offset(0, 18 * (1 - value)),
                              child: child,
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Dismissible(
                            key: ValueKey(task.id),
                            background: _swipeRightBackground(task),
                            secondaryBackground: _swipeLeftBackground(),
                            confirmDismiss: (direction) =>
                                _handleDismiss(context, direction, task),
                            child: Container(
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(18),
                                border: isActiveOverdue
                                    ? Border.all(
                                        color: const Color(0xFFEF4444),
                                        width: 1.3,
                                      )
                                    : null,
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x14000000),
                                    blurRadius: 12,
                                    offset: Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => _goToEditTaskScreen(context, task),
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      GestureDetector(
                                        onTap: () => _toggleTask(task),
                                        child: AnimatedScale(
                                          scale: task.isCompleted ? 1.0 : 0.92,
                                          duration: const Duration(
                                            milliseconds: 180,
                                          ),
                                          curve: Curves.easeOutBack,
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 180,
                                            ),
                                            margin: const EdgeInsets.only(
                                              top: 2,
                                            ),
                                            height: 22,
                                            width: 22,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: task.isCompleted
                                                  ? const Color(0xFF7C3AED)
                                                  : Colors.transparent,
                                              border: Border.all(
                                                color: task.isCompleted
                                                    ? const Color(0xFF7C3AED)
                                                    : (isDark
                                                          ? const Color(
                                                              0xFF64748B,
                                                            )
                                                          : const Color(
                                                              0xFFD1D5DB,
                                                            )),
                                                width: 2,
                                              ),
                                            ),
                                            child: AnimatedSwitcher(
                                              duration: const Duration(
                                                milliseconds: 150,
                                              ),
                                              transitionBuilder:
                                                  (child, animation) {
                                                    return ScaleTransition(
                                                      scale: animation,
                                                      child: FadeTransition(
                                                        opacity: animation,
                                                        child: child,
                                                      ),
                                                    );
                                                  },
                                              child: task.isCompleted
                                                  ? const Icon(
                                                      Icons.check,
                                                      key: ValueKey('done'),
                                                      size: 14,
                                                      color: Colors.white,
                                                    )
                                                  : const SizedBox(
                                                      key: ValueKey('not_done'),
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            AnimatedDefaultTextStyle(
                                              duration: const Duration(
                                                milliseconds: 180,
                                              ),
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                                color: titleText,
                                                decoration: task.isCompleted
                                                    ? TextDecoration.lineThrough
                                                    : TextDecoration.none,
                                              ),
                                              child: Text(task.title),
                                            ),
                                            const SizedBox(height: 2),
                                            if (task.description
                                                .trim()
                                                .isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 2,
                                                ),
                                                child: Text(
                                                  task.description,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: mutedText,
                                                  ),
                                                ),
                                              ),
                                            if (isActiveOverdue)
                                              const Padding(
                                                padding: EdgeInsets.only(
                                                  bottom: 2,
                                                ),
                                                child: Text(
                                                  'Overdue',
                                                  style: TextStyle(
                                                    color: Color(0xFFEF4444),
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ),
                                            if (isOverdue && task.isCompleted)
                                              const Padding(
                                                padding: EdgeInsets.only(
                                                  bottom: 2,
                                                ),
                                                child: Text(
                                                  'Completed after deadline',
                                                  style: TextStyle(
                                                    color: Color(0xFFF59E0B),
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                _InfoChip(
                                                  icon: Icons.book_outlined,
                                                  label: task.subject,
                                                  color: const Color(
                                                    0xFF2563EB,
                                                  ),
                                                ),
                                                _InfoChip(
                                                  icon: Icons.flag_outlined,
                                                  label: task.priority,
                                                  color: priorityColor,
                                                ),
                                                _InfoChip(
                                                  icon: Icons
                                                      .calendar_month_outlined,
                                                  label: _formatDate(
                                                    task.deadline,
                                                  ),
                                                  color: isActiveOverdue
                                                      ? const Color(0xFFEF4444)
                                                      : isOverdue
                                                      ? const Color(0xFFF59E0B)
                                                      : const Color(0xFF7C3AED),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Column(
                                        children: [
                                          SizedBox(
                                            width: 36,
                                            height: 32,
                                            child: IconButton(
                                              tooltip: 'Edit task',
                                              visualDensity:
                                                  VisualDensity.compact,
                                              padding: EdgeInsets.zero,
                                              onPressed: () =>
                                                  _goToEditTaskScreen(
                                                    context,
                                                    task,
                                                  ),
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                                color: Color(0xFF2563EB),
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: 36,
                                            height: 32,
                                            child: IconButton(
                                              tooltip: 'Delete task',
                                              visualDensity:
                                                  VisualDensity.compact,
                                              padding: EdgeInsets.zero,
                                              onPressed: () async {
                                                final scaffoldMessenger =
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    );
                                                final confirm = await showDialog<bool>(
                                                  context: context,
                                                  builder: (context) {
                                                    return AlertDialog(
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              20,
                                                            ),
                                                      ),
                                                      title: const Text(
                                                        'Delete Task',
                                                      ),
                                                      content: const Text(
                                                        'Are you sure you want to delete this task?',
                                                      ),
                                                      actions: [
                                                        TextButton(
                                                          onPressed: () {
                                                            Navigator.pop(
                                                              context,
                                                              false,
                                                            );
                                                          },
                                                          child: const Text(
                                                            'Cancel',
                                                          ),
                                                        ),
                                                        ElevatedButton(
                                                          style:
                                                              ElevatedButton.styleFrom(
                                                                backgroundColor:
                                                                    const Color(
                                                                      0xFFEF4444,
                                                                    ),
                                                                foregroundColor:
                                                                    Colors
                                                                        .white,
                                                              ),
                                                          onPressed: () {
                                                            Navigator.pop(
                                                              context,
                                                              true,
                                                            );
                                                          },
                                                          child: const Text(
                                                            'Delete',
                                                          ),
                                                        ),
                                                      ],
                                                    );
                                                  },
                                                );

                                                if (confirm == true) {
                                                  widget.onDeleteTask(task.id);

                                                  widget.onNotify(
                                                    'Task Deleted',
                                                    '${task.title} was deleted.',
                                                  );

                                                  if (!mounted) return;
                                                  scaffoldMessenger
                                                      .hideCurrentSnackBar();
                                                  scaffoldMessenger
                                                      .showSnackBar(
                                                        const SnackBar(
                                                          content: Text(
                                                            'Task deleted',
                                                          ),
                                                          duration: Duration(
                                                            seconds: 2,
                                                          ),
                                                        ),
                                                      );
                                                }
                                              },
                                              icon: const Icon(
                                                Icons.delete_outline_rounded,
                                                color: Color(0xFFEF4444),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _TopChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TopChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF7C3AED)
              : (isDark ? const Color(0xFF1E293B) : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: selected
              ? null
              : Border.all(
                  color: isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFE5E7EB),
                ),
          boxShadow: isDark
              ? null
              : const [
                  BoxShadow(
                    color: Color(0x12000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
        ),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 180),
          style: TextStyle(
            color: selected
                ? Colors.white
                : (isDark ? const Color(0xFFE2E8F0) : const Color(0xFF374151)),
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
          child: Text(label),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
