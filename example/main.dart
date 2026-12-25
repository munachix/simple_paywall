import 'package:flutter/material.dart';
import 'package:simple_paywall/simple_paywall.dart';

/// Use the product ids you created in Play Console or App Store Connect.
final paywall = PaywallController(productIds: {'pro_yearly', 'pro_monthly'});

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  paywall.start();
  runApp(MaterialApp(
    home: Scaffold(
      appBar: AppBar(title: const Text('Go Pro')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: paywall.entitled,
            builder: (context, pro, _) => pro
                ? const Text('You are subscribed. Thank you!')
                : PaywallPlans(
                    controller: paywall,
                    plans: const [
                      PaywallPlan(id: 'pro_yearly', title: 'Yearly', note: 'Best value'),
                      PaywallPlan(id: 'pro_monthly', title: 'Monthly', note: 'Cancel any time'),
                    ],
                  ),
          ),
          TextButton(onPressed: paywall.restore, child: const Text('Restore purchase')),
        ],
      ),
    ),
  ));
}
