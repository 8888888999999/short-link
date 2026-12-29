/// 支持的短链服务。is.gd 与 v.gd 共用同一套 API（create.php / forward.php），
/// 区别只在域名。自定义后缀规则：5-30 位字母、数字或下划线。
class ShortenerService {
  const ShortenerService({
    required this.label,
    required this.host,
    required this.customMinLength,
    required this.customMaxLength,
  });

  final String label;
  final String host;
  final int customMinLength;
  final int customMaxLength;

  static const vgd = ShortenerService(
    label: 'v.gd',
    host: 'v.gd',
    customMinLength: 5,
    customMaxLength: 30,
  );

  static const isgd = ShortenerService(
    label: 'is.gd',
    host: 'is.gd',
    customMinLength: 5,
    customMaxLength: 30,
  );

  static const all = <ShortenerService>[vgd, isgd];

  static ShortenerService fromHost(String host) {
    for (final s in all) {
      if (s.host == host) return s;
    }
    return vgd;
  }

  @override
  String toString() => label;
}
