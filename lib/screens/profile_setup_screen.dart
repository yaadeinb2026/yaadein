import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import '../widgets/custom_button.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key, this.isEditing = false});

  final bool isEditing;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _flatController = TextEditingController();
  final _societyController = TextEditingController();
  final _stateController = TextEditingController();
  final _countryController = TextEditingController(text: 'India');
  final _pincodeController = TextEditingController();
  final _emailController = TextEditingController();
  final _imagePicker = ImagePicker();

  DateTime? _dateOfBirth;
  String? _gender;
  XFile? _photo;
  Uint8List? _photoBytes;
  bool _removeExistingPhoto = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    _nameController.text = profile.name;
    _flatController.text = profile.flat;
    _societyController.text = profile.society;
    _stateController.text = profile.state;
    _countryController.text = profile.country.isEmpty
        ? 'India'
        : profile.country;
    _pincodeController.text = profile.pincode;
    _emailController.text = profile.email ?? '';
    _dateOfBirth = profile.dateOfBirth;
    _gender = profile.gender;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _flatController.dispose();
    _societyController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    _pincodeController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _selectPhoto() async {
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        if (mounted) {
          setState(() {
            _photo = photo;
            _photoBytes = bytes;
            _removeExistingPhoto = false;
          });
        }
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not select photo: $error')));
    }
  }

  Future<void> _selectDateOfBirth() async {
    final today = DateTime.now();
    final firstDate = DateTime(1900);
    final suggestedDate = DateTime(today.year - 18, today.month, today.day);
    final currentDate = _dateOfBirth;
    final initialDate = currentDate == null || currentDate.isAfter(today)
        ? suggestedDate
        : currentDate.isBefore(firstDate)
        ? firstDate
        : currentDate;
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: today,
    );
    if (date != null && mounted) setState(() => _dateOfBirth = date);
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.user;
    if (user == null) return;
    final saved = await authProvider.saveProfile(
      UserProfile(
        uid: user.id,
        mobileNumber: user.phoneNumber,
        name: _nameController.text.trim(),
        flat: _flatController.text,
        society: _societyController.text,
        state: _stateController.text,
        country: _countryController.text,
        pincode: _pincodeController.text,
        dateOfBirth: _dateOfBirth,
        gender: _gender,
        photoUrl: authProvider.profile?.photoUrl,
        email: _emailController.text,
      ),
      photo: _photo,
      removePhoto: _removeExistingPhoto,
    );
    if (saved && widget.isEditing && mounted) {
      authProvider.cancelProfileEdit();
      Navigator.of(context).pop();
    }
  }

  void _cancelEditing() {
    context.read<AuthProvider>().cancelProfileEdit();
    Navigator.of(context).pop();
  }

  String get _formattedDate => _dateOfBirth == null
      ? ''
      : '${_dateOfBirth!.day.toString().padLeft(2, '0')}/'
            '${_dateOfBirth!.month.toString().padLeft(2, '0')}/'
            '${_dateOfBirth!.year}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;
    final saving = authProvider.status == AuthStatus.savingProfile ||
        authProvider.status == AuthStatus.updatingProfile;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: widget.isEditing
            ? IconButton(
                tooltip: 'Cancel editing',
                onPressed: saving
                    ? null
                    : _cancelEditing,
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        title: Text(widget.isEditing ? 'Edit profile' : 'Complete your profile'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                widget.isEditing
                    ? 'Update your profile information'
                    : 'Tell us a little about yourself',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Your verified mobile number is used to secure your account.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 42,
                      backgroundImage: _photoBytes != null
                          ? MemoryImage(_photoBytes!)
                          : _removeExistingPhoto ||
                                authProvider.profile?.photoUrl == null
                          ? null
                          : NetworkImage(authProvider.profile!.photoUrl!),
                      child: _photoBytes == null &&
                              (_removeExistingPhoto ||
                                  authProvider.profile?.photoUrl == null)
                          ? const Icon(Icons.person, size: 42)
                          : null,
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: saving ? null : _selectPhoto,
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(
                            _photo == null ? 'Choose photo' : 'Replace photo',
                          ),
                        ),
                        if (_photo != null)
                          TextButton.icon(
                            onPressed: saving
                                ? null
                                : () => setState(() {
                                    _photo = null;
                                    _photoBytes = null;
                                  }),
                            icon: const Icon(Icons.undo),
                            label: const Text('Undo selection'),
                          )
                        else if (authProvider.profile?.photoUrl != null &&
                            !_removeExistingPhoto)
                          TextButton.icon(
                            onPressed: saving
                                ? null
                                : () => setState(
                                    () => _removeExistingPhoto = true,
                                  ),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Remove photo'),
                          )
                        else if (_removeExistingPhoto)
                          TextButton.icon(
                            onPressed: saving
                                ? null
                                : () => setState(
                                    () => _removeExistingPhoto = false,
                                  ),
                            icon: const Icon(Icons.undo),
                            label: const Text('Undo removal'),
                          ),
                      ],
                    ),
                    Text(
                      'Optional · JPEG, PNG or WebP · up to 5 MB',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _textField(
                controller: _nameController,
                label: 'Full name *',
                textCapitalization: TextCapitalization.words,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Name is required'
                    : null,
              ),
              const SizedBox(height: 12),
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Verified mobile number *',
                  border: OutlineInputBorder(),
                ),
                child: Text(user?.phoneNumber ?? ''),
              ),
              const SizedBox(height: 20),
              Text('Address (optional)', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              _textField(controller: _flatController, label: 'Flat / House'),
              const SizedBox(height: 12),
              _textField(
                controller: _societyController,
                label: 'Society / Building',
              ),
              const SizedBox(height: 12),
              _textField(
                controller: _stateController,
                label: 'State',
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 12),
              _textField(
                controller: _countryController,
                label: 'Country',
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 12),
              _textField(
                controller: _pincodeController,
                label: 'Pincode',
                keyboardType: TextInputType.number,
                validator: (value) {
                  final pincode = value?.trim() ?? '';
                  if (pincode.isNotEmpty &&
                      !RegExp(r'^\d{6}$').hasMatch(pincode)) {
                    return 'Enter a valid 6-digit pincode';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              Text(
                'More about you (optional)',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: saving ? null : _selectDateOfBirth,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(
                  _dateOfBirth == null
                      ? 'Date of birth'
                      : 'Date of birth: $_formattedDate',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _gender,
                decoration: const InputDecoration(
                  labelText: 'Gender',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'Female', child: Text('Female')),
                  DropdownMenuItem(value: 'Male', child: Text('Male')),
                  DropdownMenuItem(
                    value: 'Non-binary',
                    child: Text('Non-binary'),
                  ),
                  DropdownMenuItem(
                    value: 'Prefer not to say',
                    child: Text('Prefer not to say'),
                  ),
                ],
                onChanged: saving
                    ? null
                    : (value) => setState(() => _gender = value),
              ),
              const SizedBox(height: 12),
              _textField(
                controller: _emailController,
                label: 'Email address',
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isNotEmpty &&
                      !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              if (authProvider.errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  authProvider.errorMessage!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              CustomButton(
                text: saving
                    ? (widget.isEditing ? 'Saving Changes...' : 'Saving Profile...')
                    : (widget.isEditing ? 'Save Changes' : 'Save Profile'),
                icon: Icons.check_circle_outline,
                isLoading: saving,
                onPressed: saving ? null : _saveProfile,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: context.read<AuthProvider>().status != AuthStatus.savingProfile &&
          context.read<AuthProvider>().status != AuthStatus.updatingProfile,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: validator,
    );
  }
}

class ProfileLoadErrorScreen extends StatelessWidget {
  const ProfileLoadErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_outlined,
                size: 48,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              const Text('Could not load your profile'),
              const SizedBox(height: 8),
              Text(
                authProvider.errorMessage ??
                    'Check your connection and try again.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: authProvider.retryProfileLoad,
                child: const Text('Try again'),
              ),
              TextButton(
                onPressed: authProvider.logout,
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
