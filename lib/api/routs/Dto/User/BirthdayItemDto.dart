import '../../../../Helpers/ImageUrl.dart';

const String _kDefaultAvatarFileName = 'default/profile_picture.webp';

int _toInt(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('${value ?? ''}') ?? 0;

/// Один іменинник з `GET /api/home/birthdays`.
class BirthdayItemDto {
  final int id;
  final String name;
  final String? profileImage;

  /// "dd.mm" без року, з ведучими нулями. 29.02 у невисокосний рік — "01.03".
  final String birthday;
  final int daysUntil;
  final bool isToday;

  const BirthdayItemDto({
    required this.id,
    required this.name,
    this.profileImage,
    required this.birthday,
    required this.daysUntil,
    required this.isToday,
  });

  /// Бекенд замість null віддає URL дефолтної картинки — тоді показуємо літеру.
  bool get hasDefaultAvatar =>
      profileImage == null ||
      profileImage!.isEmpty ||
      profileImage!.endsWith(_kDefaultAvatarFileName);

  factory BirthdayItemDto.fromJson(Map<String, dynamic> json) {
    return BirthdayItemDto(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      profileImage: absolutizeImageUrl(json['profile_image']?.toString()),
      birthday: json['birthday']?.toString() ?? '',
      daysUntil: _toInt(json['days_until']),
      isToday: json['is_today'] == true,
    );
  }
}

/// Поле `data` відповіді `GET /api/home/birthdays`.
class HomeBirthdaysDto {
  final int days;

  /// Повна кількість іменинників; [items] — не більше 50 з них.
  final int total;

  /// Уже в потрібному порядку: спершу найближчі, при рівному дні — за іменем.
  final List<BirthdayItemDto> items;

  const HomeBirthdaysDto({
    required this.days,
    required this.total,
    required this.items,
  });

  factory HomeBirthdaysDto.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = (rawItems is List ? rawItems : const [])
        .whereType<Map<String, dynamic>>()
        .map(BirthdayItemDto.fromJson)
        .toList();
    final total = _toInt(json['total']);

    return HomeBirthdaysDto(
      days: _toInt(json['days']),
      total: total < items.length ? items.length : total,
      items: items,
    );
  }
}
