enum TickerItemKind {
  bloodDonation,
  moneyDonation,
  post,
}

/// Privacy-safe ticker entry returned by `GET /donations/recent-ticker`.
class RecentDonorTickerItem {
  const RecentDonorTickerItem({
    required this.id,
    required this.kind,
    required this.donorName,
    this.bloodType,
    this.city,
    this.snippet,
    this.donatedAt,
  });

  final int id;
  final TickerItemKind kind;
  final String donorName;
  final String? bloodType;
  final String? city;
  final String? snippet;
  final DateTime? donatedAt;

  factory RecentDonorTickerItem.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? 0;
    final rawName = (json['donorName'] as String?)?.trim() ?? '';
    final rawBlood = (json['bloodType'] as String?)?.trim();
    final rawCity = (json['city'] as String?)?.trim();
    final rawSnippet = (json['snippet'] as String?)?.trim();
    final rawDate = json['donatedAt'] as String?;
    final rawKind = (json['kind'] as String?)?.trim().toLowerCase();

    final kind = switch (rawKind) {
      'money_donation' => TickerItemKind.moneyDonation,
      'post' => TickerItemKind.post,
      'blood_donation' => TickerItemKind.bloodDonation,
      _ =>
        (rawBlood != null && rawBlood.isNotEmpty)
            ? TickerItemKind.bloodDonation
            : TickerItemKind.moneyDonation,
    };

    return RecentDonorTickerItem(
      id: parsedId,
      kind: kind,
      donorName: rawName.isEmpty ? 'متبرع كريم' : rawName,
      bloodType: (rawBlood == null || rawBlood.isEmpty) ? null : rawBlood,
      city: (rawCity == null || rawCity.isEmpty) ? null : rawCity,
      snippet: (rawSnippet == null || rawSnippet.isEmpty) ? null : rawSnippet,
      donatedAt: rawDate == null ? null : DateTime.tryParse(rawDate)?.toLocal(),
    );
  }
}
