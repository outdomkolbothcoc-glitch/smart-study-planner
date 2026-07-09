import 'package:flutter/material.dart';
import '../models/task_model.dart';

class AddTaskScreen extends StatefulWidget {
  final String userId;
  final TaskModel? existingTask;

  const AddTaskScreen({super.key, required this.userId, this.existingTask});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController titleController;
  late final TextEditingController subjectController;
  late final TextEditingController descriptionController;

  late String priority;
  late DateTime selectedDeadline;

  bool get isEditMode => widget.existingTask != null;

  @override
  void initState() {
    super.initState();

    titleController = TextEditingController(
      text: widget.existingTask?.title ?? '',
    );
    subjectController = TextEditingController(
      text: widget.existingTask?.subject ?? '',
    );
    descriptionController = TextEditingController(
      text: widget.existingTask?.description ?? '',
    );

    priority = widget.existingTask?.priority ?? 'Medium';

    final existingDeadline = widget.existingTask?.deadline;
    if (existingDeadline != null) {
      selectedDeadline = existingDeadline;
    } else {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      selectedDeadline = DateTime(
        tomorrow.year,
        tomorrow.month,
        tomorrow.day,
        23,
        59,
      );
    }
  }

  Future<void> _pickDeadline() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDeadline,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime(2035),
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: _StudyFormColors.coral,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      setState(() {
        selectedDeadline = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          23,
          59,
        );
      });
    }
  }

  void _saveTask() {
    if (!_formKey.currentState!.validate()) return;

    final task = TaskModel(
      id: widget.existingTask?.id ?? '',
      title: titleController.text.trim(),
      subject: subjectController.text.trim(),
      description: descriptionController.text.trim(),
      deadline: selectedDeadline,
      priority: priority,
      isCompleted: widget.existingTask?.isCompleted ?? false,
      userId: widget.userId,
    );

    Navigator.pop(context, task);
  }

  @override
  void dispose() {
    titleController.dispose();
    subjectController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Color _priorityColor(String value) {
    switch (value.toLowerCase()) {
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final priorityColor = _priorityColor(priority);
    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    final pageBackground = isDark
        ? const Color(0xFF0F172A)
        : _StudyFormColors.paper;
    final cardColor = isDark ? const Color(0xFF111827) : Colors.white;
    final fieldSurface = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? const Color(0xFF334155) : _StudyFormColors.ink;
    final mutedText = isDark ? const Color(0xFF94A3B8) : _StudyFormColors.muted;
    final primaryText = theme.colorScheme.onSurface;
    final inputTextColor = isDark
        ? const Color(0xFFF8FAFC)
        : _StudyFormColors.ink;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: pageBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: primaryText,
        title: Text(
          isEditMode ? 'Edit Task' : 'Add New Task',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: SafeArea(
        child: AnimatedPadding(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(bottom: keyboardInset),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _StudyFormColors.ink,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(
                        color: _StudyFormColors.coral,
                        blurRadius: 0,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _StudyFormColors.yellow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.edit_note_rounded,
                          color: _StudyFormColors.ink,
                          size: 25,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isEditMode ? 'Update study task' : 'Create study task',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isEditMode
                            ? 'Modify your task details and save changes.'
                            : 'Add your subject, deadline, and priority to stay organized.',
                        style: const TextStyle(
                          color: Color(0xFFDADADA),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor, width: 1.4),
                    boxShadow: const [
                      BoxShadow(
                        color: _StudyFormColors.ink,
                        blurRadius: 0,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: titleController,
                          textInputAction: TextInputAction.next,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: inputTextColor,
                          ),
                          decoration: _inputDecoration(
                            label: 'Task Title',
                            hint: 'Example: Study Database Chapter 4',
                            icon: Icons.title_rounded,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter task title';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: subjectController,
                          textInputAction: TextInputAction.next,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: inputTextColor,
                          ),
                          decoration: _inputDecoration(
                            label: 'Subject',
                            hint: 'Example: Database Systems',
                            icon: Icons.book_rounded,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter subject';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: descriptionController,
                          minLines: 2,
                          maxLines: 3,
                          textInputAction: TextInputAction.done,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: inputTextColor,
                          ),
                          decoration: _inputDecoration(
                            label: 'Description',
                            hint: 'Optional notes about what to study',
                            icon: Icons.notes_rounded,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Priority',
                            style: TextStyle(
                              color: mutedText,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: ['High', 'Medium', 'Low'].map((item) {
                            final selected = priority == item;
                            final color = _priorityColor(item);

                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: item != 'Low' ? 10 : 0,
                                ),
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      priority = item;
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? color.withValues(alpha: 0.18)
                                          : fieldSurface,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: selected
                                            ? borderColor
                                            : borderColor,
                                        width: 1.4,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        item,
                                        style: TextStyle(
                                          color: selected ? color : mutedText,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: fieldSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: borderColor, width: 1.4),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_month_rounded,
                                color: priorityColor,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Deadline: ${selectedDeadline.day}/${selectedDeadline.month}/${selectedDeadline.year}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: primaryText,
                                  ),
                                ),
                              ),
                              ElevatedButton(
                                onPressed: _pickDeadline,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isDark
                                      ? const Color(0xFF334155)
                                      : _StudyFormColors.ink,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text('Pick Date'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: _saveTask,
                            icon: Icon(
                              isEditMode
                                  ? Icons.save_as_rounded
                                  : Icons.save_rounded,
                              color: Colors.white,
                            ),
                            label: Text(
                              isEditMode ? 'Update Task' : 'Save Task',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _StudyFormColors.coral,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: _StudyFormColors.coral,
                              disabledForegroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fieldSurface = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? const Color(0xFF334155) : _StudyFormColors.ink;
    final iconColor = isDark ? const Color(0xFFE2E8F0) : _StudyFormColors.ink;
    final mutedColor = isDark
        ? const Color(0xFF94A3B8)
        : _StudyFormColors.muted;

    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(
        color: mutedColor,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: TextStyle(
        color: mutedColor,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: Icon(icon, color: iconColor),
      filled: true,
      fillColor: fieldSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      errorStyle: const TextStyle(
        color: _StudyFormColors.coral,
        fontWeight: FontWeight.w700,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: borderColor, width: 1.4),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: borderColor, width: 1.4),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _StudyFormColors.coral, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _StudyFormColors.coral, width: 1.4),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _StudyFormColors.coral, width: 1.8),
      ),
    );
  }
}

class _StudyFormColors {
  static const paper = Color(0xFFF8F8F8);
  static const ink = Color(0xFF050505);
  static const muted = Color(0xFF777777);
  static const coral = Color(0xFFFF654F);
  static const yellow = Color(0xFFFFC34B);
}
