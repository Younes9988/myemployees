import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/employee_service.dart';
import '../../services/storage_service.dart';

class EditEmployeeScreen extends StatefulWidget {
  const EditEmployeeScreen({super.key});

  @override
  State<EditEmployeeScreen> createState() => _EditEmployeeScreenState();
}

class _EditEmployeeScreenState extends State<EditEmployeeScreen> {
  final _fullName = TextEditingController();
  final _position = TextEditingController();
  final _phone = TextEditingController();
  final _salary = TextEditingController();

  final EmployeeService service = EmployeeService();
  final StorageService storage = StorageService();

  late String employeeId;
  String? photoUrl;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final doc = ModalRoute.of(context)!.settings.arguments as DocumentSnapshot;
    final data = doc.data() as Map<String, dynamic>;

    employeeId = doc.id;
    _fullName.text = data['fullName'];
    _position.text = data['position'];
    _phone.text = data['phone'];
    _salary.text = data['salary'].toString();
    photoUrl = data['photoUrl'];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,

      // ================= APP BAR =================
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F2A44),
        title: const Text("Edit Employee",style: TextStyle(color: Color.fromARGB(255, 255, 255, 255))),
      ),

      // ================= BODY =================
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 👤 PHOTO PREVIEW
            Center(
              child: Stack(
                children: [
                  ClipOval(
                    child: Container(
                      width: 110,
                      height: 110,
                      color: Colors.grey.shade300,
                      child: photoUrl != null
                          ? Image.network(
                              photoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const Icon(Icons.person, size: 60),
                            )
                          : const Icon(Icons.person, size: 60),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: FloatingActionButton(
                      mini: true,
                      backgroundColor: const Color(0xFF0F2A44),
                      onPressed: () async {
                        final url =
                            await storage.pickAndUploadEmployeePhoto(
                          employeeId,
                        );
                        if (url != null) {
                          await service.updatePhoto(
                            id: employeeId,
                            photoUrl: url,
                          );
                          setState(() => photoUrl = url);
                        }
                      },
                      child: const Icon(Icons.camera_alt, size: 18,color: Color.fromARGB(255, 255, 255, 255),),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // 🧾 FORM CARD
            _buildCard(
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
                ),
                _input(
                  controller: _salary,
                  label: "Salary",
                  icon: Icons.attach_money,
                  keyboard: TextInputType.number,
                ),
              ],
            ),

            const SizedBox(height: 30),

            // 💾 UPDATE BUTTON
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F2A44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  await service.updateEmployee(
                    id: employeeId,
                    fullName: _fullName.text.trim(),
                    position: _position.text.trim(),
                    phone: _phone.text.trim(),
                    salary: double.tryParse(_salary.text) ?? 0,
                  );
                  if (!mounted) return;
                  Navigator.pop(context);
                },
                child: const Text(
                  "Update Employee",
                  style: TextStyle(fontSize: 16,color: Color.fromARGB(255, 255, 255, 255)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= REUSABLE INPUT =================
  Widget _input({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboard = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // ================= CARD CONTAINER =================
  Widget _buildCard({required List<Widget> children}) {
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
}
