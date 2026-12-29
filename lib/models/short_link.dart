class ShortLink {
  const ShortLink({
    required this.id,
    required this.shortUrl,
    required this.originalUrl,
    required this.host,
    required this.createdAt,
    this.customSuffix,
    this.logStats = false,
  });

  final String id;
  final String shortUrl;
  final String originalUrl;
  final String host;
  final DateTime createdAt;
  final String? customSuffix;
  final bool logStats;

  factory ShortLink.create({
    required String shortUrl,
    required String originalUrl,
    required String host,
    DateTime? createdAt,
    String? customSuffix,
    bool logStats = false,
  }) {
    final now = createdAt ?? DateTime.now();
    return ShortLink(
      id: '${now.microsecondsSinceEpoch}_${shortUrl.hashCode}',
      shortUrl: shortUrl,
      originalUrl: originalUrl,
      host: host,
      createdAt: now,
      customSuffix: customSuffix,
      logStats: logStats,
    );
  }

  /// 短链末尾的唯一码，例如 https://v.gd/R709K6 -> R709K6
  String get code {
    final uri = Uri.tryParse(shortUrl);
    if (uri == null || uri.pathSegments.isEmpty) return shortUrl;
    return uri.pathSegments.last;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'shortUrl': shortUrl,
        'originalUrl': originalUrl,
        'host': host,
        'createdAt': createdAt.toIso8601String(),
        'customSuffix': customSuffix,
        'logStats': logStats,
      };

  factory ShortLink.fromJson(Map<String, dynamic> json) {
    return ShortLink(
      id: (json['id'] ?? '').toString(),
      shortUrl: (json['shortUrl'] ?? '').toString(),
      originalUrl: (json['originalUrl'] ?? '').toString(),
      host: (json['host'] ?? 'v.gd').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      customSuffix: json['customSuffix']?.toString(),
      logStats: json['logStats'] == true,
    );
  }
}
