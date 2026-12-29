/// 短链服务定义。只使用 v.gd（API：create.php / forward.php）。
/// 自定义后缀规则：5-30 位字母、数字或下划线。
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

  static const all = <ShortenerService>[vgd];

  static ShortenerService fromHost(String host) => vgd;

  @override
  String toString() => label;
}
