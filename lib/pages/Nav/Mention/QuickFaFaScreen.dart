import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../../../Services/FaFaPhoto.dart';
import '../../../Services/FaFaService.dart';
import '../../../Storage/Cache/AccentColorCache.dart';
import '../../../Storage/Search/CarSearchDto.dart';
import '../../../components/SvgIcon.dart';
import '../../../components/TTLoading.dart';
import '../../../components/TTNeumorphicBox.dart';
import '../../../components/buttons/CircleButton.dart';
import '../../../components/buttons/GlowingButton.dart';
import '../../../components/card/CarCompactRow.dart';
import '../../../components/generalModule.dart';
import '../../../components/inputs/BigTextInput.dart';
import '../../../components/inputs/PhotoPickerInput.dart';
import '../../../components/viewers/ZoomablePhoto.dart';
import '../../../config/LoadingTypeConfig.dart';
import '../../../config/default.dart';

/// Швидка «Фа-Фа»: одразу стандартна камера телефона, потім номер, який
/// видно на знімку. Якщо камеру закрили, можна обрати фото або йти без нього.
class QuickFaFaScreen extends StatefulWidget {
  const QuickFaFaScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => const QuickFaFaScreen(),
        ),
      );

  @override
  State<QuickFaFaScreen> createState() => _QuickFaFaScreenState();
}

class _QuickFaFaScreenState extends State<QuickFaFaScreen> {
  static const _maxLength = 12;
  static const _minPhotoHeight = 160.0;

  /// Сповіщення вище поля номера та «ФА-ФА», щоб можна було одразу повторити.
  static const _messageInset = EdgeInsets.fromLTRB(16, 5, 16, 92);

  final _number = TextEditingController();
  final _text = TextEditingController();

  /// Перший крок: звідки взяти фото.
  bool _isChoosing = true;

  /// Відкрита камера або галерея.
  bool _isPicking = false;
  Object? _photoError;
  XFile? _photo;

  /// Знімок зробили тут, тож файл наш і його треба прибрати. Обране з
  /// галереї не чіпаємо.
  bool _isOwnPhoto = false;

  /// Номер останнього запиту: пізні відповіді на попередні не показуємо.
  int _searchId = 0;
  bool _isSearching = false;

  /// null — для цього номера ще не шукали.
  List<CarSearchDto>? _cars;
  bool _isListOpen = false;
  CarSearchDto? _selected;

