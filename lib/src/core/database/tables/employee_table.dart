import 'package:drift/drift.dart';

class Employees extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  // Store embedding as a JSON string or comma-separated string
  TextColumn get embedding => text()();
}
