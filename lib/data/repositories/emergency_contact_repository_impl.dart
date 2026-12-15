import '../../domain/entities/emergency_contact.dart';
import '../../domain/repositories/emergency_contact_repository.dart';

/// In-memory Phase 2 emergency contact store seeded with prototype contacts.
class EmergencyContactRepositoryImpl implements EmergencyContactRepository {
  EmergencyContactRepositoryImpl({List<EmergencyContact>? initialContacts})
      : _contacts = List<EmergencyContact>.from(
          initialContacts ?? _defaultContacts,
        );

  static const List<EmergencyContact> _defaultContacts = [
    EmergencyContact(
      id: 'contact-1',
      name: 'Maya Lin',
      phoneNumber: '+1 (555) 014-8821',
      relationship: 'Spouse',
      priorityOrder: 1,
      isPrimary: true,
      canReceiveManualSos: true,
      canReceiveAutomaticPanicAlerts: true,
    ),
    EmergencyContact(
      id: 'contact-2',
      name: 'David Chen',
      phoneNumber: '+1 (555) 019-3402',
      relationship: 'Brother',
      priorityOrder: 2,
      isPrimary: false,
      canReceiveManualSos: true,
      canReceiveAutomaticPanicAlerts: true,
    ),
  ];

  final List<EmergencyContact> _contacts;

  @override
  List<EmergencyContact> getContacts() => _sortedContacts();

  @override
  List<EmergencyContact> addContact(EmergencyContact contact) {
    final normalized = contact.isPrimary
        ? _clearExistingPrimary()
        : List<EmergencyContact>.from(_contacts);
    normalized.add(contact);
    _contacts
      ..clear()
      ..addAll(normalized);
    return _sortedContacts();
  }

  @override
  List<EmergencyContact> updateContact(EmergencyContact contact) {
    final base = contact.isPrimary
        ? _clearExistingPrimary()
        : List<EmergencyContact>.from(_contacts);
    final index = base.indexWhere((c) => c.id == contact.id);
    if (index != -1) {
      base[index] = contact;
    }
    _contacts
      ..clear()
      ..addAll(base);
    return _sortedContacts();
  }

  @override
  List<EmergencyContact> removeContact(String contactId) {
    _contacts.removeWhere((c) => c.id == contactId);
    if (_contacts.isNotEmpty && !_contacts.any((c) => c.isPrimary)) {
      _contacts[0] = _contacts[0].copyWith(isPrimary: true);
    }
    return _sortedContacts();
  }

  @override
  List<EmergencyContact> setPrimaryContact(String contactId) {
    final updated = _contacts
        .map((c) => c.copyWith(isPrimary: c.id == contactId))
        .toList();
    _contacts
      ..clear()
      ..addAll(updated);
    return _sortedContacts();
  }

  List<EmergencyContact> _clearExistingPrimary() {
    return _contacts.map((c) => c.copyWith(isPrimary: false)).toList();
  }

  List<EmergencyContact> _sortedContacts() {
    final list = List<EmergencyContact>.from(_contacts)
      ..sort((a, b) {
        if (a.isPrimary != b.isPrimary) {
          return a.isPrimary ? -1 : 1;
        }
        return a.priorityOrder.compareTo(b.priorityOrder);
      });
    return List.unmodifiable(list);
  }
}
