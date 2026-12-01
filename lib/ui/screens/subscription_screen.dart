import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  static const _plans = [
    ('weekly', 'Weekly', 'TZS 5,000', 5000.0),
    ('monthly', 'Monthly', 'TZS 15,000', 15000.0),
    ('yearly', 'Yearly', 'TZS 120,000', 120000.0),
  ];
  bool _isWorking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Provider.of<AppState>(context, listen: false).loadSubscriptionStatus();
    });
  }

  int _rank(String tier) => const {'weekly': 1, 'monthly': 2, 'yearly': 3}[tier.toLowerCase()] ?? 0;

  String _formatDate(DateTime? date) {
    if (date == null) return 'the end of your current billing period';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Future<void> _cancel(AppState state) async {
    final endDate = _formatDate(state.subscriptionEndDate);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel subscription?'),
        content: Text("Are you sure? You will keep access until $endDate, but it won't renew."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep subscription')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cancel subscription')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isWorking = true);
    final ok = await state.cancelCurrentSubscription();
    if (!mounted) return;
    setState(() => _isWorking = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Subscription cancelled at period end.' : 'Unable to cancel subscription.')));
  }

  Future<void> _upgrade(AppState state, String tier, double amount, String title) async {
    setState(() => _isWorking = true);
    final ok = await state.upgradeSubscription(tier: tier, amount: amount);
    if (!mounted) return;
    setState(() => _isWorking = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? '$title plan activated.' : 'Unable to upgrade subscription.')));
  }

  void _selectPlan(AppState state, String tier, String title, String price, double amount) {
    if (state.hasActiveSubscription) {
      if (_rank(tier) > _rank(state.subscriptionTier)) {
        _upgrade(state, tier, amount, title);
      }
      return;
    }
    state.selectedSubscriptionPlan = title;
    state.selectedSubscriptionPrice = price;
    state.navigateTo('paymentMethod');
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final active = state.hasActiveSubscription;
    final currentTier = state.subscriptionTier.toLowerCase();
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: state.goBack),
        title: const Text('Subscription'), backgroundColor: Colors.white,
        foregroundColor: AppColors.text, elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
        children: [
          Text(active ? 'Manage your subscription' : 'Unlock the full GRMS experience', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: AppColors.text)),
          const SizedBox(height: 6),
          Text(active ? 'Choose a higher tier or manage your current plan.' : 'Select a plan to continue using all platform features.', style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          if (active) ...[
            const SizedBox(height: 18),
            _currentPlanCard(state),
            if (state.subscriptionCancelledAt != null) ...[
              const SizedBox(height: 12),
              _warningBox('Your subscription is cancelled, but you have access until ${_formatDate(state.subscriptionEndDate)}.'),
            ],
          ],
          const SizedBox(height: 20),
          ..._plans.map((plan) {
            final isCurrent = active && plan.$1 == currentTier;
            final isHigher = active && _rank(plan.$1) > _rank(currentTier);
            final label = isCurrent ? 'Current Plan' : isHigher ? 'Upgrade to ${plan.$2}' : 'Select Plan';
            return _PlanCard(
              title: plan.$2, price: plan.$3, bestValue: plan.$1 == 'yearly',
              buttonLabel: label, enabled: !isCurrent && (!active || isHigher) && !_isWorking,
              onSelect: () => _selectPlan(state, plan.$1, plan.$2, plan.$3, plan.$4),
            );
          }),
          if (active) ...[
            const SizedBox(height: 4),
            Center(child: TextButton(
              onPressed: state.subscriptionCancelledAt != null || _isWorking ? null : () => _cancel(state),
              child: const Text('Cancel Subscription', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700)),
            )),
          ],
        ],
      ),
    );
  }

  Widget _currentPlanCard(AppState state) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppColors.primary)),
        child: Row(children: [
          const Icon(Icons.verified_rounded, color: AppColors.success, size: 28),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${_titleForTier(state.subscriptionTier)} Plan - Active', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 4),
            Text('Valid until: ${_formatDate(state.subscriptionEndDate)}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ])),
        ]),
      );

  String _titleForTier(String tier) => tier.isEmpty || tier == 'none' ? 'Current' : '${tier[0].toUpperCase()}${tier.substring(1).toLowerCase()}';

  Widget _warningBox(String text) => Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red.withValues(alpha: 0.25))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.warning_amber_rounded, color: AppColors.danger), const SizedBox(width: 8), Expanded(child: Text(text, style: const TextStyle(color: AppColors.danger, fontSize: 12.5, height: 1.35)))]),
      );
}

class _PlanCard extends StatelessWidget {
  final String title, price, buttonLabel;
  final bool bestValue, enabled;
  final VoidCallback onSelect;
  const _PlanCard({required this.title, required this.price, required this.bestValue, required this.buttonLabel, required this.enabled, required this.onSelect});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: bestValue ? AppColors.primary : AppColors.border, width: bestValue ? 2 : 1)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text))), if (bestValue) Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: AppColors.recruitBlue, borderRadius: BorderRadius.circular(20)), child: const Text('Best Value', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary)))]),
          const SizedBox(height: 8), Text(price, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary)),
          const SizedBox(height: 14), const _Benefit('View security jobs and opportunities'), const _Benefit('Use all available GRMS features'), const _Benefit('Priority access to new opportunities'), const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: enabled ? onSelect : null, style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), child: Text(buttonLabel, style: const TextStyle(fontWeight: FontWeight.w700)))),
        ]),
      );
}

class _Benefit extends StatelessWidget {
  final String text;
  const _Benefit(this.text);
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 7), child: Row(children: [const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.success), const SizedBox(width: 8), Text(text, style: const TextStyle(fontSize: 12.5, color: AppColors.muted))]));
}
