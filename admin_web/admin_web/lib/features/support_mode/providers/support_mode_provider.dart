import 'package:flutter/material.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/owner_model.dart';
import '../../../shared/models/reading_room_model.dart';

class SupportModeProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  bool _isSupportModeActive = false;
  OwnerModel? _activeOwner;
  ReadingRoomModel? _activeReadingRoom;
  DateTime? _sessionStartTime;
  bool _elevatedWriteAccess = false;

  bool get isSupportModeActive => _isSupportModeActive;
  OwnerModel? get activeOwner => _activeOwner;
  ReadingRoomModel? get activeReadingRoom => _activeReadingRoom;
  DateTime? get sessionStartTime => _sessionStartTime;
  bool get elevatedWriteAccess => _elevatedWriteAccess;

  List<ReadingRoomModel> get activeOwnerRooms {
    if (_activeOwner == null) return [];
    return _seedData.readingRooms.where((r) => r.ownerId == _activeOwner!.id).toList();
  }

  void enterSupportMode(OwnerModel owner, {ReadingRoomModel? room}) {
    _activeOwner = owner;
    _activeReadingRoom = room ?? (activeOwnerRooms.isNotEmpty ? activeOwnerRooms.first : null);
    _isSupportModeActive = true;
    _sessionStartTime = DateTime.now();
    _elevatedWriteAccess = false;

    _seedData.recordAudit(
      actionType: AuditActionType.supportModeEntered,
      actionDescription: 'Entered View-as-Owner Support Mode for "${owner.name}" (${owner.businessName})',
      targetRecord: owner.id,
      ownerId: owner.id,
      ownerName: owner.name,
    );

    notifyListeners();
  }

  void selectRoom(ReadingRoomModel room) {
    _activeReadingRoom = room;
    notifyListeners();
  }

  void exitSupportMode() {
    if (_activeOwner != null) {
      _seedData.recordAudit(
        actionType: AuditActionType.supportModeExited,
        actionDescription: 'Exited Support Mode session for "${_activeOwner!.name}"',
        targetRecord: _activeOwner!.id,
        ownerId: _activeOwner!.id,
        ownerName: _activeOwner!.name,
      );
    }

    _isSupportModeActive = false;
    _activeOwner = null;
    _activeReadingRoom = null;
    _sessionStartTime = null;
    _elevatedWriteAccess = false;
    notifyListeners();
  }

  void toggleElevatedWriteAccess(bool enable) {
    _elevatedWriteAccess = enable;
    _seedData.recordAudit(
      actionType: AuditActionType.supportModeEntered,
      actionDescription: '${enable ? "ENABLED" : "DISABLED"} elevated write access in Support Mode',
      targetRecord: _activeOwner?.id ?? 'SupportMode',
      severity: enable ? AuditSeverity.warning : AuditSeverity.info,
    );
    notifyListeners();
  }
}
