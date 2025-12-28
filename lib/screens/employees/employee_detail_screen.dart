import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/user_role_service.dart';
import '../../services/task_service.dart';
import '../../models/task_model.dart';
import '../../core/routes.dart';

class EmployeeDetailScreen extends StatefulWidget {
  const EmployeeDetailScreen({super.key});

  @override
  State<EmployeeDetailScreen> createState() => _EmployeeDetailScreenState();
}

class _EmployeeDetailScreenState extends State<EmployeeDetailScreen> {
  final UserRoleService roleService = UserRoleService();
  final TaskService taskService = TaskService();

  bool isAdmin = false;
  static const Color _primary = Color(0xFF0F2A44);
  static const Color _accent = Color(0xFF4F7DA6);
  static const Color _background = Color(0xFFE6F0FA);

  @override
  void initState() {
    super.initState();
    _checkRole();
  }

  Future<void> _checkRole() async {
    final admin = await roleService.isAdmin();
    if (!mounted) return;
    setState(() => isAdmin = admin);
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;

    if (args == null || args is! DocumentSnapshot) {
      return const Scaffold(
        body: Center(child: Text("No employee data provided")),
      );
    }

    final DocumentSnapshot doc = args;
    final data = doc.data() as Map<String, dynamic>;
    final employeeId = doc.id;

    return Scaffold(
      backgroundColor: _background,

      // ================= APP BAR =================
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: _primary),
        title: const Text(
          "Employee Details",
          style: TextStyle(
            color: _primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.edit, color: _primary),
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  AppRoutes.editEmployee,
                  arguments: doc,
                );
              },
            ),
        ],
      ),

      // ================= BODY =================
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.center,
              child: ClipOval(
                child: Container(
                  width: 110,
                  height: 110,
                  color: Colors.grey.shade300,
                  child: data['photoUrl'] != null
                      ? Image.network(
                          data['photoUrl'],
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.person, size: 70),
                        )
                      : const Icon(Icons.person, size: 70),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                (data['fullName'] ?? '').toString(),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: _primary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                (data['position'] ?? '').toString(),
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ),

            const SizedBox(height: 20),

            // ================= INFO CARD =================
            _buildCard(
              children: [
                _infoRow(
                  Icons.person,
                  "Full Name",
                  (data['fullName'] ?? '').toString(),
                ),
                _divider(),
                _infoRow(
                  Icons.work,
                  "Position",
                  (data['position'] ?? '').toString(),
                ),
                _divider(),
                _infoRow(
                  Icons.phone,
                  "Phone",
                  (data['phone'] ?? '').toString(),
                ),
                _divider(),
                _infoRow(
                  Icons.attach_money,
                  "Salary",
                  "${(data['salary'] ?? 0).toString()} MAD",
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ================= TASKS HEADER =================
            const Text(
              "Tasks",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _primary,
              ),
            ),

            const SizedBox(height: 8),

            // ================= TASKS LIST =================
            StreamBuilder<QuerySnapshot>(
              stream: taskService.streamTasksByEmployee(employeeId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final tasks = snapshot.data!.docs;

                if (tasks.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text("No tasks assigned"),
                  );
                }

                return Column(
                  children: tasks.map((taskDoc) {
                    final task = Task.fromDoc(taskDoc);

                    return InkWell(
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.taskDetail,
                          arguments: task,
                        );
                      },
                      child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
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
                          Icon(
                            task.status == 'done'
                                ? Icons.check_circle
                                : task.status == 'in_progress'
                                    ? Icons.timelapse
                                    : Icons.radio_button_unchecked,
                            color: task.status == 'done'
                                ? Colors.green
                                : task.status == 'in_progress'
                                    ? Colors.orange
                                    : Colors.grey,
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
                                  ),
                                ),
                                if (task.description.isNotEmpty)
                                  Padding(
                                    padding:
                                        const EdgeInsets.only(top: 4),
                                    child: Text(
                                      task.description,
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (isAdmin)
                            const Icon(
                              Icons.chevron_right,
                              color: Colors.grey,
                            ),
                        ],
                      ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ================= INFO ROW =================
  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: _primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return Divider(color: Colors.grey.shade200);
  }

  Widget _buildCard({required List<Widget> children}) {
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
      child: Column(children: children),
    );
  }
}
