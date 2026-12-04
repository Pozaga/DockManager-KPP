import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../blocs/profile/profile_bloc.dart';
import '../../blocs/profile/profile_event.dart';
import '../../blocs/profile/profile_state.dart';
import '../../blocs/storage/storage_bloc.dart';
import '../../blocs/storage/storage_event.dart';
import '../../blocs/storage/storage_state.dart';
import '../../core/config/app_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../services/analytics_service.dart';
import '../../services/crashlytics_service.dart';
import '../../services/preferences_service.dart';
import 'change_password_screen.dart';

class ProfileScreen extends StatefulWidget {
  final Function(ThemeMode)? onThemeModeChanged;
  final ThemeMode currentThemeMode;

  const ProfileScreen({
    super.key,
    this.onThemeModeChanged,
    this.currentThemeMode = ThemeMode.light,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const int _maxAvatarBytes = 5 * 1024 * 1024; // 5 МБ (FR10)

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  String? _photoUrl;
  late String _selectedTheme;
  bool _isLoading = false;

  static const List<String> _presetAvatars = [
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150',
    'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150',
    'https://images.unsplash.com/photo-1580489944761-15a19d654956?w=150',
    'https://images.unsplash.com/photo-1570295999919-56ceb5ecca61?w=150',
  ];

  @override
  void initState() {
    super.initState();
    AnalyticsService().logScreenView('ProfileScreen');

    final profileState = context.read<ProfileBloc>().state;
    String initialName = 'Користувач';
    String initialEmail = '';

    if (profileState is ProfileLoaded) {
      initialName = profileState.displayName;
      initialEmail = profileState.email;
      _photoUrl = profileState.photoUrl;
    }

    _nameController = TextEditingController(text: initialName);
    _emailController = TextEditingController(text: initialEmail);

    final prefs = context.read<PreferencesService>();
    final mode = prefs.getThemeMode();
    if (mode == ThemeMode.dark) {
      _selectedTheme = 'dark';
    } else if (mode == ThemeMode.light) {
      _selectedTheme = 'light';
    } else {
      _selectedTheme = 'system';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadAvatar() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png'],
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();

    if (!mounted) return;
    if (bytes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не вдалося зчитати зображення.'),
          backgroundColor: AppColors.statusExpired,
        ),
      );
      return;
    }

    if (bytes.length > _maxAvatarBytes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Розмір фото перевищує 5 МБ (FR10).'),
          backgroundColor: AppColors.statusExpired,
        ),
      );
      return;
    }

    final ext = (picked.extension ?? 'jpg').toLowerCase();
    final contentType = ext == 'png' ? 'image/png' : 'image/jpeg';
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'usr_001';

