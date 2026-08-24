enum PartyType { customer, supplier, both }

class Party {
  final String id;
  final String name;
  final String phone;
  final PartyType type;
  /// Balance: negative means "You Owe Them" (red), positive means "You Get / They Owe You" (green)
  final double balance;
  final DateTime createdAt;

  // Extended optional fields
  final String? companyName;
  final String? address;
  final String? gstNumber;
  final double? creditLimit;

  Party({
    required this.id,
    required this.name,
    required this.phone,
    required this.type,
    required this.balance,
    required this.createdAt,
    this.companyName,
    this.address,
    this.gstNumber,
    this.creditLimit,
  });

  Party copyWith({
    String? id,
    String? name,
    String? phone,
    PartyType? type,
    double? balance,
    DateTime? createdAt,
    String? companyName,
    String? address,
    String? gstNumber,
    double? creditLimit,
  }) {
    return Party(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      createdAt: createdAt ?? this.createdAt,
      companyName: companyName ?? this.companyName,
      address: address ?? this.address,
      gstNumber: gstNumber ?? this.gstNumber,
      creditLimit: creditLimit ?? this.creditLimit,
    );
  }
}
