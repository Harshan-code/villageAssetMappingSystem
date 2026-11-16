import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth/admin_authenticator.dart';
import '../core/localization/app_localizations.dart';
import '../core/theme/app_colors.dart';
import '../models/admin_profile.dart';
import '../models/enums.dart';
import '../providers/app_state_provider.dart';
import '../widgets/common/app_logo.dart';
import '../widgets/common/dialogs.dart';
import '../widgets/common/language_menu.dart';
import '../widgets/common/metrics.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  AppRole _selected = AppRole.admin;
  AdminProfile _profile = AdminProfile.harshan;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _selectRole(AppRole role) {
    setState(() {
      _selected = role;
      _error = null;
    });
  }

  void _selectProfile(AdminProfile profile) {
    setState(() {
      _profile = profile;
      _error = null;
    });
  }

  void _useDemoPasscode() {
    setState(() {
      _passwordController.text = _profile.demoPassword;
      _error = null;
    });
  }

  Future<void> _continue() async {
    if (_submitting) return;
    final state = context.read<AppState>();
    if (_selected == AppRole.citizen) {
      state.signIn(
        AppRole.citizen,
        name: _nameController.text,
        contact: _contactController.text,
      );
      return;
    }

    setState(() {
      _error = null;
      _submitting = true;
    });

    try {
      final warning = await state.signInAdmin(_profile, _passwordController.text);
      if (!mounted) return;
      if (warning != null) {
        showToast(context, warning, icon: Icons.info_outline_rounded);
      }
    } on AdminAuthException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Sign-in failed. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.softCanvasGradient),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 48).clamp(0, double.infinity),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(
                            child: AppLogo(
                              size: 48,
                              subtitle: 'GOVERNANCE DASHBOARD',
                              textSize: 22,
                            ),
                          ),
                          const SizedBox(height: 28),
                          _LoginCard(
                            selected: _selected,
                            profile: _profile,
                            nameController: _nameController,
                            contactController: _contactController,
                            passwordController: _passwordController,
                            obscurePassword: _obscurePassword,
                            submitting: _submitting,
                            errorMessage: _error,
                            onRoleChanged: _selectRole,
                            onProfileChanged: _selectProfile,
                            onToggleObscure: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            onUseDemoPasscode: _useDemoPasscode,
                            onContinue: _continue,
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Village Asset Map · Panchayat governance workspace',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard({
    required this.selected,
    required this.profile,
    required this.nameController,
    required this.contactController,
    required this.passwordController,
    required this.obscurePassword,
    required this.submitting,
    required this.errorMessage,
    required this.onRoleChanged,
    required this.onProfileChanged,
    required this.onToggleObscure,
    required this.onUseDemoPasscode,
    required this.onContinue,
  });

  final AppRole selected;
  final AdminProfile profile;
  final TextEditingController nameController;
  final TextEditingController contactController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool submitting;
  final String? errorMessage;
  final ValueChanged<AppRole> onRoleChanged;
  final ValueChanged<AdminProfile> onProfileChanged;
  final VoidCallback onToggleObscure;
  final VoidCallback onUseDemoPasscode;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final isAdmin = selected == AppRole.admin;
    final usesSupabaseAuth = context.watch<AppState>().usesSupabaseAuth;
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sign in',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Choose a workspace and verify your credentials.',
                      style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const LanguageMenu(),
            ],
          ),
          const SizedBox(height: 22),
          _WorkspaceSelector(selected: selected, onChanged: onRoleChanged),
          const SizedBox(height: 22),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: isAdmin
                ? _AdminAccess(
                    profile: profile,
                    passwordController: passwordController,
                    obscurePassword: obscurePassword,
                    usesSupabaseAuth: usesSupabaseAuth,
                    onChanged: onProfileChanged,
                    onToggleObscure: onToggleObscure,
                    onUseDemoPasscode: onUseDemoPasscode,
                    onSubmitted: onContinue,
                  )
                : _CitizenAccess(
                    nameController: nameController,
                    contactController: contactController,
                  ),
          ),
          if (isAdmin && errorMessage != null) ...[
            const SizedBox(height: 16),
            _AuthError(message: errorMessage!),
          ],
          const SizedBox(height: 22),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: submitting ? null : onContinue,
              style: FilledButton.styleFrom(
                backgroundColor: isAdmin ? AppColors.indigo : AppColors.emerald,
                disabledBackgroundColor:
                    (isAdmin ? AppColors.indigo : AppColors.emerald)
                        .withValues(alpha: 0.55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (submitting) ...[
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Text(
                    submitting
                        ? 'Verifying credentials…'
                        : isAdmin
                            ? 'Enter Command Center'
                            : 'Enter Citizen Portal',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                  if (!submitting) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 17),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isAdmin && usesSupabaseAuth
                    ? Icons.lock_outline_rounded
                    : Icons.cloud_done_outlined,
                size: 12,
                color: AppColors.inkMuted,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  isAdmin && usesSupabaseAuth
                      ? 'Credentials are verified by Supabase Auth.'
                      : 'Live Supabase sync · local seed fallback keeps the workspace available.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10, color: AppColors.inkMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuthError extends StatelessWidget {
  const _AuthError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.roseSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.rose.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, size: 16, color: AppColors.rose),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 11,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: AppColors.rose,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceSelector extends StatelessWidget {
  const _WorkspaceSelector({required this.selected, required this.onChanged});

  final AppRole selected;
  final ValueChanged<AppRole> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.canvasDeep,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _WorkspaceTab(
              label: 'Admin Command Center',
              icon: Icons.admin_panel_settings_rounded,
              selected: selected == AppRole.admin,
              onTap: () => onChanged(AppRole.admin),
            ),
          ),
          Expanded(
            child: _WorkspaceTab(
              label: 'Citizen Portal',
              icon: Icons.groups_rounded,
              selected: selected == AppRole.citizen,
              onTap: () => onChanged(AppRole.citizen),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceTab extends StatelessWidget {
  const _WorkspaceTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.indigo : AppColors.inkMuted;
    return Material(
      color: selected ? AppColors.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected ? AppColors.border : Colors.transparent,
            ),
            boxShadow: selected ? AppColors.cardShadow : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? AppColors.ink : AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminAccess extends StatelessWidget {
  const _AdminAccess({
    required this.profile,
    required this.passwordController,
    required this.obscurePassword,
    required this.usesSupabaseAuth,
    required this.onChanged,
    required this.onToggleObscure,
    required this.onUseDemoPasscode,
    required this.onSubmitted,
  });

  final AdminProfile profile;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool usesSupabaseAuth;
  final ValueChanged<AdminProfile> onChanged;
  final VoidCallback onToggleObscure;
  final VoidCallback onUseDemoPasscode;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Administrator profile',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: AppColors.inkMuted,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<AdminProfile>(
          initialValue: profile,
          isExpanded: true,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surfaceMuted,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
          icon: const Icon(Icons.expand_more_rounded, size: 19),
          items: AdminProfile.values.map((option) {
            return DropdownMenuItem<AdminProfile>(
              value: option,
              child: Row(
                children: [
                  InitialsAvatar(initials: option.initials, size: 30),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${option.name} · ${option.role}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: passwordController,
          obscureText: obscurePassword,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmitted(),
          decoration: InputDecoration(
            labelText: 'Password',
            hintText: 'Enter your administrator password',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
            suffixIcon: IconButton(
              onPressed: onToggleObscure,
              tooltip: obscurePassword ? 'Show password' : 'Hide password',
              icon: Icon(
                obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (usesSupabaseAuth)
          const Row(
            children: [
              Icon(Icons.verified_user_outlined, size: 13, color: AppColors.emerald),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Verified by Supabase Auth for this profile.',
                  style: TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
                ),
              ),
            ],
          )
        else
          Row(
            children: [
              const Icon(Icons.shield_outlined, size: 13, color: AppColors.indigo),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Offline demo security — passcode required.',
                  style: TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
                ),
              ),
              TextButton(
                onPressed: onUseDemoPasscode,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(0, 28),
                ),
                child: const Text(
                  'Use demo passcode',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.indigoMist,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.indigoSoft),
          ),
          child: Row(
            children: [
              const Icon(Icons.verified_user_outlined, size: 15, color: AppColors.indigo),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${profile.name} · ${profile.role}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.indigoDeep,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CitizenAccess extends StatelessWidget {
  const _CitizenAccess({
    required this.nameController,
    required this.contactController,
  });

  final TextEditingController nameController;
  final TextEditingController contactController;

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: nameController,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: locale.t('citizenName'),
            hintText: locale.t('citizenNameHint'),
            prefixIcon: const Icon(Icons.person_outline_rounded, size: 18),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: contactController,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: locale.t('contactNumber'),
            hintText: '+91 98XXX XXXXX',
            prefixIcon: const Icon(Icons.phone_outlined, size: 18),
          ),
        ),
        const SizedBox(height: 10),
        const Row(
          children: [
            Icon(Icons.info_outline_rounded, size: 13, color: AppColors.inkMuted),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'You can browse and report anonymously.',
                style: TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
