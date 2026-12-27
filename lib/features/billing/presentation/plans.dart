import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../campus.dart';
import '../../learning/presentation/common.dart';
import '../../auth/domain/auth.dart';
import '../domain/payment.dart';

extension PlanLabels on BuildContext {
  String planName(Plan plan) => switch (plan.id) {
    'basic' => t.basicPlan,
    'premium' => t.premiumPlan,
    _ => t.careerPlan,
  };
  String method(PaymentMethod value) =>
      [t.cardPay, t.fawry, t.wallet][value.index];
}

class Plans extends StatelessWidget {
  final Campus campus;
  const Plans(this.campus, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final payment = campus.billing;
    final active = payment.current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Section(t.compare),
        Text(t.mockPay),
        if (active != null)
          Text(
            '${t.currentPlan} • ${context.planName(active.plan)} • ${context.method(active.method)}',
          ),
        Tiles([
          for (final plan in payment.plans)
            PlanCard(plan, active?.plan.id == plan.id),
        ], minWidth: 260),
      ],
    );
  }
}

class PlanCard extends StatelessWidget {
  final Plan plan;
  final bool active;
  const PlanCard(this.plan, this.active, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Panel(
      child: Column(
        spacing: 14,
        children: [
          Text(
            context.planName(plan),
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          Text(
            '${plan.price} ${t.currency} • ${t.monthly}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const Divider(),
          for (final track in Track.values)
            Row(
              spacing: 10,
              children: [
                Icon(
                  plan.tracks.contains(track)
                      ? Icons.check_circle
                      : Icons.remove_circle_outline,
                  color: plan.tracks.contains(track)
                      ? gold
                      : Theme.of(context).disabledColor,
                  semanticLabel: plan.tracks.contains(track)
                      ? t.available
                      : t.unavailable,
                ),
                Expanded(child: Text(context.track(track))),
              ],
            ),
          FilledButton(
            onPressed: active
                ? null
                : () => context.push('/student/checkout/${plan.id}'),
            child: Text(active ? t.currentPlan : t.subscribe),
          ),
        ],
      ),
    );
  }
}

class Checkout extends StatefulWidget {
  final Campus campus;
  final Plan plan;
  const Checkout(this.campus, this.plan, {super.key});
  @override
  State<Checkout> createState() => _CheckoutState();
}

class _CheckoutState extends State<Checkout> {
  PaymentMethod method = PaymentMethod.paymob;
  bool failed = false, busy = false, decline = false;
  Future<void> pay() async {
    setState(() {
      busy = true;
      failed = false;
    });
    final campus = widget.campus;
    try {
      final receipt = await campus.checkout(
        widget.plan.id,
        method,
        decline: decline,
      );
      failed = receipt == null;
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          decline = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final plan = widget.plan;
    final receipt = widget.campus.billing.current;
    return Panel(
      child: Column(
        spacing: 14,
        children: [
          Section(context.planName(plan)),
          Text(
            '${plan.price} ${t.currency} • ${t.monthly}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(t.mockPay),
          if (receipt != null && receipt.plan.id == plan.id) ...[
            const Icon(Icons.verified_rounded, size: 64, color: gold),
            Text(t.paid),
            Text(context.method(receipt.method)),
            Text(receipt.method == PaymentMethod.fawry ? t.fawry : t.reference),
            SelectableText(receipt.reference, textDirection: TextDirection.ltr),
            FilledButton(
              onPressed: () => context.go('/student/plans'),
              child: Text(t.seePlans),
            ),
          ] else ...[
            Section(t.payMethod),
            for (final option in PaymentMethod.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  [
                    Icons.credit_card,
                    Icons.confirmation_number_outlined,
                    Icons.wallet_outlined,
                  ][option.index],
                ),
                title: Text(context.method(option)),
                trailing: Icon(
                  method == option
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                ),
                selected: method == option,
                onTap: busy ? null : () => setState(() => method = option),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t.simulateFail),
              value: decline,
              onChanged: busy ? null : (v) => setState(() => decline = v),
            ),
            if (failed)
              Text(
                t.declined,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (busy) const LinearProgressIndicator(),
            FilledButton(
              onPressed: busy ? null : pay,
              child: Text(failed ? t.retry : t.confirmPay),
            ),
          ],
        ],
      ),
    );
  }
}
