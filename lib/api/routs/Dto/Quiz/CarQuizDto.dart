import '../../../../Helpers/ImageUrl.dart';

const String _kDefaultAvatarFileName = 'default/profile_picture.webp';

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

/// Поле `data` відповідей `GET /api/car-quiz` і `POST …/answer`.
class CarQuizDto {
  /// null — сьогодні загадки немає.
  final QuizDto? quiz;
  final QuizMeDto me;

  const CarQuizDto({required this.quiz, required this.me});

  factory CarQuizDto.fromJson(Map<String, dynamic> json) => CarQuizDto(
        quiz: json['quiz'] is Map<String, dynamic>
            ? QuizDto.fromJson(json['quiz'])
            : null,
        me: QuizMeDto.fromJson(_toMap(json['me'])),
      );
}

class QuizDto {
  final int id;

  /// Коли з'явиться наступна загадка, у місцевому часі телефона.
  final DateTime? closesAt;
  final String imageUrl;
  final int pointsFirst;
  final int pointsCorrect;

  /// Порядок від сервера, однаковий для всіх.
  final List<QuizOptionDto> options;

  /// null — учасник ще не відповів.
  final QuizResultDto? result;

  const QuizDto({
    required this.id,
    required this.closesAt,
    required this.imageUrl,
    required this.pointsFirst,
    required this.pointsCorrect,
    required this.options,
    required this.result,
  });

  factory QuizDto.fromJson(Map<String, dynamic> json) => QuizDto(
        id: _toInt(json['id']),
        closesAt: DateTime.tryParse('${json['closes_at']}')?.toLocal(),
        imageUrl: absolutizeImageUrl(json['image_url']?.toString()) ?? '',
        pointsFirst: _toInt(json['points_first']),
        pointsCorrect: _toInt(json['points_correct']),
        options: _toList(json['options'], QuizOptionDto.fromJson),
        result: json['result'] is Map<String, dynamic>
            ? QuizResultDto.fromJson(json['result'])
            : null,
      );
}

class QuizOptionDto {
  final int id;
  final String name;

  const QuizOptionDto({required this.id, required this.name});

  factory QuizOptionDto.fromJson(Map<String, dynamic> json) => QuizOptionDto(
        id: _toInt(json['id']),
        name: json['name']?.toString() ?? '',
      );
}

class QuizResultDto {
  final bool isCorrect;
  final int points;
  final bool isFirst;
  final int selectedUserId;

  /// Власник і авто — null, якщо запис видалили.
  final QuizUserDto? owner;
  final String? carTitle;
  final String? licensePlate;
  final int answeredCount;
  final int correctCount;

  const QuizResultDto({
    required this.isCorrect,
    required this.points,
    required this.isFirst,
    required this.selectedUserId,
    required this.owner,
    required this.carTitle,
    required this.licensePlate,
    required this.answeredCount,
    required this.correctCount,
  });

  factory QuizResultDto.fromJson(Map<String, dynamic> json) {
    final car = _toMap(json['car']);
    return QuizResultDto(
      isCorrect: json['is_correct'] == true,
      points: _toInt(json['points']),
      isFirst: json['is_first'] == true,
      selectedUserId: _toInt(json['selected_user_id']),
      owner: QuizUserDto.fromJsonOrNull(json['owner']),
      carTitle: car['title']?.toString(),
      licensePlate: car['license_plate']?.toString(),
      answeredCount: _toInt(json['answered_count']),
      correctCount: _toInt(json['correct_count']),
    );
  }
}

/// Свій рахунок за поточний місяць; [streak] — за всі дні.
class QuizMeDto {
  final int points;

  /// null — цього місяця ще не грав.
  final int? place;
  final int streak;

  const QuizMeDto({
    required this.points,
    required this.place,
    required this.streak,
  });

  factory QuizMeDto.fromJson(Map<String, dynamic> json) => QuizMeDto(
        points: _toInt(json['points']),
        place: _toIntOrNull(json['place']),
        streak: _toInt(json['streak']),
      );
}

