import 'package:flutter/material.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../core/models/operation_result_model.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/reading_room_model.dart';

class ReadingRoomsProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  String _searchQuery = '';
  String _selectedCity = 'All Cities';
  String _selectedType = 'All Types';
  String _selectedStatus = 'All Statuses';
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  ReadingRoomModel? _selectedRoom;

  String get searchQuery => _searchQuery;
  String get selectedCity => _selectedCity;
  String get selectedType => _selectedType;
  String get selectedStatus => _selectedStatus;
  int get currentPage => _currentPage;
  int get itemsPerPage => _itemsPerPage;
  ReadingRoomModel? get selectedRoom => _selectedRoom;

  List<ReadingRoomModel> get filteredRooms {
    return _seedData.readingRooms.where((room) {
      final matchesSearch = _searchQuery.isEmpty ||
          room.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          room.code.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          room.ownerName.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesCity = _selectedCity == 'All Cities' || room.city == _selectedCity;
      final matchesType = _selectedType == 'All Types' || room.roomType == _selectedType;
      final matchesStatus = _selectedStatus == 'All Statuses' ||
          room.statusDisplayName.toLowerCase() == _selectedStatus.toLowerCase();

      return matchesSearch && matchesCity && matchesType && matchesStatus;
    }).toList();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    _currentPage = 1;
    notifyListeners();
  }

  void setCityFilter(String city) {
    _selectedCity = city;
    _currentPage = 1;
    notifyListeners();
  }

  void setTypeFilter(String type) {
    _selectedType = type;
    _currentPage = 1;
    notifyListeners();
  }

  void setStatusFilter(String status) {
    _selectedStatus = status;
    _currentPage = 1;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedCity = 'All Cities';
    _selectedType = 'All Types';
    _selectedStatus = 'All Statuses';
    _currentPage = 1;
    notifyListeners();
  }

  void setPage(int p) {
    _currentPage = p;
    notifyListeners();
  }

  void selectRoomById(String id) {
    final match = _seedData.readingRooms.where((r) => r.id == id).toList();
    if (match.isNotEmpty) {
      _selectedRoom = match.first;
    } else if (_seedData.readingRooms.isNotEmpty) {
      _selectedRoom = _seedData.readingRooms.first;
    }
    notifyListeners();
  }

  List<CoordinatorModel> getRoomCoordinators(String roomId) {
    return _seedData.coordinators.where((c) => c.readingRoomId == roomId).toList();
  }

  List<StudentSummaryModel> getRoomStudents(String roomId) {
    return _seedData.students.where((s) => s.readingRoomId == roomId).toList();
  }

  Future<OperationResult<ReadingRoomModel>> updateRoomStatus(String roomId, ReadingRoomStatus status) async {
    final index = _seedData.readingRooms.indexWhere((r) => r.id == roomId);
    if (index == -1) return OperationResult.fail(message: 'Room not found');

    final updated = _seedData.readingRooms[index].copyWith(status: status);
    _seedData.readingRooms[index] = updated;
    if (_selectedRoom?.id == roomId) {
      _selectedRoom = updated;
    }

    _seedData.recordAudit(
      actionType: AuditActionType.ownerStatusChange,
      actionDescription: 'Reading Room "${updated.name}" status changed to ${updated.statusDisplayName}',
      targetRecord: updated.id,
      ownerId: updated.ownerId,
      ownerName: updated.ownerName,
    );

    notifyListeners();
    return OperationResult.ok(message: 'Reading room status updated to ${updated.statusDisplayName} (Simulated).');
  }
}
