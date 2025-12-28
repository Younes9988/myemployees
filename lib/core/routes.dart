import 'package:flutter/material.dart';
import 'package:gestion_employe/screens/employees/add_task_screen.dart';
import 'package:gestion_employe/screens/employees/employees_screen.dart';
import 'package:gestion_employe/screens/employees/tasks_screen.dart';
import 'package:gestion_employe/screens/employees/task_detail_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/employees/add_employee_screen.dart';
import '../screens/employees/employee_detail_screen.dart';
import '../screens/employees/edit_employee_screen.dart';

class AppRoutes {
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const addEmployee = '/add-employee';
  static const employeeDetail = '/employee-detail';
  static const editEmployee = '/edit-employee';
  static const tasks = '/tasks';
  static const addTask = '/add-task';
  static const taskDetail = '/task-detail';
  static const employees = '/employees';
  static Map<String, WidgetBuilder> routes = {
    login: (context) => const LoginScreen(),
    register: (context) => const RegisterScreen(),
    home: (context) => const HomeScreen(),
    addEmployee: (context) => const AddEmployeeScreen(),
    employeeDetail: (context) => const EmployeeDetailScreen(),
    editEmployee: (context) => const EditEmployeeScreen(),
    tasks: (context) => const TasksScreen(),
    addTask: (context) => const AddTaskScreen(),
    taskDetail: (context) => const TaskDetailScreen(),
    employees: (context) => const EmployeesScreen(),
  };
}
