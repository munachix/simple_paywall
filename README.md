# simple_paywall

A small subscription paywall for Flutter, built on the official [`in_app_purchase`](https://pub.dev/packages/in_app_purchase) plugin. No third-party billing service and no extra fees: you pay only the store's cut.

- `PaywallController`: loads prices, buys, restores, and remembers whether the person is subscribed.
- `PaywallPlans`: the plan picker and buy button, styled from your theme or your own colors.
- `PaywallStore`: swap in a fake to test without a store.

## Add it

```yaml
dependencies:
  simple_paywall:
    git:
      url: https://github.com/munachix/simple_paywall.git
```

## Use it

```dart
final paywall = PaywallController(productIds: {'pro_yearly', 'pro_monthly'});
paywall.start(); // once, at app start

PaywallPlans(
  controller: paywall,
  plans: const [
    PaywallPlan(id: 'pro_yearly', title: 'Yearly', note: 'Best value'),
    PaywallPlan(id: 'pro_monthly', title: 'Monthly', note: 'Cancel any time'),
  ],
)

// paywall.entitled is a ValueNotifier<bool>
```

A full screen is in [`example/main.dart`](example/main.dart).

## Before you ship

- Create the subscriptions in Play Console or App Store Connect with the same ids.
- Show your terms, privacy policy, renewal wording and a restore button. Both stores require them.
- The subscription check happens on the phone. If what you sell is worth forging, verify purchases on your server too.
- On Android a lapsed subscription is noticed at the next start. On iOS you need server or receipt checks for that; this package does not do them.
