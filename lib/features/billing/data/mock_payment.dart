import '../domain/payment.dart';

class MockPaymentService implements PaymentService {
  @override
  List<Plan> get plans => priceList?.call() ?? _plans;
  final List<Plan> _plans;
  List<Plan> Function()? priceList;
  Receipt? Function()? subscription;
  void Function(Receipt)? onPaid;
  Receipt? _current;
  @override
  Receipt? get current => subscription != null ? subscription!() : _current;
  bool _busy = false;
  int _serial = 0;
  final bool Function() decline;
  MockPaymentService(List rows, {bool Function()? reject})
    : decline = reject ?? (() => false),
      _plans = List.unmodifiable(rows.map((row) => Plan.fromJson(row)));
  @override
  Future<Receipt?> pay(String planId, PaymentMethod method) async {
    final plan = plans.where((p) => p.id == planId).firstOrNull;
    if (_busy || plan == null || current?.plan.id == planId) return null;
    _busy = true;
    try {
      final rejected = decline();
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (rejected) return null;
      final receipt = Receipt(
        plan,
        method,
        'DEMO-${method.name.toUpperCase()}-${10001 + _serial++}',
      );
      onPaid?.call(receipt);
      return _current = receipt;
    } finally {
      _busy = false;
    }
  }
}
