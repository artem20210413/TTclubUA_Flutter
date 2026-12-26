import '../../../../Helpers/ImageUrl.dart';
import '../Quiz/CarQuizDto.dart';

int _toInt(dynamic value) => _toIntOrNull(value) ?? 0;

int? _toIntOrNull(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('${value ?? ''}');

Map<String, dynamic> _toMap(dynamic value) =>
    value is Map<String, dynamic> ? value : const {};

List<T> _toList<T>(dynamic value, T Function(Map<String, dynamic>) fromJson) =>
    (value is List ? value : const [])
        .whereType<Map<String, dynamic>>()
        .map(fromJson)
        .toList();

/// Поле `data` відповіді `GET /api/mention/stats`. Місця й порядок рахує сервер.
class MentionRatingDto {
  final MentionRatingMeDto me;
  final List<RatingPlaceDto> hunters;
  final List<RatingPlaceDto> cars;

  const MentionRatingDto({
    required this.me,
    required this.hunters,
    required this.cars,
  });

  factory MentionRatingDto.fromJson(Map<String, dynamic> json) =>
      MentionRatingDto(
        me: MentionRatingMeDto.fromJson(_toMap(json['me'])),
        hunters: _toList(json['hunters'], RatingPlaceDto.fromHuntersJson),
        cars: _toList(json['cars'], RatingPlaceDto.fromCarsJson),
      );
}

class MentionRatingMeDto {
  final int sent;
  final int uniqueCars;
  final int received;

  /// null — за період ще немає фа-фа.
  final int? place;

  const MentionRatingMeDto({
    required this.sent,
    required this.uniqueCars,
    required this.received,
    required this.place,
  });

  factory MentionRatingMeDto.fromJson(Map<String, dynamic> json) =>
      MentionRatingMeDto(
        sent: _toInt(json['sent']),
        uniqueCars: _toInt(json['unique_cars']),
        received: _toInt(json['received']),
        place: _toIntOrNull(json['place']),
      );
}

/// Учасник або авто в рейтингу.
class RatingEntryDto {
  /// Мисливець або власник авто: чий профіль відкривати.
  final QuizUserDto user;

  /// null — це рядок мисливця.
  final RatingCarDto? car;

  const RatingEntryDto({required this.user, this.car});

  String get title => car?.title ?? user.name;
}

class RatingCarDto {
  final int id;

  /// Модель і покоління: «TTS MK2».
  final String name;

  /// null — в авто немає номера.
  final String? plate;
  final String imageUrl;

  const RatingCarDto({
    required this.id,
    required this.name,
    required this.plate,
    required this.imageUrl,
  });

  String get title => plate ?? name;

  factory RatingCarDto.fromJson(Map<String, dynamic> json) {
    final plate = json['license_plate']?.toString() ?? '';
    return RatingCarDto(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      plate: plate.isEmpty ? null : plate,
      imageUrl: absolutizeImageUrl(json['image']?.toString()) ?? '',
    );
  }
}

/// Одне з перших місць. За однакового результату на ньому кілька учасників.
class RatingPlaceDto {
  final int place;

  /// Різних авто в мисливця або скільки разів зловили авто.
  final int value;

  /// Скільки їх на місці всього; у [entries] лише перші.
  final int count;

  /// Тут я або моє авто, навіть якщо в [entries] мене немає.
  final bool isMine;
  final List<RatingEntryDto> entries;

  const RatingPlaceDto({
    required this.place,
    required this.value,
    required this.count,
    required this.isMine,
    required this.entries,
  });

  factory RatingPlaceDto.fromHuntersJson(Map<String, dynamic> json) =>
      RatingPlaceDto(
        place: _toInt(json['place']),
        value: _toInt(json['unique_cars']),
        count: _toInt(json['users_count']),
        isMine: json['is_mine'] == true,
        entries: _toList(json['users'],
            (user) => RatingEntryDto(user: QuizUserDto.fromJson(user))),
      );

  factory RatingPlaceDto.fromCarsJson(Map<String, dynamic> json) =>
      RatingPlaceDto(
        place: _toInt(json['place']),
        value: _toInt(json['count']),
        count: _toInt(json['cars_count']),
        isMine: json['is_mine'] == true,
        entries: _toList(
          json['cars'],
          (car) => RatingEntryDto(
            user: QuizUserDto.fromJson(_toMap(car['user'])),
            car: RatingCarDto.fromJson(car),
          ),
        ),
      );
}

/// Рядок повного списку.
class RatingRowDto {
  final int place;
  final RatingEntryDto entry;
  final int value;

  /// Усього фа-фа мисливця; null для авто.
  final int? total;

  const RatingRowDto({
    required this.place,
    required this.entry,
    required this.value,
    this.total,
  });

  /// За ним прибираємо повтори, коли список зсунувся між сторінками.
  int get id => entry.car?.id ?? entry.user.id;

  factory RatingRowDto.fromJson(Map<String, dynamic> json) {
    final isCar = json['car'] is Map<String, dynamic>;
    return RatingRowDto(
      place: _toInt(json['place']),
      entry: RatingEntryDto(
        user: QuizUserDto.fromJson(_toMap(json['user'])),
        car: isCar ? RatingCarDto.fromJson(json['car']) : null,
      ),
      value: _toInt(json[isCar ? 'count' : 'unique_cars']),
      total: isCar ? null : _toInt(json['total']),
    );
  }
}

/// Сторінка повного списку мисливців або авто.
class RatingRowsPageDto {
  final List<RatingRowDto> rows;
  final bool hasMore;

  const RatingRowsPageDto({required this.rows, required this.hasMore});

  factory RatingRowsPageDto.fromJson(Map<String, dynamic> json) {
    final meta = _toMap(json['meta']);
    final rows = _toList(json['data'], RatingRowDto.fromJson);
    return RatingRowsPageDto(
      rows: rows,
      hasMore: rows.isNotEmpty &&
          _toInt(meta['current_page']) < _toInt(meta['last_page']),
    );
  }
}
