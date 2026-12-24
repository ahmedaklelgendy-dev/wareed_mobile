import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/di/injection.dart';
import 'core/utils/push_service.dart';
import 'core/network/api_checker.dart';
import 'core/network/api_client.dart';
import 'core/widgets/api_checker_widget.dart';
import 'core/widgets/force_update_gate.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/cubit/auth_state.dart';
import 'features/blood_request/presentation/cubit/my_requests_cubit.dart';
import 'features/donations/presentation/cubit/donor_ticker_cubit.dart';
import 'features/home_feed/presentation/cubit/feed_cubit.dart';
import 'features/profile/presentation/cubit/profile_cubit.dart';
import 'l10n/app_localizations.dart';

class DamyApp extends StatefulWidget {
  const DamyApp({
    super.key,
    this.locale = const Locale('ar'),
    this.onLocaleChanged,
  });
  final Locale locale;
  final ValueChanged<Locale>? onLocaleChanged;
  static void setLocale(BuildContext context, Locale locale) {
    context.findAncestorStateOfType<_DamyAppState>()?._setLocale(locale);
  }

  @override
  State<DamyApp> createState() => _DamyAppState();
}

class _DamyAppState extends State<DamyApp> {
  late Locale _locale = widget.locale;

  void _setLocale(Locale locale) {
    getIt<ApiClient>().languageCode = locale.languageCode;
    setState(() => _locale = locale);
    widget.onLocaleChanged?.call(locale);
  }

  late final AuthCubit _auth = getIt<AuthCubit>();
  late final RouterRefresh _refresh = RouterRefresh(_auth.stream);
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final GoRouter _router = createRouter(
    _auth,
    _refresh,
    observers: [ClearSnackBarsOnSheetObserver(_messengerKey)],
  );

  @override
  void initState() {
    super.initState();
    getIt<ApiClient>().languageCode = widget.locale.languageCode;
    _auth.start();
    // A push while the app is open: refresh the feed (and its bell badge).
    _foreground = getIt<PushService>().foregroundMessages.listen(
      (_) => getIt<FeedCubit>().load(),
    );
    final push = getIt<PushService>();
    if (push is PushNotificationNavigation) {
      final navigation = push as PushNotificationNavigation;
      _opened = navigation.openedMessages.listen(_queueNotification);
      navigation.initialMessage().then((data) {
        if (mounted && data != null) _queueNotification(data);
      });
      _notificationAuth = _auth.stream.listen(
        (_) => _openPendingNotification(),
      );
      _refresh.addListener(_openPendingNotification);
    }
  }

  StreamSubscription<void>? _foreground;
  StreamSubscription<Map<String, dynamic>>? _opened;
  StreamSubscription<AuthState>? _notificationAuth;
  String? _pendingNotificationRoute;

  void _queueNotification(Map<String, dynamic> data) {
    final type = data['type'];
    final id = int.tryParse('${data['postId'] ?? ''}');
    final hasId = id != null && id > 0;
    switch (type) {
      case 'new_donation':
        _pendingNotificationRoute = hasId ? '/donations/$id' : '/donations';
      case 'contact_reply':
        _pendingNotificationRoute = '/contact';
      case 'new_request':
        _pendingNotificationRoute = hasId ? '/request-details/$id' : '/';
      case 'pledge':
      case 'pledge_update':
      case 'request_status':
      case 'request_fulfilled':
      case 'request_cancelled':
        _pendingNotificationRoute =
            hasId ? '/request-details/$id' : '/requests';
      default:
        return;
    }
    _openPendingNotification();
  }

  void _openPendingNotification() {
    if (!mounted ||
        !_refresh.splashFinished ||
        _auth.state.status != AuthStatus.authenticated) {
      return;
    }
    final route = _pendingNotificationRoute;
    if (route == null) return;
    _pendingNotificationRoute = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _auth.state.status == AuthStatus.authenticated) {
        if (route == '/' || route == '/requests') {
          _router.go(route);
        } else {
          _router.push(route);
        }
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didUpdateWidget(covariant DamyApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locale != widget.locale) {
      _locale = widget.locale;
      getIt<ApiClient>().languageCode = widget.locale.languageCode;
    }
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider<AuthCubit>.value(value: _auth),
      BlocProvider<ProfileCubit>.value(value: getIt<ProfileCubit>()),
      BlocProvider<FeedCubit>.value(value: getIt<FeedCubit>()),
      BlocProvider<MyRequestsCubit>.value(value: getIt<MyRequestsCubit>()),
      BlocProvider<DonorTickerCubit>.value(value: getIt<DonorTickerCubit>()),
    ],
    child: BlocListener<AuthCubit, AuthState>(
      listenWhen: (a, b) =>
          a.status != b.status && b.status == AuthStatus.unauthenticated,
      // Drop the previous account's data when the session ends.
      listener: (context, _) {
        getIt<ProfileCubit>().reset();
        getIt<FeedCubit>().reset();
        getIt<MyRequestsCubit>().reset();
        getIt<DonorTickerCubit>().reset();
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();
      },
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: _messengerKey,
        routerConfig: _router,
        builder: (context, child) => ApiCheckerWidget(
          isActive: ApiChecker.isActive,
          onPressed: ApiChecker.openInspector,
          child: ForceUpdateGate(
            api: getIt<ApiClient>(),
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        theme: AppTheme.light,
        locale: _locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        onGenerateTitle: (context) => AppLocalizations.of(context)!.appName,
      ),
    ),
  );

  @override
  void dispose() {
    _foreground?.cancel();
    _opened?.cancel();
    _notificationAuth?.cancel();
    _refresh.removeListener(_openPendingNotification);
    _router.dispose();
    _refresh.dispose();
    super.dispose();
  }
}
