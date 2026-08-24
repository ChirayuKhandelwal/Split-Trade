import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/party.dart';
import '../../domain/repositories/i_party_repository.dart';
import '../models/party_model.dart';

class FirestorePartyRepository implements IPartyRepository {
  final FirebaseFirestore _firestore;

  final List<Party> _inMemoryParties = [];

  FirestorePartyRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _parties => _firestore.collection('parties');

  @override
  Future<List<Party>> getParties() async {
    try {
      final snapshot = await _parties
          .orderBy('createdAt', descending: true)
          .get()
          .timeout(const Duration(seconds: 4));

      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.map<Party>((doc) => PartyModel.fromFirestore(doc)).toList();
      }
    } catch (_) {}
    return List.from(_inMemoryParties);
  }

  @override
  Future<void> addParty(Party party) async {
    _inMemoryParties.insert(0, party);

    try {
      final model = PartyModel(
        id: party.id,
        name: party.name,
        phone: party.phone,
        type: party.type,
        balance: party.balance,
        createdAt: party.createdAt,
        companyName: party.companyName,
        address: party.address,
        gstNumber: party.gstNumber,
        creditLimit: party.creditLimit,
      );
      await _parties.doc(party.id).set(model.toFirestore()).timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  @override
  Future<void> updateParty(Party party) async {
    final index = _inMemoryParties.indexWhere((p) => p.id == party.id);
    if (index != -1) {
      _inMemoryParties[index] = party;
    }

    try {
      final model = PartyModel(
        id: party.id,
        name: party.name,
        phone: party.phone,
        type: party.type,
        balance: party.balance,
        createdAt: party.createdAt,
        companyName: party.companyName,
        address: party.address,
        gstNumber: party.gstNumber,
        creditLimit: party.creditLimit,
      );
      await _parties.doc(party.id).update(model.toFirestore()).timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  @override
  Future<void> deleteParty(String partyId) async {
    _inMemoryParties.removeWhere((p) => p.id == partyId);
    try {
      await _parties.doc(partyId).delete().timeout(const Duration(seconds: 4));
    } catch (_) {}
  }
}
