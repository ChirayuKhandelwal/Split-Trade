import '../entities/party.dart';

abstract class IPartyRepository {
  Future<List<Party>> getParties();
  Future<void> addParty(Party party);
  Future<void> updateParty(Party party);
  Future<void> deleteParty(String partyId);
}
