import 'package:drift/drift.dart';
import '../date_converter.dart';
import '../../../features/subscriptions/domain/subscription_values.dart';

class Subscriptions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  IntColumn get amountMinor => integer()();
  TextColumn get currencyCode => text()();
  TextColumn get billingCycle => textEnum<BillingCycle>()();
  IntColumn get billingInterval => integer().withDefault(const Constant(1))();
  TextColumn get nextPaymentDate => text().map(const DateOnlyConverter())();
  IntColumn get billingAnchorDay => integer()();
  TextColumn get category => text()();
  BoolColumn get autoRenew => boolean().withDefault(const Constant(true))();
  TextColumn get status =>
      textEnum<SubscriptionStatus>().withDefault(const Constant('active'))();
  TextColumn get websiteUrl => text().withDefault(const Constant(''))();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  List<String> get customConstraints => [
    'CHECK (amount_minor >= 0)',
    'CHECK (billing_interval BETWEEN 1 AND 120)',
    'CHECK (billing_anchor_day BETWEEN 1 AND 31)',
  ];
}

@DataClassName('RenewalRecord')
class SubscriptionPayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get subscriptionId =>
      integer().references(Subscriptions, #id, onDelete: KeyAction.cascade)();
  IntColumn get amountMinor => integer()();
  TextColumn get currencyCode => text()();
  TextColumn get paymentDate => text().map(const DateOnlyConverter())();
  DateTimeColumn get createdAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {subscriptionId, paymentDate},
  ];
}
