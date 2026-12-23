/// Порядок блоків головного екрана.
///
/// Спершу ключі з відповіді сервера ([serverKeys]) у їхньому порядку, потім
/// відомі застосунку ключі, яких у відповіді немає, у порядку [knownKeys].
/// Невідомі ключі пропускаються, дублікатів у результаті немає.
List<String> orderHomeBlocks(
  Iterable<String> serverKeys,
  List<String> knownKeys,
) {
  final known = knownKeys.toSet();
  return {...serverKeys.where(known.contains), ...knownKeys}.toList();
}
