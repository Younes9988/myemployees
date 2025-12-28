import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/employee_service.dart';

class AddEmployeeScreen extends StatefulWidget {
  const AddEmployeeScreen({super.key});

  @override
  State<AddEmployeeScreen> createState() => _AddEmployeeScreenState();
}

class _AddEmployeeScreenState extends State<AddEmployeeScreen> {
  final _fullName = TextEditingController();
  final _position = TextEditingController();
  final _phone = TextEditingController();
  final _salary = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _service = EmployeeService();
  final _auth = AuthService();

  bool _saving = false;
  static const Color _primary = Color(0xFF0F2A44);
  static const Color _accent = Color(0xFF4F7DA6);
  static const Color _background = Color(0xFFE6F0FA);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: _primary),
        title: const Text(
          "Add Employee",
          style: TextStyle(
            color: _primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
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
                  _input(
                    controller: _fullName,
                    label: "Full name",
                    icon: Icons.person,
                  ),
                  _input(
                    controller: _position,
                    label: "Position",
                    icon: Icons.work,
                  ),
                  _input(
                    controller: _phone,
                    label: "Phone",
                    icon: Icons.phone,
                    keyboard: TextInputType.phone,
                  ),
                  _input(
                    controller: _salary,
                    label: "Salary",
                    icon: Icons.attach_money,
                    keyboard: TextInputType.number,
                  ),
                  const SizedBox(height: 8),
                  const Divider(),
                  const SizedBox(height: 8),
                  _input(
                    controller: _email,
                    label: "Login email",
                    icon: Icons.email,
                    keyboard: TextInputType.emailAddress,
                  ),
                  _input(
                    controller: _password,
                    label: "Temporary password",
                    icon: Icons.lock,
                    obscure: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _saving
                    ? null
                    : () async {
                        final fullName = _fullName.text.trim();
                        final email = _email.text.trim();
                        final password = _password.text.trim();

                        if (fullName.isEmpty ||
                            email.isEmpty ||
                            password.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Please fill employee info and login credentials.",
                              ),
                            ),
                          );
                          return;
                        }

                        setState(() => _saving = true);
                        final salary =
                            double.tryParse(_salary.text.trim()) ?? 0;

                        final employeeId = await _service.addEmployee(
                          fullName: fullName,
                          position: _position.text.trim(),
                          phone: _phone.text.trim(),
                          salary: salary,
                        );

                        final error = await _auth.createEmployeeUser(
                          email: email,
                          password: password,
                          employeeId: employeeId,
                          employeeName: fullName,
                        );

                        if (!mounted) return;
                        setState(() => _saving = false);

                        if (error != null) {
                          await _service.deleteEmployee(employeeId);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(error)),
                          );
                          return;
                        }

                        Navigator.pop(context);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(_saving ? "Saving..." : "Save"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboard = TextInputType.text,
    bool obscure = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        obscureText: obscure,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }
}
