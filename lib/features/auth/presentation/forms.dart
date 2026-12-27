import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config.dart';
import '../../../l10n/strings.dart';
import '../domain/auth.dart';
import 'frame.dart';
import 'session.dart';
import 'signup.dart';
import 'social_buttons.dart';

String roleName(Strings t, Role role) =>
    [t.student, t.parent, t.teacher, t.admin][role.index];

class AuthForm extends StatefulWidget {
  final String path;
  final Session session;
  final Signup? signup;
  const AuthForm(this.path, this.session, {super.key, this.signup});
  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final form = GlobalKey<FormState>();
  String email = '', name = '', phone = '', password = '', otp = '';

  bool hidden = true;
  Failure? error;
  Session get s => widget.session;
  bool get login => widget.path == '/login';
  bool get register => widget.signup != null;
  bool get forgot => widget.path == '/forgot';
  bool get reset => widget.path == '/otp';

  Future<void> submit([Role? demo]) async {
    if (s.busy) return;
    if (demo == null) {
      if (!form.currentState!.validate()) return;
      form.currentState!.save();
    }
    final t = Strings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final failure = await (demo != null
        ? s.authenticate(() => s.repo.demo(demo))
        : forgot
        ? s.code(email)
        : reset
        ? s.reset(otp, password)
        : register
        ? s.authenticate(
            () => s.repo.register(
              Account(name, email, phone, widget.signup!.role),
              password,
            ),
          )
        : s.authenticate(() => s.repo.login(email, password)));
    if (!mounted) return;
    setState(() => error = failure);
    if (failure != null) return;
    if (forgot) context.go('/otp');
    if (reset) messenger.showSnackBar(SnackBar(content: Text(t.success)));
  }

  Widget field(
    String label,
    IconData icon,
    ValueChanged<String> save, {
    TextInputType? type,
    bool secret = false,
    String? Function(String)? check,
  }) {
    final t = Strings.of(context);
    return TextFormField(
      key: ValueKey(icon),
      keyboardType: type,
      textDirection: type == null ? null : TextDirection.ltr,
      obscureText: secret && hidden,
      autocorrect: !secret,
      enableSuggestions: !secret,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: secret
            ? IconButton(
                tooltip: hidden ? t.show : t.hide,
                onPressed: () => setState(() => hidden = !hidden),
                icon: Icon(
                  hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              )
            : null,
      ),
      validator: (value) => value == null || value.trim().isEmpty
          ? t.requiredField
          : check?.call(secret ? value : value.trim()),
      onSaved: (value) => save(secret ? value! : value!.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context);
    return Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          Heading(
            login
                ? t.welcome
                : register
                ? widget.signup!.title(t)
                : t.recover,
          ),
          if (register) SignupCard(widget.signup!),
          if ((login || register) && s.remote != null)
            SocialButtons(s, widget.signup),
          if (register) ...[
            field(
              t.name,
              Icons.person_outline,
              (v) => name = v,
              check: (v) => v.length < 2
                  ? t.badName
                  : !AppConfig.mock && v.length > 100
                  ? t.invalidInput
                  : null,
            ),
            field(
              t.phone,
              Icons.phone_outlined,
              (v) => phone = v,
              type: TextInputType.phone,
              check: (v) =>
                  RegExp(
                    AppConfig.mock
                        ? r'^\+?[0-9٠-٩]{8,15}$'
                        : r'^\+?[0-9٠-٩]{7,20}$',
                  ).hasMatch(v)
                  ? null
                  : t.badPhone,
            ),
          ],
          if (!reset)
            field(
              t.email,
              Icons.alternate_email,
              (v) => email = v.toLowerCase(),
              type: TextInputType.emailAddress,
              check: (v) =>
                  v.length <= 254 &&
                      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v)
                  ? null
                  : t.badEmail,
            )
          else ...[
            Text(s.pending ?? ''),
            Text(t.hint, textAlign: TextAlign.center),
            field(
              t.otp,
              Icons.pin_outlined,
              (v) => otp = v,
              type: TextInputType.number,
            ),
          ],
          if (!forgot)
            field(
              reset ? t.newPassword : t.password,
              Icons.lock_outline,
              (v) => password = v,
              secret: true,
              check: (v) => !login && v.length < 8
                  ? t.shortPassword
                  : !AppConfig.mock && v.length > 128
                  ? t.invalidInput
                  : null,
            ),
          if (login && AppConfig.mock)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => context.go('/forgot'),
                child: Text(t.forgot),
              ),
            ),
          if (error != null)
            Text(switch (error!) {
              Failure.credentials => t.credentials,
              Failure.duplicate => t.duplicate,
              Failure.unknown => t.unknown,
              Failure.invalidCode => t.invalidCode,
              Failure.unavailable => t.failure,
              Failure.blocked => t.accessDenied,
              Failure.invalid => t.invalidInput,
            }, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          FilledButton(
            onPressed: () => submit(),
            child: Text(
              login
                  ? t.login
                  : register
                  ? t.signup
                  : forgot
                  ? t.send
                  : t.reset,
            ),
          ),
          if (register)
            TextButton.icon(
              onPressed: s.busy ? null : () => context.go('/register'),
              icon: const Icon(Icons.swap_horiz),
              label: Text(t.switchAccountType),
            ),
          TextButton(
            onPressed: () => context.go(login ? '/register' : '/login'),
            child: Text(login ? t.signup : t.login),
          ),
          if (login)
            TextButton.icon(
              onPressed: () => context.push('/gallery'),
              icon: const Icon(Icons.collections_bookmark_outlined),
              label: Text(t.gallery),
            ),
          if (login && kDebugMode && AppConfig.mock) ...[
            Row(
              spacing: 10,
              children: [
                const Expanded(child: Divider()),
                Text(t.demo),
                const Expanded(child: Divider()),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final r in Role.values)
                  ActionChip(
                    avatar: Icon(
                      [
                        Icons.school_outlined,
                        Icons.family_restroom,
                        Icons.co_present,
                        Icons.admin_panel_settings_outlined,
                      ][r.index],
                      size: 18,
                    ),
                    label: Text(roleName(t, r)),
                    onPressed: () => submit(r),
                  ),
              ],
            ),
          ],
          if (AppConfig.mock && (login || register))
            Text(
              t.temporary,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}
