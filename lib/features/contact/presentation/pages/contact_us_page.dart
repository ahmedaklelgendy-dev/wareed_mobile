import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../data/models/contact_message_item.dart';
import '../cubit/contact_cubit.dart';

class ContactUsPage extends StatefulWidget {
  const ContactUsPage({super.key});

  @override
  State<ContactUsPage> createState() => _ContactUsPageState();
}

class _ContactUsPageState extends State<ContactUsPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  late final TabController _tabs;

  Uint8List? _imageBytes;
  String? _imageDataUrl;
  String? _imageName;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    final profile = _tryReadProfile();
    if (profile != null) {
      _nameCtrl.text = profile.name;
      _phoneCtrl.text = profile.phone;
    }
    final firebaseEmail = _tryReadFirebaseEmail();
    if (firebaseEmail != null && firebaseEmail.isNotEmpty) {
      _emailCtrl.text = firebaseEmail;
    }
    context.read<ContactCubit>().loadMine().then((_) {
      if (!mounted || _emailCtrl.text.trim().isNotEmpty) return;
      final items = context.read<ContactCubit>().state.items;
      for (final item in items) {
        final prevEmail = item.email?.trim() ?? '';
        if (prevEmail.isNotEmpty) {
          _emailCtrl.text = prevEmail;
          break;
        }
      }
    });
  }

  String? _tryReadFirebaseEmail() {
    try {
      return FirebaseAuth.instance.currentUser?.email?.trim();
    } catch (_) {
      return null;
    }
  }

  UserProfile? _tryReadProfile() {
    try {
      return context.read<ProfileCubit>().state.profile;
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1400,
      imageQuality: 80,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final lower = picked.name.toLowerCase();
    final mime = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
        ? 'image/webp'
        : 'image/jpeg';
    if (!mounted) return;
    setState(() {
      _imageBytes = bytes;
      _imageName = picked.name;
      _imageDataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
    });
  }

  void _clearImage() {
    setState(() {
      _imageBytes = null;
      _imageName = null;
      _imageDataUrl = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final ok = await context.read<ContactCubit>().submit(
      name: _nameCtrl.text,
      email: _emailCtrl.text,
      phone: _phoneCtrl.text,
      message: _messageCtrl.text,
      imageDataUrl: _imageDataUrl,
    );
    if (!mounted) return;
    if (ok) {
      _messageCtrl.clear();
      _clearImage();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text(
            isAr
                ? 'تم إرسال رسالتك بنجاح، سيصلك الرد قريبًا.'
                : 'Your message was sent successfully.',
          ),
        ),
      );
      _tabs.animateTo(1);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.red,
          content: Text(
            isAr
                ? 'تعذّر إرسال الرسالة، حاول مرة أخرى.'
                : 'Could not send message. Please try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final state = context.watch<ContactCubit>().state;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          isAr ? 'اتصل بنا' : 'Contact Us',
          style: AppTextStyles.title.copyWith(fontSize: 17),
        ),
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppColors.red,
          unselectedLabelColor: AppColors.muted,
          indicatorColor: AppColors.red,
          tabs: [
            Tab(text: isAr ? 'إرسال رسالة' : 'Send Message'),
            Tab(
              text: isAr
                  ? 'رسائلي والردود (${state.items.length})'
                  : 'My Messages (${state.items.length})',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildFormTab(isAr, state),
          _buildHistoryTab(isAr, state),
        ],
      ),
    );
  }

  Widget _buildFormTab(bool isAr, ContactState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: AppColors.border),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isAr
                        ? 'تواصل مع فريق الدعم'
                        : 'Reach out to our support team',
                    style: AppTextStyles.title.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAr
                        ? 'اكتب رسالتك أو استفسارك وسيرد عليك فريق الإدارة مباشرة داخل التطبيق.'
                        : 'Write your inquiry and our admin team will reply directly inside the app.',
                    style: AppTextStyles.body.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      labelText: isAr ? 'الاسم *' : 'Name *',
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().length < 2) {
                        return isAr
                            ? 'من فضلك أدخل الاسم'
                            : 'Please enter your name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: isAr ? 'البريد الإلكتروني *' : 'Email *',
                      prefixIcon: const Icon(Icons.email_outlined),
                    ),
                    validator: (v) {
                      final trimmed = v?.trim() ?? '';
                      if (trimmed.isEmpty) {
                        return isAr
                            ? 'من فضلك أدخل البريد الإلكتروني'
                            : 'Please enter your email';
                      }
                      final valid = RegExp(
                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                      ).hasMatch(trimmed);
                      if (!valid) {
                        return isAr
                            ? 'البريد الإلكتروني غير صحيح'
                            : 'Invalid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: isAr ? 'رقم الهاتف *' : 'Phone number *',
                      prefixIcon: const Icon(Icons.phone_outlined),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().length < 7) {
                        return isAr
                            ? 'من فضلك أدخل رقم الهاتف'
                            : 'Please enter your phone number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _messageCtrl,
                    maxLines: 5,
                    minLines: 3,
                    decoration: InputDecoration(
                      labelText: isAr ? 'الرسالة *' : 'Message *',
                      alignLabelWithHint: true,
                    ),
                    validator: (v) {
                      if (v == null || v.trim().length < 4) {
                        return isAr
                            ? 'من فضلك اكتب رسالتك (4 أحرف على الأقل)'
                            : 'Please enter your message (at least 4 characters)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  if (_imageBytes != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.subtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              _imageBytes!,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _imageName ?? (isAr ? 'صورة مرفقة' : 'Image'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.label,
                            ),
                          ),
                          IconButton(
                            onPressed: _clearImage,
                            icon: const Icon(
                              Icons.close_rounded,
                              color: AppColors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ] else
                    OutlinedButton.icon(
                      onPressed: state.submitting ? null : _pickImage,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: Text(
                        isAr
                            ? 'إرفاق صورة (اختياري)'
                            : 'Attach image (optional)',
                      ),
                    ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: state.submitting ? null : _submit,
                    child: state.submitting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(isAr ? 'إرسال الرسالة' : 'Send Message'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryTab(bool isAr, ContactState state) {
    if (state.loading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.mark_email_read_outlined,
                size: 48,
                color: AppColors.muted,
              ),
              const SizedBox(height: 10),
              Text(
                isAr ? 'لا توجد رسائل مرسلة بعد' : 'No messages yet',
                style: AppTextStyles.title.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 6),
              Text(
                isAr
                    ? 'أي رسالة ترسلها ستظهر هنا مع رد الإدارة فورًا.'
                    : 'Messages you send will appear here along with admin replies.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<ContactCubit>().loadMine(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _ContactHistoryCard(
          item: state.items[index],
          isAr: isAr,
        ),
      ),
    );
  }
}

class _ContactHistoryCard extends StatelessWidget {
  const _ContactHistoryCard({required this.item, required this.isAr});

  final ContactMessageItem item;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (item.status) {
      'replied' => (isAr ? 'تم الرد' : 'Replied', AppColors.success),
      'closed' => (isAr ? 'مغلقة' : 'Closed', AppColors.muted),
      _ => (isAr ? 'قيد المراجعة' : 'Open', AppColors.warning),
    };
    final dateText = item.createdAt != null
        ? DateFormat('yyyy/MM/dd · HH:mm').format(item.createdAt!)
        : '';
    final fullImage = item.resolvedImageUrl(ApiConstants.baseUrl);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  label,
                  style: AppTextStyles.label.copyWith(
                    fontSize: 11,
                    color: color,
                  ),
                ),
              ),
              const Spacer(),
              if (dateText.isNotEmpty)
                Text(
                  dateText,
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(item.message, style: AppTextStyles.body),
          if (fullImage != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                fullImage,
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
          if (item.adminReply != null && item.adminReply!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.support_agent_rounded,
                        size: 16,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isAr ? 'رد الإدارة' : 'Admin Reply',
                        style: AppTextStyles.label.copyWith(
                          fontSize: 12,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(item.adminReply!, style: AppTextStyles.body),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
