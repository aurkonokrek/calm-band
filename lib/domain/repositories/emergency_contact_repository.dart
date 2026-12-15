import '../entities/emergency_contact.dart';

/// Contract for managing registered emergency contacts and notification rules.
abstract interface class EmergencyContactRepository {
  List<EmergencyContact> getContacts();

  List<EmergencyContact> addContact(EmergencyContact contact);

  List<EmergencyContact> updateContact(EmergencyContact contact);

  List<EmergencyContact> removeContact(String contactId);

  List<EmergencyContact> setPrimaryContact(String contactId);
}
