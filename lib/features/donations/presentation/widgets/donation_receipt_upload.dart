import 'dart:convert';

import '../../../../core/di/injection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../l10n/app_localizations.dart';
import '../cubit/donation_details_cubit.dart';

/// المتبرع يرفع صورة إيصال التحويل من التطبيق، والداش بورد يعرضها.
class DonationReceiptUpload extends StatefulWidget {
  const DonationReceiptUpload({
    super.key,
    required this.donationId,
    required this.receiptUrl,
  });

  final int donationId;
  final String? receiptUrl;

  @override
  State<DonationReceiptUpload> createState() => _DonationReceiptUploadState();
}

class _DonationReceiptUploadState extends State<DonationReceiptUpload> {
  bool _busy = false;

  Future<void> _pick() async {
    final t = AppLocalizations.of(context)!;
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (image == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final bytes = await image.readAsBytes();
      final mime = image.mimeType == 'image/heic' ? 'image/jpeg' : image.mimeType ?? 'image/jpeg';
      final dataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
      await getIt<ApiClient>().post(
        ApiConstants.donationReceipt(widget.donationId),
        body: {'dataUrl': dataUrl},
      );
      if (!mounted) return;
      await context.read<DonationDetailsCubit>().load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.donationReceiptUploaded)),
        );
      }
    } catch (error) {
      if (!mounted) return;
      final failure = error is ApiException ? error.failure : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failure == null ? t.donationReceiptFailed : failureMessage(t, failure),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final url = widget.receiptUrl;
    final displayUrl = url != null && (url.startsWith('http://') || url.startsWith('https://'))
        ? url
        : url != null ? '${ApiConstants.baseUrl}$url' : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Text(
          t.donationReceiptTitle,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
        ),
        const SizedBox(height: 8),
        if (displayUrl != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              displayUrl,
              height: 130,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          key: const Key('upload-receipt'),
          onPressed: _busy ? null : _pick,
          icon: _busy
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add_photo_alternate_outlined),
          label: Text(_busy ? t.donationReceiptUploading : t.donationReceiptUpload),
        ),
      ],
    );
  }
}
