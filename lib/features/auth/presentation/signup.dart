import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../core/config.dart';
import '../../../l10n/strings.dart';
import '../domain/auth.dart';
import 'frame.dart';

extension SignupLabels on Signup {
  String title(Strings t) => switch (this) {
    Signup.student => t.signupStudent,
    Signup.teacher => t.signupTeacher,
    Signup.parent => t.signupParent,
  };
  String description(Strings t) => switch (this) {
    Signup.student => t.studentRights,
    Signup.teacher => t.teacherRights,
    Signup.parent =>
      AppConfig.mock
          ? t.parentRights
          : t.localeName == 'ar'
          ? 'تربط الإدارة حسابك بالطالب بعد مراجعة الطلب.'
          : 'An administrator links your account to the student after review.',
  };
  IconData get icon => switch (this) {
    Signup.student => Icons.school_outlined,
    Signup.teacher => Icons.co_present_outlined,
    Signup.parent => Icons.family_restroom_rounded,
  };
}

class SignupPicker extends StatelessWidget {
  const SignupPicker({super.key});
  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        Heading(t.pickAccount),
        for (final item in Signup.values)
          SignupCard(item, onTap: () => context.go(item.path)),
        Text(
          t.adminOnly,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
        TextButton.icon(
          onPressed: () => context.go('/login'),
          icon: const Icon(Icons.login),
          label: Text(t.login),
        ),
      ],
    );
  }
}

class SignupCard extends StatelessWidget {
  final Signup item;
  final VoidCallback? onTap;
  const SignupCard(this.item, {super.key, this.onTap});
  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context);
    final enabled = onTap != null;
    return Material(
      color: navy,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: gold.withValues(alpha: .55)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 12,
            children: [
              CircleAvatar(
                backgroundColor: ink,
                foregroundColor: gold,
                child: Icon(item.icon),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    if (enabled)
                      Text(
                        item.title(t),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: gold,
                        ),
                      ),
                    Text(
                      item.description(t),
                      style: const TextStyle(color: Colors.white, height: 1.6),
                    ),
                  ],
                ),
              ),
              if (enabled)
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: gold,
                  size: 16,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