  bool _isKeyboardOpen = false;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _isPicking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isPicking = false;
      if (mounted) _getPhoto(fromCamera: true);
    });
  }

  @override
  void dispose() {
    _deleteOwnPhoto();
    _number.dispose();
    _text.dispose();
    super.dispose();
  }

  void _deleteOwnPhoto() {
    final photo = _photo;
    if (photo == null || !_isOwnPhoto) return;
    File(photo.path).delete().then((_) {}, onError: (_) {});
  }

  Future<void> _getPhoto({required bool fromCamera}) async {
    if (_isPicking) return;
    setState(() {
      _isPicking = true;
      _photoError = null;
    });
    XFile? photo;
    Object? error;
    try {
      photo = await (fromCamera ? FaFaPhoto.take() : FaFaPhoto.pick());
    } catch (e) {
      print('QuickFaFaScreen photo: $e');
      error = e;
    }
    if (!mounted) return;
    if (photo != null) _deleteOwnPhoto();
    setState(() {
      _isPicking = false;
      _photoError = error;
      if (photo != null) {
        _photo = photo;
        _isOwnPhoto = fromCamera;
        _isChoosing = false;
      }
    });
    if (error != null && !_isChoosing) {
      MessageModule(context, FaFaPhoto.errorText(error), MessageType.error);
    }
  }

  // ---------- номер і пошук ----------

  /// Старий результат до зміненого номера вже не належить.
  void _onNumberChanged() => setState(() {
        _searchId++;
        _isSearching = false;
        _cars = null;
        _isListOpen = false;
      });

  Future<void> _search() async {
    final query = _number.text.trim();
    if (query.isEmpty) return;
    _onNumberChanged();
    final id = _searchId;
    setState(() => _isSearching = true);

    List<CarSearchDto>? cars;
    try {
      cars = await FaFaService.searchCars(query);
    } catch (e) {
      print('QuickFaFaScreen search: $e');
    }
    if (!mounted || id != _searchId) return;

    setState(() {
      _isSearching = false;
      _cars = cars;
      _isListOpen = cars != null && cars.length > 1;
      if (cars?.length == 1) _select(cars!.first);
    });
    if (cars == null) {
      MessageModule(
          context,
          'Не вдалося знайти. Перевірте зв’язок і спробуйте ще раз',
          MessageType.error);
    } else if (cars.isEmpty) {
      MessageModule(
          context, 'Ця ТТ ще не в гаражі...', MessageType.information);
    }
  }

  void _select(CarSearchDto car) => setState(() {
        _selected = car;
      });

  void _editNumber() => setState(() {
        _selected = null;
        _isListOpen = false;
      });

  /// Обрали не те авто: назад до списку, а якщо знайшлось лише одне —
  /// до номера. Знімок і текст лишаються.
  void _changeCar() {
    _editNumber();
    if ((_cars?.length ?? 0) > 1) setState(() => _isListOpen = true);
  }

  // ---------- відправлення ----------

  Future<void> _send() async {
    final car = _selected;
    if (car == null || _isSending) return;

    if (LoadingTypeConfig.hasFaFA) {
      FocusScope.of(context).unfocus();
      setState(() {
        _isSending = true;
      });
      final error = await FaFaService.send(
          carId: car.id, text: _text.text.trim(), photo: _photo);
      if (!mounted) return;
      setState(() => _isSending = false);
      if (error != null) {
        MessageModule(context, error, MessageType.error);
        return;
      }
    }

    MessageModule(context, 'Вітання передано', MessageType.success);
    Navigator.pop(context);
  }

  Future<void> _close() async {
    if (_isSending) return;
    if (_photo != null || _text.text.trim().isNotEmpty) {
      final isConfirmed = await _confirmClose();
      if (isConfirmed != true || !mounted) return;
    }
    Navigator.pop(context);
  }

  Future<bool?> _confirmClose() {
    final accentColor = AccentColorCache.accentColor;
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: TTColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                'Закрити без відправки?',
                textAlign: TextAlign.center,
                style: TTTextStyle.title18,
              ),
              const SizedBox(height: 8),
              const Text(
                '«Фа-Фа» ще не надіслано',
                textAlign: TextAlign.center,
                style: TTTextStyle.subtitle,
              ),
              const SizedBox(height: 24),
              GlowingButton(
                text: 'Залишитись',
                width: double.infinity,
                colorGrowing: accentColor,
                onPressed: () => Navigator.pop(context, false),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: TTColors.text_secondary,
                ),
                child: Text('Закрити',
                    style: TTTextStyle.subtitle.copyWith(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- вигляд ----------

  @override
  Widget build(BuildContext context) {
    // Тут, над Scaffold: нижче в MediaQuery клавіатури вже немає.
    _isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final messages = floatingMessagesTheme(Theme.of(context));
    return PopScope(
      // Усе вирішує _close: запитати чи закрити.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Theme(
          data: messages.copyWith(
            snackBarTheme:
                messages.snackBarTheme.copyWith(insetPadding: _messageInset),
          ),
          child: Scaffold(
            backgroundColor: TTColors.background,
            body: SafeArea(
              child: _isChoosing
                  ? _buildChoice()
                  : _photo == null
                      ? _buildWithoutPhoto()
                      : _buildNumberStep(_photo!),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChoice() {
    final error = _photoError;
    return Stack(
      children: [
        Positioned(
          top: 8,
          left: 8,
          child: _photoButton(const Icon(Icons.close), 'Закрити', _close),
        ),
        // Поки відкривається камера, кнопки лише блимнули б.
        if (_isPicking)
          const TTLoading()
        else
          Align(
            alignment: Alignment.bottomCenter,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 64, 24, 16),
              child: Column(
                children: [
                  if (error != null) ...[
                    Text(
                      FaFaPhoto.errorText(error),
                      textAlign: TextAlign.center,
                      style: TTTextStyle.title18,
                    ),
                    const SizedBox(height: 24),
                  ],
                  _choice(const SvgIcon('assets/svg/camera.svg', size: 32),
                      'Зняти', () => _getPhoto(fromCamera: true),
                      isPrimary: true),
                  _choice(const SvgIcon('assets/svg/image_add.svg', size: 26),
                      'Обрати з галереї', () => _getPhoto(fromCamera: false)),
                  _choice(
                      const Icon(Icons.arrow_forward_rounded, size: 26),
                      'Продовжити без фото',
                      () => setState(() => _isChoosing = false)),
                  if (error != null && FaFaPhoto.isAccessDenied(error))
                    _choice(const Icon(Icons.settings_outlined, size: 26),
                        'Відкрити налаштування', Geolocator.openAppSettings),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _choice(Widget icon, String text, VoidCallback onTap,
          {bool isPrimary = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: SizedBox(
          width: double.infinity,
          height: 64,
          child: FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              backgroundColor:
                  isPrimary ? Colors.white : const Color(0xFF2C2E31),
              foregroundColor: isPrimary ? Colors.black : Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              textStyle: TTTextStyle.title18,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                icon,
                const SizedBox(width: 12),
                Flexible(child: Text(text, textAlign: TextAlign.center)),
              ],
            ),
          ),
        ),
      );

  /// Без фото: усе внизу, щоб діставати великим пальцем.
  Widget _buildWithoutPhoto() {
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: _isSending ? null : _close,
              tooltip: 'Закрити',
              icon: const Icon(Icons.close, color: TTColors.text),
              constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
            ),
            const Expanded(
              child: Text('Фа-Фа',
                  textAlign: TextAlign.center, style: TTTextStyle.title18),
            ),
            const SizedBox(width: 56),
          ],
        ),
        Expanded(
          child: Container(
            alignment: Alignment.bottomCenter,
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _buildPanel(),
            ),
          ),
        ),
      ],
    );
  }

  /// Номер і те, що під ним: результати, список або обране авто.
  List<Widget> _buildPanel() => [
        // Пишуть текст: місця мало, а номер і так видно на картці авто.
        // Порожнє місце замість if, щоб поле тексту не втратило фокус.
        _selected != null && _isKeyboardOpen
            ? const SizedBox()
            : _buildNumber(),
        if (_selected != null)
          ..._buildSelected(_selected!)
        else if (_isListOpen)
          ..._buildList(_cars!)
        else if (_cars != null && _cars!.isNotEmpty)
          // Повернулись до номера: знайдене ще можна відкрити.
          _textButton(
            'Знайдено: ${_cars!.length}. Показати',
            () => _cars!.length == 1
                ? _select(_cars!.first)
                : setState(() => _isListOpen = true),
          ),
      ];

  Widget _buildNumberStep(XFile photo) {
    return LayoutBuilder(builder: (context, constraints) {
      // З клавіатурою місця мало: важливіші поле та «ФА-ФА».
      final isEditing = _selected == null && !_isListOpen;
      final panelMax = _isKeyboardOpen || isEditing
          ? constraints.maxHeight
          : math.max(constraints.maxHeight / 2,
              constraints.maxHeight - _minPhotoHeight);

      return Column(
        children: [
          Expanded(child: _buildPhoto(photo)),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: panelMax),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _buildPanel(),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildPhoto(XFile photo) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Ключ: після «Перезняти» наближення починається з нуля.
        ZoomablePhoto(key: ValueKey(photo.path), path: photo.path),
        Positioned(
          top: 8,
          left: 8,
          child: _photoButton(const Icon(Icons.close), 'Закрити', _close),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: Row(
            children: [
              _photoButton(
                const SvgIcon('assets/svg/camera-rotate.svg', size: 30),
                'Перезняти',
                () => _getPhoto(fromCamera: true),
              ),
              const SizedBox(width: 8),
              _photoButton(const SvgIcon('assets/svg/image_add.svg', size: 22),
                  'Обрати з галереї', () => _getPhoto(fromCamera: false)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _photoButton(Widget icon, String tooltip, VoidCallback onTap) =>
      IconButton.filled(
        onPressed: _isSending ? null : onTap,
        tooltip: tooltip,
        icon: icon,
        style: IconButton.styleFrom(
          backgroundColor: Colors.black54,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.black26,
          minimumSize: const Size(48, 48),
        ),
      );

  Widget _buildNumber() {
    if (_selected != null || _isListOpen) {
      return Semantics(
        button: true,
        hint: 'Змінити номер',
        child: InkWell(
          onTap: _isSending ? null : _editNumber,
          child: SizedBox(
            height: 52,
            child: Row(
              children: [
                const SizedBox(width: 40),
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(_number.text, style: TTTextStyle.title18),
                    ),
                  ),
                ),
                const SizedBox(
                  width: 40,
                  child: Icon(Icons.edit_outlined, color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Той самий вигляд, що й у пошуку гаража.
    return Row(
      children: [
        Expanded(
          child: TTNeumorphicBox(
            radius: 32,
            padding: const EdgeInsets.only(left: 18, right: 16),
            child: TextField(
              controller: _number,
              autofocus: true,
              maxLength: _maxLength,
              textInputAction: TextInputAction.search,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              style: TTTextStyle.subtitle
                  .copyWith(fontSize: 16, color: TTColors.text),
              cursorColor: TTColors.text,
              decoration: const InputDecoration(
                labelText: 'Номер авто',
                labelStyle: TTTextStyle.subtitle,
                counterText: '',
                border: InputBorder.none,
              ),
              onChanged: (_) => _onNumberChanged(),
              // Клавіатура лишається: якщо нічого не знайдено, номер
              // виправляють одразу.
              onEditingComplete: _search,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Semantics(
          button: true,
          label: 'Знайти',
          onTap: _search,
          child: CircleButton(
            accentColor: AccentColorCache.accentColor,
            iconAsset: 'assets/svg/search.svg',
            padding: EdgeInsets.zero,
            isLoading: _isSearching,
            onTap: _isSearching ? null : _search,
          ),
        ),
      ],
    );
  }

  Widget _textButton(String text, VoidCallback onTap) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 4),
        ),
        child: FittedBox(
          child: Text(text, style: TTTextStyle.title18.copyWith(fontSize: 17)),
        ),
      );

  Widget _hint(String text) => Text(
        text,
        textAlign: TextAlign.center,
        style:
            TTTextStyle.subtitle.copyWith(fontSize: 15, color: Colors.white70),
      );

  List<Widget> _buildList(List<CarSearchDto> cars) => [
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: cars.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) =>
                CarCompactRow(dto: cars[i], onTap: () => _select(cars[i])),
          ),
        ),
        if (cars.length >= FaFaService.pageSize)
          _textButton('Уточніть номер', _editNumber),
      ];

  List<Widget> _buildSelected(CarSearchDto car) {
    final isActive = car.user.active ?? false;
    return [
      Flexible(
        child: SingleChildScrollView(
          child: Column(
            children: [
              CarCompactRow(
                dto: car,
                action: (icon: Icons.swap_horiz_rounded, label: 'Змінити'),
                onTap: _isSending ? null : _changeCar,
              ),
              const SizedBox(height: 10),
              if (isActive)
                AbsorbPointer(
                  absorbing: _isSending,
                  child: Column(
                    children: [
                      BigTextInput(
                        controller: _text,
                        label: 'Текст привітання',
                        hint: 'Знайшов тебе!',
                        minHeight: 48,
                      ),
                      if (_photo == null && !_isKeyboardOpen) ...[
                        const SizedBox(height: 10),
                        TTNeumorphicBox(
                          radius: 32,
                          padding: EdgeInsets.zero,
                          child: SizedBox(
                            height: 150,
                            child: PhotoSourceButtons(
                              onTake: () => _getPhoto(fromCamera: true),
                              onPick: () => _getPhoto(fromCamera: false),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: _hint('! Учасник не бажає бути частиною клубу !'),
                ),
            ],
          ),
        ),
      ),
      if (isActive)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
          child: GlowingButton(
            text: 'ФА-ФА',
            width: double.infinity,
            colorGrowing: AccentColorCache.accentColor,
            isLoading: _isSending,
            onPressed: _send,
          ),
        ),
    ];
  }
}
