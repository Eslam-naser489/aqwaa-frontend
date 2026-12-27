import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../auth/domain/auth.dart';
import '../../auth/presentation/forms.dart';
import '../../learning/presentation/common.dart';

typedef _Row = Map<String, dynamic>;

class RemoteAccounts extends StatefulWidget {
  final Dio api;
  const RemoteAccounts(this.api, {super.key});
  @override
  State<RemoteAccounts> createState() => _AccountsState();
}

class _AccountsState extends State<RemoteAccounts> {
  final search = TextEditingController();
  static const size = 20;
  int skip = 0;
  List<_Row> users = [];
  bool busy = false, failed = false;
  bool get ar => Localizations.localeOf(context).languageCode == 'ar';
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<List<_Row>> query(String text, int offset) async {
    final res = await widget.api.get<List>(
      'fixture/people',
      queryParameters: {'q': text.trim(), 'skip': offset, 'take': size},
    );
    return res.data!.cast<_Row>();
  }

  Future<void> load([int offset = 0]) async {
    if (busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final rows = await query(search.text, offset);
      if (mounted) {
        users = rows;
        skip = offset;
      }
    } on DioException {
      failed = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> change(
    _Row user, {
    bool? active,
    bool? approved,
    String? student,
    bool link = false,
  }) async {
    if (busy) return;
    final t = context.t;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ar ? 'تأكيد تغيير الصلاحيات' : 'Confirm access change'),
        content: Text(
          [
            user['email'],
            if (link) student ?? (ar ? 'فصل الطالب' : 'Unlink student'),
            if (active != null)
              active ? (ar ? 'تفعيل' : 'Enable') : (ar ? 'إيقاف' : 'Suspend'),
            if (approved != null)
              approved
                  ? (ar ? 'اعتماد' : 'Approve')
                  : (ar ? 'سحب الاعتماد' : 'Withdraw approval'),
          ].join('\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    setState(() => busy = true);
    try {
      String? child = user['childId'];
      if (link) {
        child = null;
        if (student != null) {
          final matches = await query(student, 0);
          final match = matches
              .where(
                (u) =>
                    u['email'] == student &&
                    u['role'] == 'student' &&
                    u['active'] == true,
              )
              .firstOrNull;
          if (match == null) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ar
                        ? 'راجع بريد الطالب وحالة الحساب'
                        : 'Check student email and account status',
                  ),
                ),
              );
            }
            return;
          }
          child = match['id'];
        }
      }
      final response = await widget.api.put<_Row>(
        'fixture/people/${user['id']}/rights',
        data: {
          'approved': approved ?? user['approved'],
          'active': active ?? user['active'],
          'childId': child,
        },
      );
      if (mounted) {
        users[users.indexOf(user)] = response.data!;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t.success)));
      }
    } on DioException {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t.failure)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> link(_Row user) async {
    String value = '';
    final email = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ar ? 'ربط طالب' : 'Link student'),
        content: TextField(
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          onChanged: (s) => value = s.trim().toLowerCase(),
          decoration: InputDecoration(
            labelText: ar ? 'بريد الطالب' : 'Student email',
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx, value),
            child: Text(context.t.linkChild),
          ),
        ],
      ),
    );
    if (mounted && email != null && email.isNotEmpty) {
      await change(user, link: true, student: email);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: search,
          enabled: !busy,
          onSubmitted: (_) => load(),
          decoration: InputDecoration(
            labelText: ar ? 'الاسم أو البريد الإلكتروني' : 'Name or email',
            suffixIcon: IconButton(
              onPressed: busy ? null : () => load(),
              icon: const Icon(Icons.search),
            ),
          ),
        ),
        if (busy) const LinearProgressIndicator(color: gold),
        if (failed)
          Text(t.failure)
        else if (!busy && users.isEmpty)
          Text(t.noItems),
        for (final user in users)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "${user['name']}  •  ${roleName(t, Role.values.byName(user['role']))}",
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  SelectableText(user['email']),
                  if (user['childName'] != null)
                    Text("${t.student} • ${user['childName']}"),
                  if (user['role'] != 'admin')
                    Wrap(
                      spacing: 8,
                      children: [
                        if (user['role'] == 'teacher')
                          FilledButton(
                            onPressed: busy
                                ? null
                                : () =>
                                      change(user, approved: !user['approved']),
                            child: Text(
                              user['approved']
                                  ? (ar ? 'سحب الاعتماد' : 'Withdraw approval')
                                  : (ar ? 'اعتماد المعلم' : 'Approve teacher'),
                            ),
                          ),
                        if (user['role'] == 'parent')
                          OutlinedButton(
                            onPressed: busy ? null : () => link(user),
                            child: Text(t.linkChild),
                          ),
                        if (user['childId'] != null)
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => change(user, link: true),
                            child: Text(ar ? 'فصل الطالب' : 'Unlink student'),
                          ),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => change(user, active: !user['active']),
                          child: Text(
                            user['active']
                                ? (ar ? 'إيقاف الحساب' : 'Suspend account')
                                : (ar ? 'تفعيل الحساب' : 'Enable account'),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: busy || skip == 0 ? null : () => load(skip - size),
              icon: const Icon(Icons.arrow_back),
            ),
            Text('${skip ~/ size + 1}'),
            IconButton(
              onPressed: busy || users.length < size
                  ? null
                  : () => load(skip + size),
              icon: const Icon(Icons.arrow_forward),
            ),
          ],
        ),
      ],
    );
  }
}
