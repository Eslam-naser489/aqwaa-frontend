import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config.dart';
import '../../../l10n/strings.dart';
import '../domain/auth.dart';
import 'session.dart';
import 'signup.dart';

typedef _Proof = ({String code, String name, String phone});

class SocialButtons extends StatefulWidget {
  final Session session;
  final Signup? signup;
  const SocialButtons(this.session, this.signup, {super.key});

  @override
  State<SocialButtons> createState() => _SocialButtonsState();
}

class _SocialButtonsState extends State<SocialButtons> {
  bool pending = false;
  String? message;

  Future<void> start(String id, String label) async {
    final session = widget.session;
    final remote = session.remote;
    final signup = widget.signup;
    if (remote == null || pending || session.busy) return;
    final t = Strings.of(context);
    final ar = t.localeName == 'ar';
    setState(() {
      pending = true;
      message = null;
    });
    try {
      final url = await remote.socialStart(id);
      if (!mounted || session.user != null || session.busy) return;
      if (url == null) {
        message = ar
            ? 'الدخول عبر $label غير مفعّل حاليًا. يمكنك استخدام البريد الإلكتروني.'
            : '$label sign-in is not configured yet. You can use email instead.';
        return;
      }
      setState(() => pending = false);
      final proof = await showDialog<_Proof>(
        context: context,
        builder: (_) => _ProviderDialog(url, label, signup),
      );
      if (!mounted || proof == null || session.user != null || session.busy) {
        return;
      }
      final result = await session.authenticate(
        () => remote.socialFinish(proof.code, signup, proof.name, proof.phone),
      );
      message = switch (result) {
        null => null,
        Failure.duplicate => t.duplicate,
        Failure.unknown => t.unknown,
        Failure.blocked => t.accessDenied,
        Failure.unavailable => t.failure,
        _ =>
          ar
              ? 'تعذّر التحقق من الرمز. ابدأ من جديد للحصول على رمز آخر.'
              : 'Code verification failed. Start again to get a new code.',
      };
    } catch (_) {
      message = t.failure;
    } finally {
      remote.socialCancel();
      if (mounted) setState(() => pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context);
    final ar = t.localeName == 'ar';
    final action = widget.signup == null
        ? (ar ? 'تسجيل الدخول عبر' : 'Sign in with')
        : (ar ? 'إنشاء حساب عبر' : 'Sign up with');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (final (id, label) in const [
          ('google', 'Google'),
          ('apple', 'Apple'),
        ])
          OutlinedButton.icon(
            key: ValueKey('social-$id'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 50),
              foregroundColor: id == 'apple' ? Colors.white : Colors.black87,
              backgroundColor: id == 'apple' ? Colors.black : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: pending || widget.session.busy
                ? null
                : () => start(id, label),
            icon: Image.asset(
              'assets/identity/$id.png',
              width: 21,
              height: 21,
              excludeFromSemantics: true,
            ),
            label: Text('$action $label', textAlign: TextAlign.center),
          ),
        if (pending) const LinearProgressIndicator(),
        if (message != null)
          Semantics(
            liveRegion: true,
            child: Text(message!, textAlign: TextAlign.center),
          ),
        Row(
          spacing: 10,
          children: [
            const Expanded(child: Divider()),
            Text(ar ? 'أو بالبريد الإلكتروني' : 'Or use email'),
            const Expanded(child: Divider()),
          ],
        ),
      ],
    );
  }
}

class _ProviderDialog extends StatefulWidget {
  final Uri uri;
  final String provider;
  final Signup? signup;
  const _ProviderDialog(this.uri, this.provider, this.signup);
  @override
  State<_ProviderDialog> createState() => _ProviderDialogState();
}

class _ProviderDialogState extends State<_ProviderDialog> {
  final form = GlobalKey<FormState>();
  String name = '', phone = '', code = '';
  bool launchFailed = false;

  Future<void> open() async {
    var success = false;
    try {
      success = await launchUrl(
        widget.uri,
        mode: kIsWeb
            ? LaunchMode.platformDefault
            : LaunchMode.externalApplication,
        webOnlyWindowName: kIsWeb ? '_blank' : null,
      );
    } catch (_) {
      success = false;
    }
    if (mounted) setState(() => launchFailed = !success);
  }

  void finish() {
    if (!form.currentState!.validate()) return;
    form.currentState!.save();
    Navigator.pop<_Proof>(context, (name: name, phone: phone, code: code));
  }

  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context);
    final ar = t.localeName == 'ar';
    final signup = widget.signup;
    final label = widget.provider;
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      title: Text(signup?.title(t) ?? t.login),
      content: SizedBox(
        width: 400,
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Text(
                ar
                    ? 'افتح $label وأكمل التحقق. انسخ الرمز المكوّن من ٨ أرقام من صفحة الأكاديمية ثم ارجع هنا. لا تشارك الرمز مع أحد.'
                    : 'Open $label and complete verification. Copy the 8-digit code from the academy page and return here. Never share this code.',
              ),
              OutlinedButton.icon(
                onPressed: open,
                icon: const Icon(Icons.open_in_new),
                label: Text(ar ? 'فتح $label' : 'Open $label'),
              ),
              if (launchFailed)
                Text(
                  ar ? 'تعذّر فتح المتصفح. تأكد من السماح بفتح نافذة جديدة.' : 'Could not open the browser. Allow a new window and try again.',
                ),
              if (signup != null) ...[
                TextFormField(
                  decoration: InputDecoration(labelText: t.name),
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      (v ?? '').trim().length < 2 ||
                          (v ?? '').trim().length > 100
                      ? t.badName
                      : null,
                  onSaved: (v) => name = v!.trim(),
                ),
                TextFormField(
                  decoration: InputDecoration(labelText: t.phone),
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  textDirection: TextDirection.ltr,
                  validator: (v) =>
                      RegExp(r'^\+?[0-9٠-٩]{7,20}$').hasMatch((v ?? '').trim())
                      ? null
                      : t.badPhone,
                  onSaved: (v) => phone = v!.trim(),
                ),
              ],
              TextFormField(
                decoration: InputDecoration(labelText: t.otp),
                textDirection: TextDirection.ltr,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                enableSuggestions: false,
                autocorrect: false,
                validator: (v) =>
                    RegExp(r'^[0-9]{8}$').hasMatch((v ?? '').trim())
                    ? null
                    : t.invalidCode,
                onSaved: (v) => code = v!.trim(),
                onFieldSubmitted: (_) => finish(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.cancel),
        ),
        FilledButton(
          onPressed: finish,
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          child: Text(signup == null ? t.login : t.signup),
        ),
      ],
    );
  }
}
