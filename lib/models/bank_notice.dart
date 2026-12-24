/// A notification the banking app showed on this phone, kept as it came.
class BankNotice {
  const BankNotice({
    required this.id,
    required this.title,
    required this.text,
    required this.postedAt,
    this.bank = '',
  });

  final String id;
  final String title;
  final String text;
  final DateTime postedAt;

  /// The bank whose app showed it; empty when the phone does not name one.
  final String bank;

  factory BankNotice.fromJson(Map<String, dynamic> json) => BankNotice(
        id: json['id'] as String,
        title: (json['title'] as String?) ?? '',
        text: (json['text'] as String?) ?? '',
        bank: (json['bank'] as String?) ?? '',
        postedAt: DateTime.fromMillisecondsSinceEpoch(
            (json['postedAt'] as num?)?.toInt() ?? 0),
      );
}
