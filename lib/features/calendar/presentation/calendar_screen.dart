import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../core/utils/renewal_dates.dart';
import '../../../core/widgets/primer_widgets.dart';
import '../../../core/widgets/subscription_widgets.dart';
import '../../subscriptions/domain/payment_occurrence.dart';
import '../../subscriptions/providers/subscription_providers.dart';
import '../providers/calendar_providers.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});
  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focused = dateOnly(DateTime.now());
  DateTime _selected = dateOnly(DateTime.now());
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final payments = ref.watch(
      monthlyPaymentsProvider(DateTime(_focused.year, _focused.month)),
    );
    final events = <DateTime, List<PaymentOccurrence>>{};
    for (final payment in payments.asData?.value ?? <PaymentOccurrence>[]) {
      events.putIfAbsent(dateOnly(payment.date), () => []).add(payment);
    }
    final selected = events[_selected] ?? [];
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SectionHeader(
              title: 'Payment schedule',
              subtitle: 'Plan ahead with all your renewal dates in one place.',
            ),
            const SizedBox(height: 20),
            PrimerCard(
              padding: const EdgeInsets.all(8),
              child: TableCalendar<PaymentOccurrence>(
                firstDay: DateTime(2000),
                lastDay: DateTime(2100, 12, 31),
                focusedDay: _focused,
                selectedDayPredicate: (day) => isSameDay(_selected, day),
                eventLoader: (day) => events[dateOnly(day)] ?? [],
                startingDayOfWeek: StartingDayOfWeek.monday,
                rowHeight: 48 * textScale.clamp(1, 1.6),
                daysOfWeekHeight: 28 * textScale.clamp(1, 2),
                availableGestures: AvailableGestures.horizontalSwipe,
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  leftChevronMargin: EdgeInsets.zero,
                  rightChevronMargin: EdgeInsets.zero,
                ),
                calendarStyle: CalendarStyle(
                  defaultDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  weekendDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  outsideDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  disabledDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  holidayDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  outsideDaysVisible: false,
                  defaultTextStyle: TextStyle(color: colors.onSurface),
                  weekendTextStyle: TextStyle(color: colors.onSurface),
                  todayDecoration: BoxDecoration(
                    color: colors.primaryContainer,
                    border: Border.all(color: colors.secondary),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  todayTextStyle: TextStyle(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                  selectedDecoration: BoxDecoration(
                    color: colors.secondary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  selectedTextStyle: TextStyle(
                    color: colors.onSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  markerDecoration: BoxDecoration(
                    color: colors.primary,
                    shape: BoxShape.circle,
                  ),
                  markersMaxCount: 3,
                  markerSize: 4,
                  cellMargin: const EdgeInsets.all(4),
                ),
                daysOfWeekStyle: DaysOfWeekStyle(
                  weekdayStyle: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                  weekendStyle: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                onDaySelected: (selected, focused) => setState(() {
                  _selected = dateOnly(selected);
                  _focused = focused;
                }),
                onPageChanged: (focused) => setState(() {
                  _focused = focused;
                  _selected = DateTime(focused.year, focused.month);
                }),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              DateFormat.yMMMd().format(_selected),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '${selected.length} ${selected.length == 1 ? 'subscription' : 'subscriptions'}',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            payments.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => LoadError(
                onRetry: () => ref.invalidate(initializationProvider),
              ),
              data: (_) => selected.isEmpty
                  ? const EmptyState(
                      title: 'A clear day',
                      message: 'No subscription payments on this date.',
                      icon: Icons.event_available_outlined,
                    )
                  : PrimerCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (
                            var index = 0;
                            index < selected.length;
                            index++
                          ) ...[
                            if (index > 0) const Divider(),
                            SubscriptionListTile(
                              subscription: selected[index].subscription,
                              paymentDate: selected[index].date,
                              amountMinor: selected[index].amountMinor,
                              currencyCode: selected[index].currencyCode,
                              recorded: selected[index].recorded,
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
