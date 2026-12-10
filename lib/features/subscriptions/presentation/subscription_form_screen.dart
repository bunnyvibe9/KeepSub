import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/renewal_dates.dart';
import '../../../core/widgets/primer_widgets.dart';
import '../../settings/providers/settings_provider.dart';
import '../domain/subscription_values.dart';
import '../providers/subscription_providers.dart';
import 'subscription_actions.dart';

class SubscriptionFormScreen extends ConsumerWidget {
  const SubscriptionFormScreen({super.key, this.id});
  final int? id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(id == null ? 'Add subscription' : 'Edit subscription'),
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/subscriptions'),
        ),
      ),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            LoadError(onRetry: () => ref.invalidate(settingsProvider)),
        data: (settings) => id == null
            ? _SubscriptionForm(defaultCurrency: settings.defaultCurrency)
            : ref
                  .watch(subscriptionProvider(id!))
                  .when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => LoadError(
                      onRetry: () => ref.invalidate(initializationProvider),
                    ),
                    data: (sub) => sub == null
                        ? const EmptyState(
                            title: 'Subscription not found',
                            message: 'It may have been deleted.',
                          )
                        : _SubscriptionForm(
                            key: ValueKey(sub.id),
                            subscription: sub,
                            defaultCurrency: settings.defaultCurrency,
                          ),
                  ),
      ),
    );
  }
}

class _SubscriptionForm extends ConsumerStatefulWidget {
  const _SubscriptionForm({
    super.key,
    this.subscription,
    required this.defaultCurrency,
  });
  final Subscription? subscription;
  final String defaultCurrency;
  @override
  ConsumerState<_SubscriptionForm> createState() => _SubscriptionFormState();
}

class _SubscriptionFormState extends ConsumerState<_SubscriptionForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name, _price, _interval, _website, _note;
  late String _currency, _category;
  late BillingCycle _cycle;
  late DateTime _date;
  late bool _autoRenew;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final sub = widget.subscription;
    _currency = sub?.currencyCode ?? widget.defaultCurrency;
    _name = TextEditingController(text: sub?.name ?? '');
    _price = TextEditingController(
      text: sub == null ? '' : amountInput(sub.amountMinor, _currency),
    );
    _interval = TextEditingController(text: '${sub?.billingInterval ?? 1}');
    _website = TextEditingController(text: sub?.websiteUrl ?? '');
    _note = TextEditingController(text: sub?.note ?? '');
    _cycle = sub?.billingCycle ?? BillingCycle.monthly;
    _category = sub?.category ?? 'Other';
    _date = dateOnly(sub?.nextPaymentDate ?? DateTime.now());
    _autoRenew = sub?.autoRenew ?? true;
  }

  @override
  void dispose() {
    for (final controller in [_name, _price, _interval, _website, _note]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Next payment date',
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final repository = ref.read(subscriptionRepositoryProvider);
    int? savedId;
    final success = await runMutation(context, () async {
      savedId = await repository.save(
        SubscriptionDraft(
          name: _name.text,
          amountMinor: parseAmount(_price.text, _currency)!,
          currencyCode: _currency,
          billingCycle: _cycle,
          billingInterval: _cycle == BillingCycle.custom
              ? int.parse(_interval.text)
              : 1,
          nextPaymentDate: _date,
          category: _category,
          autoRenew: _autoRenew,
          websiteUrl: _website.text,
          note: _note.text,
        ),
        id: widget.subscription?.id,
      );
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (success) {
      showMessage(
        context,
        widget.subscription == null ? 'Subscription added.' : 'Changes saved.',
      );
      context.go('/subscriptions/$savedId');
    }
  }

  @override
  Widget build(BuildContext context) => ContentWidth(
    maxWidth: 560,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: PrimerCard(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Subscription details',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Keep the essentials in one place.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              PrimerTextField(
                label: 'Name',
                controller: _name,
                hint: 'e.g. ChatGPT Plus',
                maxLength: 200,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a subscription name.'
                    : null,
              ),
              const SizedBox(height: 20),
              PrimerTextField(
                label: 'Price',
                controller: _price,
                hint: '0',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) =>
                    parseAmount(value ?? '', _currency) == null
                    ? 'Enter a price of 0 or more${_currency == 'JPY' ? ' without decimals' : ' (up to 2 decimals)'}.'
                    : null,
              ),
              const SizedBox(height: 20),
              PrimerDropdown<String>(
                label: 'Currency',
                value: _currency,
                items: [
                  for (final currency in currencies)
                    DropdownMenuItem(value: currency, child: Text(currency)),
                ],
                onChanged: (value) => setState(() => _currency = value!),
              ),
              const SizedBox(height: 20),
              PrimerDropdown<BillingCycle>(
                label: 'Billing cycle',
                value: _cycle,
                items: [
                  for (final cycle in BillingCycle.values)
                    DropdownMenuItem(value: cycle, child: Text(cycle.label)),
                ],
                onChanged: (value) => setState(() => _cycle = value!),
              ),
              if (_cycle == BillingCycle.custom) ...[
                const SizedBox(height: 20),
                PrimerTextField(
                  label: 'Every X months',
                  controller: _interval,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    final interval = int.tryParse(value ?? '');
                    return interval == null || interval < 1 || interval > 120
                        ? 'Enter 1 to 120 months.'
                        : null;
                  },
                ),
              ],
              const SizedBox(height: 20),
              Text(
                'Next payment date',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _pickDate,
                child: Row(
                  children: [
                    Expanded(child: Text(DateFormat.yMMMd().format(_date))),
                    const Icon(Icons.calendar_today_outlined, size: 18),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              PrimerDropdown<String>(
                label: 'Category',
                value: _category,
                items: [
                  for (final category in categories)
                    DropdownMenuItem(value: category, child: Text(category)),
                ],
                onChanged: (value) => setState(() => _category = value!),
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Auto renew'),
                subtitle: const Text('Repeat after the next payment.'),
                value: _autoRenew,
                onChanged: (value) => setState(() => _autoRenew = value),
              ),
              const SizedBox(height: 20),
              PrimerTextField(
                label: 'Website (optional)',
                controller: _website,
                hint: 'https://example.com',
                keyboardType: TextInputType.url,
                validator: (value) => isValidWebsite(value ?? '')
                    ? null
                    : 'Enter a complete http or https URL.',
              ),
              const SizedBox(height: 20),
              PrimerTextField(
                label: 'Note (optional)',
                controller: _note,
                maxLines: 4,
                maxLength: 2000,
                hint: 'Plan details, account notes…',
              ),
              const SizedBox(height: 24),
              PrimerButton(
                label: _saving
                    ? 'Saving…'
                    : widget.subscription == null
                    ? 'Save subscription'
                    : 'Save changes',
                onPressed: _saving ? null : _save,
              ),
              const SizedBox(height: 12),
              PrimerButton(
                label: 'Cancel',
                primary: false,
                onPressed: _saving
                    ? null
                    : () => context.canPop()
                          ? context.pop()
                          : context.go('/subscriptions'),
              ),
              if (widget.subscription != null) ...[
                const SizedBox(height: 32),
                SubscriptionActions(
                  subscription: widget.subscription!,
                  allowDelete: true,
                ),
              ],
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    ),
  );
}
