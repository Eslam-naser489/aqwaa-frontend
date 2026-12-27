import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../learning/presentation/common.dart';
import '../domain/models.dart';
import '../domain/rules.dart';
import 'controller.dart';

class GraduationPage extends StatefulWidget {
  final CommunityView view;
  final SubmitAction send;
  const GraduationPage(this.view, this.send, {super.key});
  @override
  State<GraduationPage> createState() => _GraduationPageState();
}

class _GraduationPageState extends State<GraduationPage> {
  final form = GlobalKey<FormState>();
  Party party = Party.online;
  String name = '', email = '', phone = '';
  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    form.currentState!.save();
    await widget.send(Book(party, name, phone, email));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final rules = widget.view.eligibility;
    final user = rules.account;
    final saved = widget.view.member.bookings[user.track];
    final progress = rules.learning.progress;
    final lessons = rules.path.expand((c) => c.lessons).toList();
    final count = lessons.where((l) => progress.done.containsKey(l.id)).length;
    String title(Party p) => p == Party.online ? t.onlineParty : t.localParty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Section(t.graduation),
        Panel(
          dark: true,
          child: Column(
            spacing: 12,
            children: [
              const Icon(Icons.school_rounded, color: gold, size: 56),
              Text(
                context.track(user.track!),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${t.pathProgress} • $count / ${lessons.length}',
                style: const TextStyle(color: Colors.white),
              ),
              Meter(lessons.isEmpty ? 0 : count / lessons.length),
            ],
          ),
        ),
        if (!rules.graduated) ...[
          Text(t.gradRule),
          for (final c in rules.path)
            Panel(
              onTap: () => context.push(courseUrl(c)),
              child: Column(
                children: [
                  Text(context.label(c.title)),
                  Meter(progress.fraction(c)),
                ],
              ),
            ),
        ] else if (saved != null)
          Panel(
            child: Column(
              spacing: 12,
              children: [
                const Icon(Icons.verified, color: gold, size: 54),
                Section(t.booked),
                Text(saved.name),
                Text(title(saved.party)),
                Text('${saved.party.price} ${t.currency}'),
                Text(t.bookingRef),
                SelectableText(saved.reference),
                Text(t.demoOnly),
              ],
            ),
          )
        else ...[
          for (final p in Party.values)
            Panel(
              onTap: () => setState(() => party = p),
              child: Row(
                spacing: 12,
                children: [
                  Icon(
                    p == party
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: gold,
                  ),
                  Expanded(child: Text(title(p))),
                  Text('${p.price} ${t.currency}'),
                ],
              ),
            ),
          Panel(
            child: Form(
              key: form,
              child: Column(
                spacing: 14,
                children: [
                  TextFormField(
                    initialValue: user.name,
                    decoration: InputDecoration(labelText: t.name),
                    validator: (v) =>
                        Booking.validName(v ?? '') ? null : t.requiredField,
                    onSaved: (v) => name = v!,
                  ),
                  TextFormField(
                    initialValue: user.email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(labelText: t.email),
                    validator: (v) =>
                        Booking.validEmail(v ?? '') ? null : t.badEmail,
                    onSaved: (v) => email = v!,
                  ),
                  TextFormField(
                    initialValue: user.phone,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(labelText: t.phone),
                    validator: (v) =>
                        Booking.validPhone(v ?? '') ? null : t.badPhone,
                    onSaved: (v) => phone = v!,
                  ),
                  Text(t.demoOnly),
                  FilledButton(
                    onPressed: submit,
                    child: Text(t.confirmBooking),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
