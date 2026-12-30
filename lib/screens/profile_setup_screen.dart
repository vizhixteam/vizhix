import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../data/profile_service.dart';
import '../theme/app_colors.dart';
import '../data/follow_repository.dart';

enum _UsernameState { idle, invalid, checking, available, taken, error }

class ProfileSetupScreen extends StatefulWidget {
  /// isNew: first setup after sign-up. false: editing later.
  final bool isNew;
  const ProfileSetupScreen({super.key, required this.isNew});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _picker = ImagePicker();

  bool _loading = true;
  bool _saving = false;
  String? _error;

  String? _savedAvatarUrl;
  String? _googleAvatarUrl;
  Uint8List? _pickedAvatar;

  String? _originalUsername;
  _UsernameState _usernameState = _UsernameState.idle;
  Timer? _debounce;

  bool get _canSave =>
      !_saving &&
      _nameController.text.trim().isNotEmpty &&
      _usernameState == _UsernameState.available;

  @override
  void initState() {
    super.initState();
    _usernameController.addListener(_onUsernameChanged);
    _nameController.addListener(() => setState(() {}));
    _prefill();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _nameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _prefill() async {
    final p = await ProfileService().loadMine();
    if (!mounted) return;
    _originalUsername = p?.username;
    _nameController.text = p?.displayName ?? '';
    _usernameController.text = p?.username ?? '';
    setState(() {
      _savedAvatarUrl = p?.avatarUrl;
      _googleAvatarUrl = p?.googleAvatarUrl;
      _loading = false;
    });
  }

  // ---------- Username check while typing ----------

  void _onUsernameChanged() {
    final value = _usernameController.text.trim().toLowerCase();
    _debounce?.cancel();

    if (value.isEmpty) {
      _setUsername(_UsernameState.idle);
    } else if (!ProfileService.isValidUsername(value)) {
      _setUsername(_UsernameState.invalid);
    } else if (value == _originalUsername) {
      _setUsername(_UsernameState.available);
    } else {
      _setUsername(_UsernameState.checking);
      _debounce = Timer(
        const Duration(milliseconds: 400),
        () => _checkAvailability(value),
      );
    }
  }

  Future<void> _checkAvailability(String value) async {
    try {
      final free = await ProfileService().isUsernameAvailable(value);
      if (!mounted || value != _usernameController.text.trim().toLowerCase()) {
        return;
      }
      _setUsername(free ? _UsernameState.available : _UsernameState.taken);
    } catch (_) {
      if (!mounted) return;
      _setUsername(_UsernameState.error);
    }
  }

  void _setUsername(_UsernameState state) {
    if (mounted) setState(() => _usernameState = state);
  }

  // ---------- Photo ----------

  Future<void> _pickFromGallery() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() => _pickedAvatar = bytes);
  }

  void _useGooglePhoto() {
    setState(() {
      _pickedAvatar = null;
      _savedAvatarUrl = _googleAvatarUrl;
    });
  }

  void _showPhotoOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              _PhotoOption(
                icon: Icons.photo_library_outlined,
                label: 'Choose from gallery',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickFromGallery();
                },
              ),
              if (_googleAvatarUrl != null)
                _PhotoOption(
                  icon: Icons.account_circle_outlined,
                  label: 'Use my Google photo',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _useGooglePhoto();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  ImageProvider? get _avatarImage {
    if (_pickedAvatar != null) return MemoryImage(_pickedAvatar!);
    if (_savedAvatarUrl != null) return NetworkImage(_savedAvatarUrl!);
    return null;
  }

  // ---------- Save ----------

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final name = _nameController.text.trim();
    final username = _usernameController.text.trim().toLowerCase();

    if (name.isEmpty) {
      setState(() => _error = 'Enter your display name.');
      return;
    }
    if (_usernameState != _UsernameState.available) {
      setState(() => _error = 'Choose a username that is available.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      String? avatarUrl = _savedAvatarUrl;
      if (_pickedAvatar != null) {
        avatarUrl = await ProfileService().uploadAvatar(_pickedAvatar!);
      }
      await ProfileService().save(
        username: username,
        displayName: name,
        avatarUrl: avatarUrl,
      );
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // ---------- UI helpers ----------

  InputDecoration _decoration({
    required IconData icon,
    required String hint,
    Widget? suffix,
  }) {
    final radius = BorderRadius.circular(14);
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.mutedText, fontSize: 15),
      prefixIcon: Icon(icon, size: 19, color: AppColors.secondaryText),
      suffixIcon: suffix,
      counterText: '', // Hides clunky 12/40 counters for a cleaner look
      filled: true,
      fillColor: AppColors.surface,
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  Widget? _usernameSuffix() {
    switch (_usernameState) {
      case _UsernameState.checking:
        return const Padding(
          padding: EdgeInsets.all(14),
          child: SizedBox(
            width: 15,
            height: 15,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      case _UsernameState.available:
        return Icon(
          Icons.check_circle_rounded,
          color: AppColors.success,
          size: 20,
        );
      case _UsernameState.taken:
      case _UsernameState.invalid:
        return const Icon(
          Icons.cancel_rounded,
          color: Colors.redAccent,
          size: 20,
        );
      case _UsernameState.error:
        return const Icon(
          Icons.wifi_off_rounded,
          color: Colors.orangeAccent,
          size: 20,
        );
      case _UsernameState.idle:
        return null;
    }
  }

  String get _statusText {
    final typed = _usernameController.text.trim().toLowerCase();
    if (_usernameState == _UsernameState.available &&
        typed == _originalUsername) {
      return 'This is your current username';
    }
    return switch (_usernameState) {
      _UsernameState.idle => '3–20 letters, numbers, or underscores',
      _UsernameState.invalid => 'Use 3–20 letters, numbers, or underscores',
      _UsernameState.checking => 'Checking availability…',
      _UsernameState.available => 'Username is available',
      _UsernameState.taken => 'Username is already taken',
      _UsernameState.error => "Couldn't verify right now",
    };
  }

  Color get _statusColor => switch (_usernameState) {
    _UsernameState.available => AppColors.success,
    _UsernameState.invalid || _UsernameState.taken => Colors.redAccent,
    _UsernameState.error => Colors.orangeAccent,
    _ => AppColors.mutedText,
  };

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.secondaryText,
        ),
      ),
    );
  }

  Widget _avatar() {
    final image = _avatarImage;
    return GestureDetector(
      onTap: _saving ? null : _showPhotoOptions,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primary,
                      AppColors.primary.withValues(alpha: 0.3),
                    ],
                  ),
                ),
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.elevatedSurface,
                  backgroundImage: image,
                  child: image == null
                      ? Icon(
                          Icons.person_rounded,
                          size: 42,
                          color: AppColors.secondaryText,
                        )
                      : null,
                ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 2.5),
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Change photo',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBox(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.redAccent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Colors.redAccent,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.redAccent, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton() {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: FilledButton(
        onPressed: _canSave ? _save : null,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          disabledBackgroundColor: AppColors.surface,
          foregroundColor: AppColors.pureWhite,
          disabledForegroundColor: AppColors.mutedText,
          elevation: 0,
          shape: const StadiumBorder(),
        ),
        child: _saving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                widget.isNew ? 'Get Started' : 'Save Changes',
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !widget.isNew,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          automaticallyImplyLeading: !widget.isNew,
          centerTitle: true,
          title: Text(
            widget.isNew ? 'Create Profile' : 'Edit Profile',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.background,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.isNew) ...[
                      const Text(
                        'Welcome to Novics',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pick a name and handle so readers know who you are.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    Center(child: _avatar()),
                    const SizedBox(height: 28),
                    _fieldLabel('Display name'),
                    TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      maxLength: 40,
                      style: const TextStyle(fontSize: 15),
                      decoration: _decoration(
                        icon: Icons.badge_outlined,
                        hint: 'e.g. Ajis Rakshan',
                      ),
                    ),
                    const SizedBox(height: 18),
                    _fieldLabel('Username'),
                    TextField(
                      controller: _usernameController,
                      autocorrect: false,
                      enableSuggestions: false,
                      maxLength: 20,
                      style: const TextStyle(fontSize: 15),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp('[a-zA-Z0-9_]'),
                        ),
                      ],
                      decoration: _decoration(
                        icon: Icons.alternate_email_rounded,
                        hint: 'novel_fan',
                        suffix: _usernameSuffix(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 4),
                      child: Text(
                        _statusText,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: _statusColor,
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 18),
                      _errorBox(_error!),
                    ],
                    const SizedBox(height: 28),
                    _actionButton(),
                  ],
                ),
              ),
      ),
    );
  }
}

class _PhotoOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PhotoOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary, size: 22),
      title: Text(
        label,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onTap: onTap,
    );
  }
}