class QuizUserDto {
  final int id;
  final String name;

  /// null — власного фото немає, показуємо літеру.
  final String? profileImage;

  const QuizUserDto({required this.id, required this.name, this.profileImage});

  factory QuizUserDto.fromJson(Map<String, dynamic> json) {
    final image = absolutizeImageUrl(json['profile_image']?.toString());
    return QuizUserDto(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      profileImage:
          image?.endsWith(_kDefaultAvatarFileName) == true ? null : image,
    );
  }

  static QuizUserDto? fromJsonOrNull(dynamic json) =>
      json is Map<String, dynamic> ? QuizUserDto.fromJson(json) : null;
}

/// Рядок таблиці. [place] рахує сервер: за однакових чисел місце спільне.
class QuizRowDto {
  final int? place;
  final QuizUserDto user;

  /// Число праворуч: бали, спроби, дні або рази.
  final int? value;

  const QuizRowDto({this.place, required this.user, this.value});

  static List<QuizRowDto> listFromJson(dynamic json, String valueKey) =>
      _toList(
        json,
        (row) => QuizRowDto(
          place: _toInt(row['place']),
          user: QuizUserDto.fromJson(_toMap(row['user'])),
          value: _toInt(row[valueKey]),
        ),
      );
}

/// Поле `data` відповіді `GET /api/car-quiz/stats`.
class QuizStatsDto {
  final int answeredToday;
  final int correctToday;
  final QuizUserDto? firstToday;

  /// Усі, хто вгадав сьогодні, разом із першим.
  final List<QuizUserDto> guessedToday;
  final List<QuizRowDto> topPoints;
  final List<QuizRowDto> topTries;
  final List<QuizRowDto> lastMonth;
  final List<QuizRowDto> bestStreaks;
  final List<QuizRowDto> mostFirst;
  final int myPoints;

  /// null — цього місяця ще не грав.
  final int? myPlace;
  final int myTotalPoints;
  final int myFirstCount;
  final int myCorrect;
  final int myPercent;
  final int myStreak;
  final int myBestStreak;

  const QuizStatsDto({
    required this.answeredToday,
    required this.correctToday,
    required this.firstToday,
    required this.guessedToday,
    required this.topPoints,
    required this.topTries,
    required this.lastMonth,
    required this.bestStreaks,
    required this.mostFirst,
    required this.myPoints,
    required this.myPlace,
    required this.myTotalPoints,
    required this.myFirstCount,
    required this.myCorrect,
    required this.myPercent,
    required this.myStreak,
    required this.myBestStreak,
  });

  factory QuizStatsDto.fromJson(Map<String, dynamic> json) {
    final today = _toMap(json['today']);
    final my = _toMap(json['my']);
    return QuizStatsDto(
      answeredToday: _toInt(today['answered_count']),
      correctToday: _toInt(today['correct_count']),
      firstToday: QuizUserDto.fromJsonOrNull(today['first']),
      guessedToday: _toList(today['correct'], QuizUserDto.fromJson),
      topPoints: QuizRowDto.listFromJson(json['top_points'], 'points'),
      topTries: QuizRowDto.listFromJson(json['top_tries'], 'tries'),
      lastMonth: QuizRowDto.listFromJson(json['last_month'], 'points'),
      bestStreaks: QuizRowDto.listFromJson(json['best_streaks'], 'streak'),
      mostFirst: QuizRowDto.listFromJson(json['most_first'], 'count'),
      myPoints: _toInt(my['points']),
      myPlace: _toIntOrNull(my['place']),
      myTotalPoints: _toInt(my['total_points']),
      myFirstCount: _toInt(my['first_count']),
      myCorrect: _toInt(my['correct']),
      myPercent: _toInt(my['percent']),
      myStreak: _toInt(my['streak']),
      myBestStreak: _toInt(my['best_streak']),
    );
  }
}
