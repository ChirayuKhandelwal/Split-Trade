import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/party.dart';

class PartyModel extends Party {
  PartyModel({
    required super.id,
    required super.name,
    required super.phone,
    required super.type,
    required super.balance,
    required super.createdAt,
    super.companyName,
    super.address,
    super.gstNumber,
    super.creditLimit,
  });

  factory PartyModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PartyModel(
      id: doc.id,
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      type: PartyType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => PartyType.customer,
      ),
      balance: (data['balance'] ?? 0.0).toDouble(),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      companyName: data['companyName'],
      address: data['address'],
      gstNumber: data['gstNumber'],
      creditLimit: data['creditLimit'] != null ? (data['creditLimit'] as num).toDouble() : null,
    );
  }

  factory PartyModel.fromMap(Map<String, dynamic> data, String id) {
    return PartyModel(
      id: id,
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      type: PartyType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => PartyType.customer,
      ),
      balance: (data['balance'] ?? 0.0).toDouble(),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] is Timestamp
              ? (data['createdAt'] as Timestamp).toDate()
              : DateTime.parse(data['createdAt'].toString()))
          : DateTime.now(),
      companyName: data['companyName'],
      address: data['address'],
      gstNumber: data['gstNumber'],
      creditLimit: data['creditLimit'] != null ? (data['creditLimit'] as num).toDouble() : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'phone': phone,
      'type': type.name,
      'balance': balance,
      'createdAt': Timestamp.fromDate(createdAt),
      'companyName': companyName,
      'address': address,
      'gstNumber': gstNumber,
      'creditLimit': creditLimit,
    };
  }
}
