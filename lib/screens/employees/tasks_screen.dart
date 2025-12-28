import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/task_service.dart';
import '../../services/auth_service.dart';
import '../../services/user_role_service.dart';
import '../../models/task_model.dart';
import '../../core/routes.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final TaskService taskService = TaskService();
  final AuthService auth = AuthService();
  final UserRoleService roleService = UserRoleService();

  static const Color _primary = Color(0xFF0F2A44);
  static const Color _accent = Color(0xFF4F7DA6);
  static const Color _background = Color(0xFFE6F0FA);

  bool isAdmin = false;
  bool loadingRole = true;
  String search = '';
  String? employeeId;
  String? employeeName;
  int _navIndex = 1;
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final admin = await roleService.isAdmin();
    Map<String, dynamic>? userData;
    if (!admin) {
      userData = await roleService.currentUserData();
    }
    if (!mounted) return;
    setState(() {
      isAdmin = admin;
      employeeId = userData?['employeeId'];
      employeeName = userData?['employeeName'];
      _navIndex = admin ? 2 : 1;
      loadingRole = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      drawer: _buildDrawer(context),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: _primary),
        title: Text(
          isAdmin ? "All Tasks" : "My Tasks",
          style: const TextStyle(
            color: _primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: loadingRole
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: TextField(
                      onChanged: (v) => setState(() => search = v.toLowerCase()),
                      decoration: const InputDecoration(
                        hintText: "Search tasks",
                        prefixIcon: Icon(Icons.search),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Row(
                    children: [
                      _pill("All", 'all'),
                      const SizedBox(width: 8),
                      _pill("Todo", 'todo'),
                      const SizedBox(width: 8),
                      _pill("In progress", 'in_progress'),
                      const SizedBox(width: 8),
                      _pill("Done", 'done'),
                      const Spacer(),
                      if (isAdmin)
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pushNamed(context, AppRoutes.addTask);
                          },
                          icon: const Icon(Icons.add, color: _accent, size: 18),
                          label: const Text(
                            "Add",
                            style: TextStyle(color: _accent),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: _buildTaskList(),
                ),
              ],
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: _accent,
        unselectedItemColor: Colors.grey.shade500,
        onTap: _handleNavTap,
        items: isAdmin
            ? const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_filled),
                  label: "Home",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.group),
                  label: "Employees",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.calendar_month),
                  label: "Tasks",
                ),
              ]
            : const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_filled),
                  label: "Home",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.calendar_month),
                  label: "Tasks",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person),
                  label: "Profile",
                ),
              ],
      ),
    );
  }

  void _handleNavTap(int index) {
    if (index == 0) {
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.home,
        arguments: {'tab': 'home'},
      );
      return;
    }
    if (!isAdmin && index == 1) {
      setState(() => _navIndex = index);
      return;
    }
    if (!isAdmin && index == 2) {
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.home,
        arguments: {'tab': 'profile'},
      );
      return;
    }
    if (isAdmin && index == 1) {
      Navigator.pushReplacementNamed(context, AppRoutes.employees);
      return;
    }
    if (isAdmin && index == 2) {
      setState(() => _navIndex = index);
      return;
    }
  }

  Widget _buildTaskList() {
    if (!isAdmin && employeeId == null) {
      return const Center(
        child: Text("Your account is not linked to an employee yet."),
      );
    }

    final stream = isAdmin
        ? taskService.streamTasks()
        : taskService.streamTasksByEmployee(employeeId!);

    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              "Error loading tasks",
              style: TextStyle(color: Colors.red),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final tasks = snapshot.data!.docs
            .map((doc) => Task.fromDoc(doc))
            .where(
              (task) =>
                  task.title.toLowerCase().contains(search) ||
                  task.employeeName.toLowerCase().contains(search) ||
                  task.description.toLowerCase().contains(search),
            )
            .where(
              (task) => _statusFilter == 'all'
                  ? true
                  : task.status == _statusFilter,
            )
            .toList();

        if (tasks.isEmpty) {
          return const Center(child: Text("No tasks found"));
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          itemCount: tasks.length,
          itemBuilder: (context, i) {
            final task = tasks[i];
            final isDone = task.status == 'done';

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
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
              child: InkWell(
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    AppRoutes.taskDetail,
                    arguments: task,
                  );
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      isDone
                          ? Icons.check_circle
                          : task.status == 'in_progress'
                              ? Icons.timelapse
                              : Icons.radio_button_unchecked,
                      color: isDone
                          ? Colors.green
                          : task.status == 'in_progress'
                              ? Colors.orange
                              : Colors.grey,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  task.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              _statusPill(task.status),
                            ],
                          ),
                          if (task.description.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              task.description,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_month,
                                size: 14,
                                color: Colors.grey.shade500,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                task.date.toLocal().toString().split(' ')[0],
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 12,
                                ),
                              ),
                              if (isAdmin) ...[
                                const SizedBox(width: 12),
                                Icon(
                                  Icons.person,
                                  size: 14,
                                  color: Colors.grey.shade500,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    task.employeeName,
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ],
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
          },
        );
      },
    );
  }

  Widget _statusPill(String status) {
    final isDone = status == 'done';
    final isProgress = status == 'in_progress';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDone
            ? Colors.green.shade50
            : isProgress
                ? Colors.orange.shade50
                : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isDone ? "Done" : isProgress ? "In progress" : "Todo",
        style: TextStyle(
          color: isDone
              ? Colors.green
              : isProgress
                  ? Colors.orange
                  : Colors.grey,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Drawer _buildDrawer(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              decoration: const BoxDecoration(color: Colors.white),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.grey.shade200,
                        child: const Icon(
                          Icons.person,
                          size: 28,
                          color: Color(0xFF0F2A44),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              employeeName ?? "Admin",
                              style: const TextStyle(
                                color: Color(0xFF0F2A44),
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isAdmin ? "Admin account" : "Employee account",
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _statItem("Role", isAdmin ? "Admin" : "Employee"),
                      const SizedBox(width: 12),
                      _statItem("Tasks", "Active"),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (isAdmin)
              _drawerItem(
                icon: Icons.home,
                title: "Home",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.home);
                },
              )
            else
              _drawerItem(
                icon: Icons.person,
                title: "My Profile",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.home);
                },
              ),
            _drawerItem(
              icon: Icons.calendar_month,
              title: isAdmin ? "Tasks" : "My Tasks",
              onTap: () {
                Navigator.pop(context);
              },
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _drawerItem(
                icon: Icons.logout,
                title: "Logout",
                color: Colors.red,
                onTap: () async {
                  await auth.logout();
                  if (!mounted) return;
                  Navigator.pushReplacementNamed(context, AppRoutes.login);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color color = const Color(0xFF0F2A44),
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(
          title,
          style: TextStyle(color: color, fontWeight: FontWeight.w500),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: onTap,
      ),
    );
  }

  Widget _pill(String label, String value) {
    final active = _statusFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _statusFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? _accent : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? _accent : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : const Color(0xFF2F5D86),
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _statItem(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Color(0xFF0F2A44),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