    context.read<StorageBloc>().add(
          UploadAvatarFileEvent(
            userId: uid,
            fileName: picked.name,
            bytes: bytes,
            contentType: contentType,
          ),
        );
  }

  void _openAvatarSelectionDialog() {
    final customUrlController = TextEditingController(text: _photoUrl ?? '');
    String tempPreviewUrl = _photoUrl ?? '';

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            return BlocListener<StorageBloc, StorageState>(
              listener: (ctx, storageState) {
                if (storageState is StorageAvatarUploadSuccess) {
                  setDialogState(() {
                    tempPreviewUrl = storageState.downloadUrl;
                    customUrlController.text = storageState.downloadUrl;
                  });
                } else if (storageState is StorageError) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text(storageState.message),
                      backgroundColor: AppColors.statusExpired,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: AlertDialog(
                title: const Text('Зміна фото профілю'),
                backgroundColor:
                    isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                content: SizedBox(
                  width: 440,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: CircleAvatar(
                            radius: 46,
                            backgroundColor:
                                AppColors.primaryLight.withValues(alpha: 0.2),
                            backgroundImage: tempPreviewUrl.isNotEmpty
                                ? CachedNetworkImageProvider(tempPreviewUrl)
                                : null,
                            child: tempPreviewUrl.isEmpty
                                ? const Icon(Icons.person,
                                    size: 48, color: AppColors.primary)
                                : null,
                          ),
                        ),
                        const SizedBox(height: 14),
                        BlocBuilder<StorageBloc, StorageState>(
                          builder: (context, storageState) {
                            final isUploading =
                                storageState is StorageUploading;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: isUploading
                                      ? null
                                      : _pickAndUploadAvatar,
                                  icon: const Icon(
                                      Icons.cloud_upload_outlined,
                                      size: 18),
                                  label: Text(isUploading
                                      ? 'Завантаження у хмару...'
                                      : 'Завантажити фото з пристрою (до 5 МБ)'),
                                ),
                                if (isUploading) ...[
                                  const SizedBox(height: 8),
                                  LinearProgressIndicator(
                                    value: storageState.progress > 0
                                        ? storageState.progress
                                        : null,
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Або оберіть із готових аватарів:',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: _presetAvatars.map((url) {
                            final isSelected = tempPreviewUrl == url;
                            return GestureDetector(
                              onTap: () {
                                setDialogState(() {
                                  tempPreviewUrl = url;
                                  customUrlController.text = url;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    width: 2.5,
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 24,
                                  backgroundImage:
                                      CachedNetworkImageProvider(url),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Або введіть власне посилання на зображення:',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: customUrlController,
                          decoration: InputDecoration(
                            hintText: 'https://example.com/avatar.jpg',
                            prefixIcon: const Icon(Icons.link, size: 20),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.refresh, size: 20),
                              tooltip: 'Оновити попередній перегляд',
                              onPressed: () {
                                setDialogState(() {
                                  tempPreviewUrl =
                                      customUrlController.text.trim();
                                });
                              },
                            ),
                          ),
                          onChanged: (val) {
                            setDialogState(() {
                              tempPreviewUrl = val.trim();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Скасувати'),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary),
                    onPressed: () {
                      final trimmedUrl = tempPreviewUrl.trim();
                      final newPhotoUrl =
                          trimmedUrl.isEmpty ? null : trimmedUrl;
                      setState(() {
                        _photoUrl = newPhotoUrl;
                        _isLoading = true;
                      });
                      Navigator.of(dialogContext).pop();
                      this.context.read<ProfileBloc>().add(
                            UpdateProfileDataEvent(
                              displayName: _nameController.text.trim(),
                              photoUrl: newPhotoUrl,
                            ),
                          );
                    },
                    child: const Text('Застосувати',
                        style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _handleSaveProfile() {
    setState(() {
      _isLoading = true;
    });

    context.read<ProfileBloc>().add(
          UpdateProfileDataEvent(
            displayName: _nameController.text.trim(),
            photoUrl: _photoUrl,
          ),
        );
  }

  void _handleThemeChange(String theme) {
    setState(() {
      _selectedTheme = theme;
    });

    ThemeMode mode;
    switch (theme) {
      case 'dark':
        mode = ThemeMode.dark;
        break;
      case 'light':
        mode = ThemeMode.light;
        break;
      default:
        mode = ThemeMode.system;
    }

    widget.onThemeModeChanged?.call(mode);
    context.read<PreferencesService>().setThemeMode(mode);
    context.read<ProfileBloc>().add(ChangeThemeModeEvent(mode));
  }

  Future<void> _handleSendAnalyticsEvent() async {
    await AnalyticsService().logEvent(
      name: 'lab6_firestore_storage_test',
      parameters: {
        'firestore_active': 'true',
        'event_time': DateTime.now().toIso8601String(),
      },
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Подію надіслано до Firebase Analytics!'),
        backgroundColor: AppColors.statusActive,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleGenerateCrashlyticsError() async {
    await CrashlyticsService().generateTestError();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'Тестову помилку згенеровано та передано в Sentry.io / Crashlytics!'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Вийти з акаунта?'),
        content:
            const Text('Ви впевнені, що бажаєте вийти з облікового запису?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Скасувати'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.statusExpired),
            onPressed: () {
              Navigator.of(context).pop();
              context.read<AuthBloc>().add(const SignOutSubmitted());
            },
            child: const Text('Вийти', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 800;

    return BlocConsumer<ProfileBloc, ProfileState>(
      listener: (context, state) {
        if (state is ProfileActionSuccess) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.statusActive,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (state is ProfileError) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.statusExpired,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (state is ProfileLoaded) {
          _nameController.text = state.displayName;
          _emailController.text = state.email;
          _photoUrl = state.photoUrl;
        }
      },
      builder: (context, state) {
        Widget avatarCard = Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 54,
                backgroundColor: AppColors.primaryLight.withValues(alpha: 0.2),
                backgroundImage: _photoUrl != null && _photoUrl!.isNotEmpty
                    ? CachedNetworkImageProvider(_photoUrl!)
                    : null,
                child: _photoUrl == null || _photoUrl!.isEmpty
                    ? Text(
                        _nameController.text.isNotEmpty
                            ? _nameController.text[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 16),
              Text(
                _nameController.text,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _emailController.text,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 16),
              CustomButton(
                text: 'Змінити фото',
                icon: Icons.camera_alt_outlined,
                variant: ButtonVariant.secondary,
                onPressed: _openAvatarSelectionDialog,
              ),
            ],
          ),
        );

        Widget formCard = Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Особисті дані',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 20),
              CustomTextField(
                label: 'Ім\'я',
                controller: _nameController,
                hintText: 'Олена Ковальчук',
                prefixIcon: Icons.person_outline,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Електронна пошта',
                controller: _emailController,
                hintText: 'olena@example.com',
                prefixIcon: Icons.email_outlined,
                readOnly: true,
                helperText:
                    'Пошту прив\'язано до Firebase Authentication і не можна змінити',
              ),
              const SizedBox(height: 24),
              Text(
                'Тема оформлення (SharedPreferences + Firestore)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'light',
                    icon: Icon(Icons.light_mode_outlined),
                    label: Text('Світла'),
                  ),
                  ButtonSegment(
                    value: 'dark',
                    icon: Icon(Icons.dark_mode_outlined),
                    label: Text('Темна'),
                  ),
                  ButtonSegment(
                    value: 'system',
                    icon: Icon(Icons.settings_brightness_outlined),
                    label: Text('Системна'),
                  ),
                ],
                selected: {_selectedTheme},
                onSelectionChanged: (set) => _handleThemeChange(set.first),
              ),
              const SizedBox(height: 24),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    const Icon(Icons.lock_reset_outlined, color: AppColors.primary),
                title: const Text('Змінити пароль'),
                subtitle: const Text(
                    'Оновлення пароля вашого облікового запису (FR10)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ChangePasswordScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.statusExpired,
                      side: const BorderSide(color: AppColors.statusExpired),
                    ),
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Вийти'),
                    onPressed: _handleLogout,
                  ),
                  CustomButton(
                    text: 'Зберегти зміни',
                    icon: Icons.save_outlined,
                    variant: ButtonVariant.primary,
                    isLoading: _isLoading,
                    onPressed: _handleSaveProfile,
                  ),
                ],
              ),
            ],
          ),
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Профіль користувача',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Керування особистими даними, темою та безпекою акаунта (FR10).',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (isDesktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 2, child: avatarCard),
                        const SizedBox(width: 24),
                        Expanded(flex: 3, child: formCard),
                      ],
                    )
                  else
                    Column(
                      children: [
                        avatarCard,
                        const SizedBox(height: 20),
                        formCard,
                      ],
                    ),
                  const SizedBox(height: 24),
                  Builder(
                    builder: (context) {
                      final config = AppConfig.current;
                      return Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.surfaceDark
                              : AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? AppColors.borderDark
                                : AppColors.borderLight,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Середовище виконання та діагностика',
                                  style: TextStyle(
                                      fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: config.isDev
                                        ? Colors.deepOrange.shade600
                                        : AppColors.statusActive,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    config.environmentLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'APP_ENV: ${config.appEnv}  •  APP_NAME: ${config.appName}  •  '
                              'ENABLE_LOGGING: ${config.enableLogging}  •  '
                              'SENTRY_TRACES_SAMPLE_RATE: ${config.sentryTracesSampleRate}\n'
                              'API_BASE_URL: ${config.apiBaseUrl}',
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.5,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                              ),
                            ),
                            if (config.enableLogging) ...[
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  ElevatedButton.icon(
                                    onPressed: _handleSendAnalyticsEvent,
                                    icon: const Icon(Icons.analytics_outlined,
                                        size: 18),
                                    label: const Text('Тестова подія Analytics'),
                                  ),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.statusExpiring,
                                      foregroundColor: Colors.black87,
                                    ),
                                    onPressed: _handleGenerateCrashlyticsError,
                                    icon: const Icon(Icons.bug_report_outlined,
                                        size: 18),
                                    label: const Text('Тест Sentry / Crashlytics'),
                                  ),
                                ],
                              ),
                            ] else ...[
                              const SizedBox(height: 8),
                              Text(
                                'Діагностичне логування та тестові кнопки вимкнено в production-збірці.',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                  color: isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
