import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../auth/presentation/session.dart';
import '../../learning/presentation/common.dart';
import '../../school/domain/models.dart';

class ProfilePage extends StatelessWidget {
  final Session session;
  final String studentId;
  const ProfilePage(this.session, this.studentId, {super.key});
  @override
  Widget build(BuildContext context) {
    final user = session.user!;
    final t = context.t;
    Widget group(List<(IconData, String, String)> items) => Panel(
      child: Column(
        children: [
          for (final entry in items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(entry.$1),
              title: Text(entry.$2),
              trailing: const Icon(Icons.arrow_forward_ios, size: 15),
              onTap: () => context.push('/student/${entry.$3}'),
            ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Panel(
          dark: true,
          child: Column(
            spacing: 8,
            children: [
              const CircleAvatar(
                radius: 30,
                backgroundColor: gold,
                foregroundColor: navy,
                child: Icon(Icons.school, size: 34),
              ),
              Text(
                user.name,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                user.email,
                textDirection: TextDirection.ltr,
                style: const TextStyle(color: Colors.white),
              ),
              SelectableText(
                '${t.studentId} • $studentId',
                style: const TextStyle(color: gold),
              ),
              Text(
                '${context.stage(user.stage!)} • ${context.track(user.track!)}',
                style: const TextStyle(color: Colors.white),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: gold),
                onPressed: () => context.push('/student/edit'),
                icon: const Icon(Icons.edit_outlined),
                label: Text(t.editProfile),
              ),
            ],
          ),
        ),
        Tiles([
          group([
            (Icons.emoji_events_outlined, t.community, 'community'),
            (Icons.insights, t.report, 'progress'),
            (Icons.quiz_outlined, t.examHub, 'exams'),
            (
              Icons.workspace_premium_outlined,
              t.myCertificates,
              'certificates',
            ),
            (Icons.people_outline, t.teachers, 'teachers'),
            (Icons.credit_card, t.plans, 'plans'),
          ]),
          Column(
            spacing: 12,
            children: [
              group([
                (
                  Icons.notifications_outlined,
                  t.notifications,
                  'notifications',
                ),
                (Icons.help_outline, t.support, 'help'),
              ]),
              Panel(
                child: Column(
                  children: [
                    Section(t.settings),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.tune),
                      title: Text(t.edit),
                      onTap: () => context.go('/stage'),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t.language),
                      leading: const Icon(Icons.translate),
                      onTap: session.language,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t.dark),
                      value: session.dark,
                      onChanged: (_) => session.theme(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ], minWidth: 345),
        OutlinedButton.icon(
          onPressed: session.logout,
          icon: const Icon(Icons.logout),
          label: Text(t.logout),
        ),
      ],
    );
  }
}

class EditProfile extends StatefulWidget {
  final Session session;
  const EditProfile(this.session, {super.key});
  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  final form = GlobalKey<FormState>();
  late String name = widget.session.user!.name,
      phone = widget.session.user!.phone;
  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final error = await widget.session.updateProfile(name, phone);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error == null ? context.t.saved : context.t.failure),
      ),
    );
    if (error == null) context.go('/student/profile');
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Panel(
      child: Form(
        key: form,
        child: Column(
          spacing: 16,
          children: [
            Section(t.editProfile),
            TextFormField(
              initialValue: name,
              decoration: InputDecoration(labelText: t.name),
              onChanged: (v) => name = v,
              validator: (v) => v!.trim().length < 2 ? t.badName : null,
            ),
            TextFormField(
              initialValue: phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(labelText: t.phone),
              onChanged: (v) => phone = v,
              validator: (v) => Checks.phone(v!.trim()) ? null : t.badPhone,
            ),
            FilledButton(
              onPressed: widget.session.busy ? null : save,
              child: Text(t.saveChanges),
            ),
          ],
        ),
      ),
    );
  }
}
