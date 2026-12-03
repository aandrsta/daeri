import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const _zodiacOptions = [
    'aries ♈',
    'taurus ♉',
    'gemini ♊',
    'cancer ♋',
    'leo ♌',
    'virgo ♍',
    'libra ♎',
    'scorpio ♏',
    'sagittarius ♐',
    'capricorn ♑',
    'aquarius ♒',
    'pisces ♓',
  ];

  static const _hobbyPresets = [
    'journaling',
    'reading',
    'matcha hunting',
    'gaming',
    'photography',
    'cooking',
    'baking',
    'drawing',
    'walking',
    'pilates',
    'watching movies',
    'crochet',
  ];

  static const _interestPresets = [
    'skincare',
    'stationery',
    'lo-fi playlists',
    'pharmacy notes',
    'fashion',
    'travel',
    'coffee',
    'anime',
    'design',
    'cats',
    'self-care',
    'interior',
  ];

  late final TextEditingController _nameCtrl;
  late final TextEditingController _daetagCtrl;
  late final TextEditingController _bioCtrl;
  final _customHobbyCtrl = TextEditingController();
  final _customInterestCtrl = TextEditingController();
  final _musicCtrl = TextEditingController();

  late String _birthday;
  late String _zodiac;
  late String _avatarEmoji;
  late int _avatarEmojiColorValue;
  late String _photoPath;
  late List<String> _hobbies;
  late List<String> _interests;
  late List<String> _musicInterests;

  // Pastel color options for the emoji badge background
  static const _badgeColors = [
    Color(0xFFF2C4CE), // dusty rose
    Color(0xFFC9B8E8), // lavender
    Color(0xFFB5C9B7), // sage
    Color(0xFFC2DCF0), // sky
    Color(0xFFFFE5A0), // warm yellow
    Color(0xFFFFC2D4), // soft pink
    Color(0xFFFFD6B8), // peach
    Color(0xFFB8DDB8), // mint
  ];

  @override
  void initState() {
    super.initState();
    final s = context.read<SettingsProvider>();
    _nameCtrl = TextEditingController(text: s.displayName);
    _daetagCtrl = TextEditingController(text: s.nickname);
    _bioCtrl = TextEditingController(text: s.bio);
    _birthday = s.birthday;
    _zodiac = s.zodiac;
    _avatarEmoji = s.avatarEmoji;
    _avatarEmojiColorValue = s.avatarEmojiColorValue;
    _photoPath = s.avatarImagePath;
    _hobbies = List<String>.from(s.hobbies);
    _interests = List<String>.from(s.interests);
    _musicInterests = List<String>.from(s.musicInterests);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _daetagCtrl.dispose();
    _bioCtrl.dispose();
    _customHobbyCtrl.dispose();
    _customInterestCtrl.dispose();
    _musicCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 92,
    );
    if (picked == null || !mounted) return;

    final croppedPath = await ProfilePhotoCropper.crop(context, picked.path);
    if (croppedPath != null && mounted) {
      setState(() => _photoPath = croppedPath);
    }
  }

  Future<void> _cropExistingPhoto() async {
    if (_photoPath.isEmpty || !File(_photoPath).existsSync()) return;
    final croppedPath = await ProfilePhotoCropper.crop(context, _photoPath);
    if (croppedPath != null && mounted) {
      setState(() => _photoPath = croppedPath);
    }
  }

  Future<void> _confirmRemovePhoto() async {
    final confirmed = await showDaeriConfirmDialog(
      context,
      title: 'Remove profile photo?',
      message: 'Your profile will fall back to your initial avatar.',
      confirmLabel: 'Remove',
    );
    if (confirmed && mounted) {
      setState(() => _photoPath = '');
      DaeriToast.show(
        context,
        message: 'Photo removed',
        type: DaeriToastType.info,
      );
    }
  }

  Future<void> _pickBirthday() async {
    final initial = DateTime.tryParse(_birthday) ?? DateTime(2002, 5, 14);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      final formatted = DateFormat('yyyy-MM-dd').format(picked);
      setState(() {
        _birthday = formatted;
        _zodiac = SettingsProvider.getZodiacFromBirthday(formatted);
      });
    }
  }

  void _toggleItem(List<String> list, String value) {
    setState(() {
      if (list.contains(value)) {
        list.remove(value);
      } else {
        list.add(value);
      }
    });
  }

  void _addCustom(TextEditingController ctrl, List<String> target) {
    final val = ctrl.text.trim();
    if (val.isEmpty) return;
    setState(() {
      if (!target.contains(val)) {
        target.add(val);
      }
      ctrl.clear();
    });
  }

  Future<void> _save() async {
    await context.read<SettingsProvider>().updateProfile(
      displayName: _nameCtrl.text.trim().isEmpty
          ? 'Dini'
          : _nameCtrl.text.trim(),
      nickname: _daetagCtrl.text.trim().isEmpty
          ? '@dini.diary'
          : _daetagCtrl.text.trim(),
      avatarEmoji: _avatarEmoji,
      avatarEmojiColorValue: _avatarEmojiColorValue,
      avatarImagePath: _photoPath,
      birthday: _birthday,
      zodiac: _zodiac,
      bio: _bioCtrl.text.trim(),
      hobbies: _hobbies,
      interests: _interests,
      musicInterests: _musicInterests,
    );
    if (mounted) {
      DaeriToast.show(context, message: 'Profile updated ✨');
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = _photoPath.isNotEmpty && File(_photoPath).existsSync();
    final allHobbies = {..._hobbyPresets, ..._hobbies}.toList();
    final allInterests = {..._interestPresets, ..._interests}.toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('edit profile'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                shape: const StadiumBorder(),
              ),
              child: const Text('save'),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo & Basic Info
            DaeriCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [AppColors.dustyRose, AppColors.lavender],
                          ),
                          border: Border.all(
                            color: AppColors.dustyRose,
                            width: 2,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: hasPhoto
                            ? Image.file(File(_photoPath), fit: BoxFit.cover)
                            : Center(
                                child: Text(
                                  (_nameCtrl.text.trim().isEmpty
                                          ? 'D'
                                          : _nameCtrl.text.trim()[0])
                                      .toUpperCase(),
                                  style: AppTextStyles.displayMedium.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ElevatedButton.icon(
                              onPressed: _pickPhoto,
                              icon: const Icon(
                                CupertinoIcons.camera_fill,
                                size: 16,
                              ),
                              label: Text(
                                hasPhoto ? 'change photo' : 'upload photo',
                              ),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                              ),
                            ),
                            if (hasPhoto) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _cropExistingPhoto,
                                      icon: const Icon(
                                        CupertinoIcons.crop,
                                        size: 15,
                                      ),
                                      label: const Text('crop'),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 8,
                                        ),
                                        side: BorderSide(
                                          color: AppColors.error.withAlpha(90),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _confirmRemovePhoto,
                                      icon: const Icon(
                                        CupertinoIcons.trash,
                                        size: 15,
                                        color: AppColors.error,
                                      ),
                                      label: const Text(
                                        'remove',
                                        style: TextStyle(
                                          color: AppColors.error,
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 8,
                                        ),
                                        side: BorderSide(
                                          color: AppColors.error.withAlpha(90),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text('profile emoji', style: AppTextStyles.labelLarge),
                      const Spacer(),
                      InkWell(
                        onTap: () => EmojiPickerSheet.show(
                          context,
                          onEmojiSelected: (emoji) {
                            setState(() => _avatarEmoji = emoji);
                            Navigator.of(context).pop();
                          },
                        ),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Color(_avatarEmojiColorValue),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Color(_avatarEmojiColorValue)
                                  .withAlpha(180),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _avatarEmoji,
                                style: const TextStyle(fontSize: 22),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'change',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Color picker for emoji badge bg
                  Text('badge color', style: AppTextStyles.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children: _badgeColors.map((c) {
                      final selected = _avatarEmojiColorValue == c.toARGB32();
                      return GestureDetector(
                        onTap: () => setState(
                          () => _avatarEmojiColorValue = c.toARGB32(),
                        ),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: selected
                                ? Border.all(
                                    color: AppColors.textPrimary,
                                    width: 2.5,
                                  )
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _nameCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'name'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _daetagCtrl,
                    decoration: const InputDecoration(labelText: 'daetag'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: _pickBirthday,
                          borderRadius: BorderRadius.circular(16),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'birthday',
                              suffixIcon: Icon(CupertinoIcons.gift, size: 18),
                            ),
                            child: Text(
                              _birthday.isEmpty ? 'Select date' : _birthday,
                              style: AppTextStyles.bodyLarge,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _zodiacOptions.contains(_zodiac)
                              ? _zodiac
                              : null,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'zodiac',
                          ),
                          items: _zodiacOptions
                              .map(
                                (z) => DropdownMenuItem(
                                  value: z,
                                  child: Text(
                                    z,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _zodiac = val);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _bioCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'bio',
                      hintText: 'write a little something about yourself...',
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Hobbies (Selectable Pills)
            DaeriCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🌷 hobbies', style: AppTextStyles.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Tap pills to select or add your own.',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: allHobbies.map((item) {
                      final selected = _hobbies.contains(item);
                      return _SelectablePill(
                        label: item,
                        selected: selected,
                        activeColor: AppColors.dustyRose,
                        activeTextColor: AppColors.textPrimary,
                        onTap: () => _toggleItem(_hobbies, item),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _customHobbyCtrl,
                          onSubmitted: (_) =>
                              _addCustom(_customHobbyCtrl, _hobbies),
                          decoration: const InputDecoration(
                            hintText: 'add custom hobby...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => _addCustom(_customHobbyCtrl, _hobbies),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        child: const Text('add'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Interests (Selectable Pills)
            DaeriCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('✨ interests', style: AppTextStyles.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'pick things you enjoy or care about.',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: allInterests.map((item) {
                      final selected = _interests.contains(item);
                      return _SelectablePill(
                        label: item,
                        selected: selected,
                        activeColor: AppColors.lavender,
                        activeTextColor: AppColors.textPrimary,
                        onTap: () => _toggleItem(_interests, item),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _customInterestCtrl,
                          onSubmitted: (_) =>
                              _addCustom(_customInterestCtrl, _interests),
                          decoration: const InputDecoration(
                            hintText: 'add custom interest...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () =>
                            _addCustom(_customInterestCtrl, _interests),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        child: const Text('add'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Music Interest (Free-text custom input)
            DaeriCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🎵 music interest', style: AppTextStyles.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'type your favorite artists, songs, or genres.',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _musicCtrl,
                          onSubmitted: (_) =>
                              _addCustom(_musicCtrl, _musicInterests),
                          decoration: const InputDecoration(
                            hintText: 'e.g. laufey, niki, city pop...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () =>
                            _addCustom(_musicCtrl, _musicInterests),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        child: const Text('add'),
                      ),
                    ],
                  ),
                  if (_musicInterests.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _musicInterests
                          .map(
                            (m) => Chip(
                              label: Text('🎧 $m'),
                              backgroundColor: AppColors.sky.withAlpha(110),
                              deleteIcon: const Icon(
                                Icons.close_rounded,
                                size: 16,
                              ),
                              onDeleted: () =>
                                  setState(() => _musicInterests.remove(m)),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectablePill extends StatelessWidget {
  const _SelectablePill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.activeTextColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final Color activeTextColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? activeColor.withAlpha(170) : AppColors.scaffoldBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? activeColor : AppColors.divider,
            width: 1.3,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              const Icon(
                Icons.check_rounded,
                size: 14,
                color: AppColors.textPrimary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                color: selected ? activeTextColor : AppColors.textSecondary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
