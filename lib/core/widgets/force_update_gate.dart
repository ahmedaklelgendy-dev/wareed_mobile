import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/api_constants.dart';
import '../network/api_client.dart';
import '../theme/app_colors.dart';

/// Checks `GET /force-update` on startup:
/// - If `updateRequired == true`: blocks the app (no skip).
/// - If `updateAvailable == true` (optional): shows update screen with a Skip button.
/// Fails open silently on network/server errors.
class ForceUpdateGate extends StatefulWidget {
  const ForceUpdateGate({
    super.key,
    required this.api,
    required this.child,
    this.currentVersion = ApiConstants.appVersion,
  });

  final ApiClient api;
  final Widget child;
  final String currentVersion;

  @override
  State<ForceUpdateGate> createState() => _ForceUpdateGateState();
}

class _ForceUpdateGateState extends State<ForceUpdateGate> {
  bool _updateRequired = false;
  bool _updateAvailable = false;
  bool _dismissed = false;
  String _message = '';
  String _storeUrl = '';

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final platform = defaultTargetPlatform == TargetPlatform.iOS
        ? 'ios'
        : 'android';
    try {
      final data = await widget.api.get(
        ApiConstants.forceUpdate,
        query: {'version': widget.currentVersion, 'platform': platform},
      );
      if (!mounted) return;
      final required = data['updateRequired'] == true;
      final available = data['updateAvailable'] == true;
      if (required || available) {
        setState(() {
          _updateRequired = required;
          _updateAvailable = available;
          _message = (data['localizedMessage'] as String?) ?? '';
          _storeUrl = (data['storeUrl'] as String?) ?? '';
        });
      }
    } catch (_) {
      // Fail open when offline or talking to an older backend without /force-update.
    }
  }

  Future<void> _openStore() async {
    if (_storeUrl.isEmpty) return;
    final uri = Uri.tryParse(_storeUrl);
    // Only ever open official store pages over HTTPS, even though the URL
    // comes from our own backend: a compromised/misconfigured config must
    // not be able to send users to an arbitrary site or app scheme.
    const storeHosts = {'play.google.com', 'apps.apple.com', 'itunes.apple.com'};
    if (uri == null || uri.scheme != 'https' || !storeHosts.contains(uri.host)) {
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final showPrompt = _updateRequired || (_updateAvailable && !_dismissed);
    if (!showPrompt) return widget.child;

    final isEn = Localizations.maybeLocaleOf(context)?.languageCode == 'en';
    final title = _updateRequired
        ? (isEn ? 'Update Required' : 'تحديث إجباري')
        : (isEn ? 'Update Available' : 'تحديث جديد متاح');
    final body = _message.isNotEmpty
        ? _message
        : (isEn
            ? 'A new version of the app is available. Please update to continue.'
            : 'يتوفر إصدار جديد من التطبيق. يرجى التحديث للمتابعة.');
    final cta = isEn ? 'Update Now' : 'تحديث الآن';
    final skip = isEn ? 'Skip' : 'تخطي';

    return PopScope(
      canPop: !_updateRequired,
      onPopInvokedWithResult: (didPop, _) {
        if (!_updateRequired && !_dismissed) {
          setState(() => _dismissed = true);
        }
      },
      child: Scaffold(
        key: const Key('force-update-screen'),
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.red.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.system_update_rounded,
                        size: 48,
                        color: AppColors.red,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      body,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.muted,
                        height: 1.6,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('force-update-button'),
                        onPressed: _storeUrl.isEmpty ? null : _openStore,
                        child: Text(cta),
                      ),
                    ),
                    if (!_updateRequired) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          key: const Key('force-update-skip'),
                          onPressed: () => setState(() => _dismissed = true),
                          child: Text(skip),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
