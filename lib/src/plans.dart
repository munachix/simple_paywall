import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'controller.dart';

/// One row in the picker. [id] is the store's product id.
class PaywallPlan {
  const PaywallPlan({required this.id, required this.title, this.note = ''});

  final String id;
  final String title;
  final String note;
}

/// Colors and text styles. Anything left null follows your app's theme.
class PaywallStyle {
  const PaywallStyle({
    this.accent,
    this.onAccent,
    this.card,
    this.border,
    this.text,
    this.muted,
    this.title,
    this.note,
    this.price,
    this.button,
    this.radius = 16,
  });

  final Color? accent, onAccent, card, border, text, muted;
  final TextStyle? title, note, price, button;
  final double radius;
}

/// The plan picker and buy button. The first plan in [plans] starts selected.
class PaywallPlans extends StatefulWidget {
  const PaywallPlans({
    super.key,
    required this.controller,
    required this.plans,
    this.style = const PaywallStyle(),
    this.buttonLabel = _continue,
    this.busyLabel = 'Opening the store…',
    this.unavailableText = 'Subscriptions are not available on this device right now.',
  });

  final PaywallController controller;
  final List<PaywallPlan> plans;
  final PaywallStyle style;
  final String Function(String price) buttonLabel;
  final String busyLabel;
  final String unavailableText;

  static String _continue(String price) => 'Continue · $price';

  @override
  State<PaywallPlans> createState() => _PaywallPlansState();
}

class _PaywallPlansState extends State<PaywallPlans> {
  late final Future<List<ProductDetails>> _products = widget.controller.products();
  String? _pick;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = widget.style;
    final accent = s.accent ?? scheme.primary;
    final onAccent = s.onAccent ?? scheme.onPrimary;
    final card = s.card ?? scheme.surfaceContainerHighest;
    final border = s.border ?? scheme.outlineVariant;
    final text = s.text ?? scheme.onSurface;
    final muted = s.muted ?? scheme.onSurfaceVariant;
    final radius = BorderRadius.circular(s.radius);
    final button = (s.button ?? const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)).copyWith(color: onAccent);

    return FutureBuilder<List<ProductDetails>>(
      future: _products,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator(color: accent)),
          );
        }
        final byId = {for (final p in snap.data ?? const <ProductDetails>[]) p.id: p};
        final shown = [for (final plan in widget.plans) if (byId[plan.id] != null) (plan, byId[plan.id]!)];
        if (shown.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: card, borderRadius: radius, border: Border.all(color: border)),
            child: Text(widget.unavailableText, style: TextStyle(fontSize: 14, color: muted, height: 1.4)),
          );
        }
        final chosen = shown.firstWhere((p) => p.$2.id == _pick, orElse: () => shown.first).$2;
        return Column(
          children: [
            for (final (plan, product) in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Semantics(
                  selected: product.id == chosen.id,
                  button: true,
                  child: Material(
                    color: product.id == chosen.id ? accent.withValues(alpha: 0.14) : card,
                    borderRadius: radius,
                    child: InkWell(
                      borderRadius: radius,
                      onTap: () => setState(() => _pick = product.id),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          border: Border.all(
                            color: product.id == chosen.id ? accent : border,
                            width: product.id == chosen.id ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              product.id == chosen.id ? Icons.radio_button_checked : Icons.radio_button_off,
                              color: product.id == chosen.id ? accent : muted,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(plan.title,
                                      style: (s.title ?? const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))
                                          .copyWith(color: text)),
                                  if (plan.note.isNotEmpty)
                                    Text(plan.note, style: (s.note ?? const TextStyle(fontSize: 12)).copyWith(color: muted)),
                                ],
                              ),
                            ),
                            Text(product.price,
                                style: (s.price ?? const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))
                                    .copyWith(color: text)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            ValueListenableBuilder<bool>(
              valueListenable: widget.controller.busy,
              builder: (context, busy, _) => SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: onAccent,
                    // Stay clearly visible while waiting on the store.
                    disabledBackgroundColor: accent.withValues(alpha: 0.55),
                    disabledForegroundColor: onAccent,
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(borderRadius: radius),
                  ),
                  onPressed: busy ? null : () => widget.controller.buy(chosen),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: busy
                        ? Row(
                            key: const ValueKey('busy'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: onAccent)),
                              const SizedBox(width: 10),
                              Flexible(child: Text(widget.busyLabel, style: button)),
                            ],
                          )
                        : Text(widget.buttonLabel(chosen.price), key: const ValueKey('go'), style: button),
                  ),
                ),
              ),
            ),
            ValueListenableBuilder<String?>(
              valueListenable: widget.controller.error,
              builder: (context, error, _) => error == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(error, style: TextStyle(fontSize: 13, color: accent)),
                    ),
            ),
          ],
        );
      },
    );
  }
}
