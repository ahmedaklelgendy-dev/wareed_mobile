import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import 'app_top_bar.dart';

/// Wraps a screen guests may open but not use (create request/post, my
/// account). Guests see why and a login button instead of the screen;
/// registered users see the screen unchanged.
class GuestGate extends StatelessWidget {
  const GuestGate({super.key, required this.child, this.showAppBar = false});

  final Widget child;

  /// Standalone routes get their own app bar with a back button; tabs
  /// inside the shell already have the bottom navigation.
  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    final isGuest =
        context.watch<AuthCubit>().state.user?.isGuest ?? false;
    if (!isGuest) return child;
    final body = const _GuestBlocked();
    if (!showAppBar) return body;
    return Scaffold(appBar: const AppTopBar(), body: body);
  }
}

class _GuestBlocked extends StatelessWidget {
  const _GuestBlocked();

  Future<void> _goToAuth(BuildContext context, String path) async {
    // Leaving guest mode first: the router sends signed-in users on auth
    // screens back home, so the guest session must end before navigating.
    await context.read<AuthCubit>().signOut();
    if (context.mounted) context.go(path);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.red.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    size: 34,
                    color: AppColors.red,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                isAr ? 'انت داخل كزائر' : 'You are browsing as a guest',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isAr
                    ? 'مينفعش تعمل طلب دم أو تنشر بوست أو تفتح حسابك وانت زائر. سجّل دخول الأول عشان تكمل.'
                    : 'Guests cannot create a blood request, publish a post, or open their account. Log in first to continue.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.7,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 22),
              FilledButton(
                key: const Key('guest-login'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.red,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.button),
                  ),
                ),
                onPressed: () => _goToAuth(context, '/auth'),
                child: Text(
                  t.loginAction,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                key: const Key('guest-register'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.red,
                  side: const BorderSide(color: AppColors.border),
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.button),
                  ),
                ),
                onPressed: () => _goToAuth(context, '/auth/register'),
                child: Text(
                  t.createAccount,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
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
