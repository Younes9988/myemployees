import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/task_model.dart';
import '../../services/task_service.dart';
import '../../services/user_role_service.dart';

class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({super.key});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  final TaskService taskService = TaskService();
  final UserRoleService roleService = UserRoleService();
  final TextEditingController commentCtrl = TextEditingController();

  static const Color _primary = Color(0xFF0F2A44);
  static const Color _accent = Color(0xFF4F7DA6);
  static const Color _background = Color(0xFFE6F0FA);

  bool isAdmin = false;
  String? userId;
  String userName = "User";
  String userRole = "user";

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final admin = await roleService.isAdmin();
    final data = await roleService.currentUserData();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!mounted) return;
    setState(() {
      isAdmin = admin;
      userId = uid;
      userName = (data?['fullName'] ??
              data?['employeeName'] ??
              data?['email'] ??
              "User")
          .toString();
      userRole = (data?['role'] ?? 'user').toString();
    });
  }

  @override
  void dispose() {
    commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args == null || args is! Task) {
      return const Scaffold(
        body: Center(child: Text("No task data provided")),
      );
    }

    final Task task = args;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: _primary),
        title: const Text(
          "Task Details",
          style: TextStyle(
            color: _primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.delete, color: _primary),
              onPressed: () => _confirmDelete(task.id),
            ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: taskService.streamTask(task.id),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() as Map<String, dynamic>?;
          final current = data != null ? Task.fromDoc(snapshot.data!) : task;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _taskHeader(current),
                const SizedBox(height: 16),
                _detailCard(current),
                const SizedBox(height: 16),
                _commentsSection(current),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _taskHeader(Task task) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              task.status == 'done'
                  ? Icons.check_circle
                  : task.status == 'in_progress'
                      ? Icons.timelapse
                      : Icons.radio_button_unchecked,
              color: _accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: _primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  task.employeeName,
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          _statusPill(task.status),
        ],
      ),
    );
  }

  Widget _detailCard(Task task) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Details",
            style: TextStyle(
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          _infoRow("Status", _statusLabel(task.status)),
          _infoRow(
            "Date",
            task.date.toLocal().toString().split(' ')[0],
          ),
          _infoRow("Employee", task.employeeName),
          if (task.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              task.description,
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ],
          const SizedBox(height: 12),
          _statusActions(task),
        ],
      ),
    );
  }

  Widget _statusActions(Task task) {
    if (isAdmin) {
      return Row(
        children: [
          const Text(
            "Update status:",
            style: TextStyle(color: _primary),
          ),
          const SizedBox(width: 8),
          DropdownButton<String>(
            value: task.status,
            items: const [
              DropdownMenuItem(value: 'todo', child: Text("Todo")),
              DropdownMenuItem(value: 'in_progress', child: Text("In progress")),
              DropdownMenuItem(value: 'done', child: Text("Done")),
            ],
            onChanged: (value) async {
              if (value == null) return;
              await taskService.updateStatus(task.id, value);
            },
          ),
        ],
      );
    }

    if (task.status == 'todo') {
      return Align(
        alignment: Alignment.centerRight,
        child: OutlinedButton(
          onPressed: () async {
            await taskService.updateStatus(task.id, 'in_progress');
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: _accent,
            side: const BorderSide(color: _accent),
          ),
          child: const Text("Start task"),
        ),
      );
    }

    if (task.status == 'in_progress') {
      return Align(
        alignment: Alignment.centerRight,
        child: OutlinedButton(
          onPressed: () async {
            await taskService.updateStatus(task.id, 'done');
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: _accent,
            side: const BorderSide(color: _accent),
          ),
          child: const Text("Mark done"),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerRight,
      child: Text(
        "Completed",
        style: TextStyle(
          color: Colors.green.shade700,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _commentsSection(Task task) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Comments",
            style: TextStyle(
              color: _primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot>(
            stream: taskService.streamComments(task.id),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) {
                return Text(
                  "No comments yet.",
                  style: TextStyle(color: Colors.grey.shade600),
                );
              }
              return Column(
                children: docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final author = (data['author'] ?? 'User').toString();
                  final text = (data['text'] ?? '').toString();
                  final role = (data['role'] ?? 'user').toString();
                  final ownerId = (data['userId'] ?? '').toString();
                  final canEdit = isAdmin || ownerId == userId;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: _accent.withOpacity(0.15),
                          child: Text(
                            author.isNotEmpty ? author[0].toUpperCase() : "U",
                            style: const TextStyle(color: _accent),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      author,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: _primary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    role == 'admin' ? "Admin" : "Employee",
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                text,
                                style: TextStyle(color: Colors.grey.shade700),
                              ),
                            ],
                          ),
                        ),
                        if (canEdit)
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_horiz),
                            onSelected: (value) {
                              if (value == 'edit') {
                                _editComment(
                                  taskId: task.id,
                                  commentId: doc.id,
                                  currentText: text,
                                );
                              } else if (value == 'delete') {
                                taskService.deleteComment(
                                  taskId: task.id,
                                  commentId: doc.id,
                                );
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text("Edit"),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text("Delete"),
                              ),
                            ],
                          ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: commentCtrl,
                  decoration: InputDecoration(
                    hintText: "Write a comment...",
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.send, color: _accent),
                onPressed: () async {
                  final text = commentCtrl.text.trim();
                  if (text.isEmpty || userId == null) return;
                  await taskService.addComment(
                    taskId: task.id,
                    text: text,
                    userId: userId!,
                    author: userName,
                    role: userRole,
                  );
                  if (!mounted) return;
                  commentCtrl.clear();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _editComment({
    required String taskId,
    required String commentId,
    required String currentText,
  }) async {
    final ctrl = TextEditingController(text: currentText);
    final updated = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit comment"),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: "Update your comment",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _accent),
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text("Save"),
          ),
        ],
      ),
    );
    if (updated == null || updated.isEmpty) return;
    await taskService.updateComment(
      taskId: taskId,
      commentId: commentId,
      text: updated,
    );
  }

  Future<void> _confirmDelete(String taskId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete task"),
        content: const Text("Are you sure you want to delete this task?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _accent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await taskService.deleteTask(taskId);
      if (!mounted) return;
      Navigator.pop(context);
    }
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: _primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusPill(String status) {
    final label = _statusLabel(status);
    final color = status == 'done'
        ? Colors.green
        : status == 'in_progress'
            ? Colors.orange
            : Colors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  String _statusLabel(String status) {
    if (status == 'in_progress') return "In progress";
    if (status == 'done') return "Done";
    return "Todo";
  }
}
