import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/employee_service.dart';
import '../../services/user_role_service.dart';
import '../../services/task_service.dart';
import '../../models/task_model.dart';
import '../../core/routes.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService auth = AuthService();
  final EmployeeService empService = EmployeeService();
  final UserRoleService roleService = UserRoleService();
  final TaskService taskService = TaskService();

  static const Color _primary = Color(0xFF0F2A44);
  static const Color _accent = Color(0xFF4F7DA6);
  static const Color _background = Color(0xFFE6F0FA);

  bool isAdmin = false;
  bool loadingRole = true;
  String search = '';
  String? employeeId;
  String? employeeName;
  int _navIndex = 0;
  bool _appliedRouteTab = false;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_appliedRouteTab) return;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && args['tab'] is String) {
      final tab = args['tab'] as String;
      final targetIndex = _tabToIndex(tab);
      if (targetIndex != null) {
        _navIndex = targetIndex;
        _appliedRouteTab = true;
      }
    }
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
      loadingRole = false;
    });
  }

  Future<void> _confirmDelete({
    required BuildContext context,
    required String employeeId,
    required String employeeName,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm deletion"),
        content: Text(
          "Are you sure you want to delete \"$employeeName\"?\nThis action cannot be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await empService.deleteEmployee(employeeId);
    }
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
          _appBarTitle(),
          style: const TextStyle(
            color: _primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: loadingRole
          ? const Center(child: CircularProgressIndicator())
          : isAdmin
              ? _buildAdminDashboard()
              : _navIndex == 2
                  ? _buildEmployeeProfile()
                  : _buildEmployeeHome(),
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
    if (isAdmin && index == 2) {
      Navigator.pushReplacementNamed(context, AppRoutes.tasks);
      return;
    }
    if (isAdmin && index == 1) {
      Navigator.pushReplacementNamed(context, AppRoutes.employees);
      return;
    }
    if (!isAdmin && index == 1) {
      Navigator.pushReplacementNamed(context, AppRoutes.tasks);
      return;
    }
    setState(() => _navIndex = index);
  }

  int? _tabToIndex(String tab) {
    if (tab == 'employees' && isAdmin) return null;
    if (tab == 'tasks') return isAdmin ? null : 1;
    if (tab == 'profile') return isAdmin ? null : 2;
    if (tab == 'home') return 0;
    return null;
  }


  Widget _buildEmployeeProfile() {
    if (employeeId == null) {
      return const Center(
        child: Text("Your account is not linked to an employee yet."),
      );
    }

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('employees')
          .doc(employeeId)
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data!.data() as Map<String, dynamic>?;
        if (data == null) {
          return const Center(child: Text("Profile not found"));
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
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
              Text(
                data['fullName'] ?? '',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: _primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                data['position'] ?? '',
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              _buildInfoCard(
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
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pushNamed(context, AppRoutes.tasks);
                  },
                  icon: const Icon(Icons.calendar_month, color: Colors.white),
                  label: const Text(
                    "View My Tasks",
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmployeeHome() {
    if (employeeId == null) {
      return const Center(
        child: Text("Your account is not linked to an employee yet."),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: taskService.streamTasksByEmployee(employeeId!),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final tasks = snapshot.data!.docs
            .map((doc) => Task.fromDoc(doc))
            .toList();

        tasks.sort((a, b) => b.date.compareTo(a.date));

        final today = DateTime.now();
        final dueToday = tasks.where((t) => _isSameDay(t.date, today)).length;
        final inProgress =
            tasks.where((t) => t.status == 'in_progress').length;
        final done = tasks.where((t) => t.status == 'done').length;
        final todo = tasks.where((t) => t.status == 'todo').length;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Performance",
                style: TextStyle(
                  color: _primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              _performanceChart(
                todo: todo,
                inProgress: inProgress,
                done: done,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _metricCard(
                    label: "Due today",
                    value: dueToday.toString(),
                    color: _accent,
                    icon: Icons.today,
                  ),
                  const SizedBox(width: 12),
                  _metricCard(
                    label: "In progress",
                    value: inProgress.toString(),
                    color: Colors.orange,
                    icon: Icons.timelapse,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _metricCard(
                    label: "Todo",
                    value: todo.toString(),
                    color: Colors.grey,
                    icon: Icons.radio_button_unchecked,
                  ),
                  const SizedBox(width: 12),
                  _metricCard(
                    label: "Done",
                    value: done.toString(),
                    color: Colors.green,
                    icon: Icons.check_circle,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                "Recent tasks",
                style: TextStyle(
                  color: _primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              if (tasks.isEmpty)
                Text(
                  "No tasks yet.",
                  style: TextStyle(color: Colors.grey.shade600),
                )
              else
                Column(
                  children: tasks.take(3).map((task) {
                    return Container(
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
                                    color: _primary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  task.date
                                      .toLocal()
                                      .toString()
                                      .split(' ')[0],
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _statusChip(task.status),
                        ],
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAdminDashboard() {
    return StreamBuilder<QuerySnapshot>(
      stream: taskService.streamTasks(),
      builder: (context, taskSnap) {
        if (!taskSnap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final tasks = taskSnap.data!.docs.map((d) => Task.fromDoc(d)).toList();
        final todo = tasks.where((t) => t.status == 'todo').length;
        final inProgress =
            tasks.where((t) => t.status == 'in_progress').length;
        final done = tasks.where((t) => t.status == 'done').length;

        return StreamBuilder<QuerySnapshot>(
          stream: empService.streamEmployees(),
          builder: (context, empSnap) {
            if (!empSnap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final employeesCount = empSnap.data!.docs.length;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Performance",
                    style: TextStyle(
                      color: _primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _performanceChart(
                    todo: todo,
                    inProgress: inProgress,
                    done: done,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _metricCard(
                        label: "Employees",
                        value: employeesCount.toString(),
                        color: _accent,
                        icon: Icons.group,
                      ),
                      const SizedBox(width: 12),
                      _metricCard(
                        label: "Tasks",
                        value: tasks.length.toString(),
                        color: Colors.blueGrey,
                        icon: Icons.task_alt,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _metricCard(
                        label: "Todo",
                        value: todo.toString(),
                        color: Colors.grey,
                        icon: Icons.radio_button_unchecked,
                      ),
                      const SizedBox(width: 12),
                      _metricCard(
                        label: "In progress",
                        value: inProgress.toString(),
                        color: Colors.orange,
                        icon: Icons.timelapse,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _metricCard(
                        label: "Done",
                        value: done.toString(),
                        color: Colors.green,
                        icon: Icons.check_circle,
                      ),
                      const SizedBox(width: 12),
                      _metricCard(
                        label: "Open",
                        value: (todo + inProgress).toString(),
                        color: _accent,
                        icon: Icons.pending_actions,
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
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
                      _statItem("Profile", isAdmin ? "Admin" : "Employee"),
                      const SizedBox(width: 12),
                      _statItem("Status", "Active"),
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
                },
              )
            else
              _drawerItem(
                icon: Icons.person,
                title: "My Profile",
                onTap: () {
                  Navigator.pop(context);
                },
              ),
            _drawerItem(
              icon: Icons.calendar_month,
              title: isAdmin ? "Tasks" : "My Tasks",
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.tasks);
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
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF0F2A44)),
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

  Widget _buildInfoCard({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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

  Widget _pill(String label, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: active ? const Color(0xFF4F7DA6) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active ? const Color(0xFF4F7DA6) : Colors.grey.shade300,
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

  Widget _metricCard({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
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
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      color: _primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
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
          ],
        ),
      ),
    );
  }

  Widget _performanceChart({
    required int todo,
    required int inProgress,
    required int done,
  }) {
    final maxValue = [todo, inProgress, done, 1].reduce((a, b) => a > b ? a : b);
    double heightFor(int value) {
      return 24 + (value / maxValue) * 70;
    }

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
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _bar(heightFor(todo), Colors.grey),
              const SizedBox(width: 12),
              _bar(heightFor(inProgress), Colors.orange),
              const SizedBox(width: 12),
              _bar(heightFor(done), Colors.green),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text("Todo", style: TextStyle(color: Color(0xFF2F5D86))),
              Text("In progress", style: TextStyle(color: Color(0xFF2F5D86))),
              Text("Done", style: TextStyle(color: Color(0xFF2F5D86))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bar(double height, Color color) {
    return Expanded(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: color.withOpacity(0.8),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _statusChip(String status) {
    final isDone = status == 'done';
    final isProgress = status == 'in_progress';
    final color = isDone
        ? Colors.green
        : isProgress
            ? Colors.orange
            : Colors.grey;
    final label = isDone ? "Done" : isProgress ? "In progress" : "Todo";
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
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

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _appBarTitle() {
    if (!isAdmin) {
      return _navIndex == 2 ? "Profile" : "Home";
    }
    return "Home";
  }
}
