import 'package:flutter/material.dart';
import '../../core/database/database.dart';
import '../../../locator.dart';

class EmployeesViewModel extends ChangeNotifier {
  final AppDatabase _database = locator<AppDatabase>();

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<Employee> _employees = [];
  List<Employee> get employees => _employees;

  Future<void> initialize() async {
    await loadEmployees();
  }

  Future<void> loadEmployees() async {
    _setBusy(true);
    _errorMessage = null;

    try {
      _employees = await _database.getAllEmployees();
    } catch (e) {
      _errorMessage = "Failed to load employees: $e";
    }

    _setBusy(false);
  }

  Future<void> refresh() async {
    await loadEmployees();
  }

  Future<bool> deleteEmployee(int employeeId) async {
    try {
      // Optimistically remove from UI
      final index = _employees.indexWhere((e) => e.id == employeeId);
      if (index == -1) return false;

      final removedEmployee = _employees[index];
      _employees.removeAt(index);
      notifyListeners();

      // Delete from database
      final result = await _database.deleteEmployee(employeeId);

      if (result == 0) {
        // Rollback if deletion failed
        _employees.insert(index, removedEmployee);
        notifyListeners();
        return false;
      }

      return true;
    } catch (e) {
      _errorMessage = "Failed to delete employee: $e";
      notifyListeners();
      return false;
    }
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }
}
