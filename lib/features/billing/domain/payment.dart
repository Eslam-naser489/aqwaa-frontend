import '../../auth/domain/auth.dart';
import '../../learning/domain/catalog.dart';

class Plan {
  final String id;
  final int price;
  final List<Track> tracks;
  Plan.fromJson(Json j)
    : id = j['id'],
      price = j['price'],
      tracks = List.unmodifiable(
        (j['tracks'] as List).map((v) => Track.values.byName(v)),
      );
  Json toJson() => {
    'id': id,
    'price': price,
    'tracks': tracks.map((t) => t.name).toList(),
  };
}

enum PaymentMethod { paymob, fawry, wallet }

class Receipt {
  final Plan plan;
  final PaymentMethod method;
  final String reference;
  const Receipt(this.plan, this.method, this.reference);
}

abstract interface class PaymentService {
  List<Plan> get plans;
  Receipt? get current;
  Future<Receipt?> pay(String planId, PaymentMethod method);
}
