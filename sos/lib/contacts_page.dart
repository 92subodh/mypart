import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

// A simple, serializable class to store contact information.
class EmergencyContact {
  final String id;
  final String displayName;
  final String phoneNumber;

  EmergencyContact({required this.id, required this.displayName, required this.phoneNumber});

  // Factory constructor to create an instance from a JSON map.
  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: json['id'] as String,
      displayName: json['displayName'] as String,
      phoneNumber: json['phoneNumber'] as String,
    );
  }

  // Method to convert an instance to a JSON map.
  Map<String, dynamic> toJson() => {
    'id': id,
    'displayName': displayName,
    'phoneNumber': phoneNumber,
  };
}

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});

  @override
  _ContactsPageState createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  List<EmergencyContact> _emergencyContacts = []; // Use the simple class

  @override
  void initState() {
    super.initState();
    _loadEmergencyContacts();
  }

  Future<void> _loadEmergencyContacts() async {
    print("DEBUG: Starting _loadEmergencyContacts");
    try {
      final prefs = await SharedPreferences.getInstance();

      // One-time migration to clear potentially corrupted old data.
      if (prefs.getBool('has_migrated_to_simple_contact_v3') != true) {
        print("DEBUG: Performing one-time migration. Clearing old contact data.");
        await prefs.remove('emergency_contacts');
        await prefs.setBool('has_migrated_to_simple_contact_v3', true);
        print("DEBUG: Migration complete.");
      }

      final contactsJson = prefs.getStringList('emergency_contacts') ?? [];
      print("DEBUG: Loaded ${contactsJson.length} contacts from storage");

      // Decode the JSON strings into EmergencyContact objects.
      List<EmergencyContact> loadedContacts = contactsJson
          .map((contactString) {
            try {
              final contactMap = jsonDecode(contactString) as Map<String, dynamic>;
              return EmergencyContact.fromJson(contactMap);
            } catch (e) {
              print("Error parsing contact: $e - skipping this contact");
              return null; // Return null for invalid entries
            }
          })
          .where((contact) => contact != null) // Filter out nulls
          .cast<EmergencyContact>()
          .toList();

      setState(() {
        _emergencyContacts = loadedContacts;
      });

      print("Loaded ${loadedContacts.length} emergency contacts");
    } catch (e) {
      print("Error loading emergency contacts: $e");
      setState(() {
        _emergencyContacts = [];
      });
    }
  }

  Future<void> _saveEmergencyContacts() async {
    print("DEBUG: Starting _saveEmergencyContacts with ${_emergencyContacts.length} contacts");
    try {
      final prefs = await SharedPreferences.getInstance();
      // Encode the EmergencyContact objects into JSON strings.
      List<String> contactsJson = _emergencyContacts
          .map((contact) => jsonEncode(contact.toJson()))
          .toList();

      await prefs.setStringList('emergency_contacts', contactsJson);
      print("Saved ${contactsJson.length} emergency contacts");

      // Optional: Verify the save
      final verification = prefs.getStringList('emergency_contacts') ?? [];
      print("DEBUG: Verification - ${verification.length} contacts actually saved in storage");
    } catch (e) {
      print("Error saving emergency contacts: $e");
    }
  }

  Future<void> _pickContact() async {
    print("DEBUG: Starting _pickContact");
    final permissionStatus = await Permission.contacts.request();
    print("DEBUG: Contacts permission status: $permissionStatus");
    if (permissionStatus.isGranted) {
      try {
        print("DEBUG: Opening contact picker");
        final Contact? contact = await FlutterContacts.openExternalPick();
        print("DEBUG: Contact picker returned: ${contact != null ? 'contact selected' : 'no contact'}");
        if (contact != null) {
          // Ensure the contact has at least one phone number.
          if (contact.phones.isNotEmpty) {
            setState(() {
              // Avoid adding duplicate contacts by checking the ID.
              if (!_emergencyContacts.any((c) => c.id == contact.id)) {
                print("DEBUG: Adding new contact to list");
                // Create an EmergencyContact from the picked Contact.
                final newContact = EmergencyContact(
                  id: contact.id,
                  displayName: contact.displayName,
                  phoneNumber: contact.phones.first.number,
                );
                _emergencyContacts.add(newContact);
              } else {
                print("DEBUG: Contact already exists, skipping");
              }
            });
            print("DEBUG: Contact list now has ${_emergencyContacts.length} contacts");
            await _saveEmergencyContacts();
          } else {
            // Show a message if the selected contact has no phone number.
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Selected contact does not have a phone number.')),
            );
          }
        }
      } catch (e) {
        print("Failed to pick contact: $e");
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Contacts permission is required to add emergency contacts.')),
      );
    }
  }

  void _removeContact(EmergencyContact contact) { // Use the simple class
    setState(() {
      _emergencyContacts.removeWhere((c) => c.id == contact.id);
    });
    _saveEmergencyContacts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Emergency Contacts'),
      ),
      body: _emergencyContacts.isEmpty
          ? Center(child: Text('No emergency contacts added yet.'))
          : ListView.builder(
              itemCount: _emergencyContacts.length,
              itemBuilder: (context, index) {
                EmergencyContact contact = _emergencyContacts[index]; // Use the simple class
                return ListTile(
                  title: Text(contact.displayName.isNotEmpty ? contact.displayName : 'No Name'),
                  subtitle: Text(contact.phoneNumber), // Use the stored phone number
                  trailing: IconButton(
                    icon: Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _removeContact(contact),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _pickContact,
        child: Icon(Icons.add),
        tooltip: 'Add Contact',
      ),
    );
  }
}
