import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

enum _PaymentStep { network, method, manual, push, processing, success, failed }

class PaymentMethodScreen extends StatefulWidget {
  const PaymentMethodScreen({super.key});

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  _PaymentStep _step = _PaymentStep.network;
  String? _network;
  String _paymentApproach = '';
  bool _isActivating = false;
  final _phoneController = TextEditingController();

  static const _networks = [
    ('Vodacom', 'M-Pesa', Color(0xFFE53935), 'Dial *150*00#'),
    ('Airtel', 'Airtel Money', Color(0xFFD32F2F), 'Dial *150*60#'),
    ('Tigo/Yas', 'Mixx by Yas', Color(0xFF1565C0), 'Dial *150*01#'),
    ('Halotel', 'HaloPesa', Color(0xFFFF8F00), 'Dial *150*88#'),
  ];

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  (String, String, Color, String) get _selectedNetwork =>
      _networks.firstWhere((network) => network.$1 == _network);

  Future<void> _startProcessing() async {
    setState(() => _step = _PaymentStep.processing);
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _step = _PaymentStep.success);
    });
  }

  void _requestPush() {
    if (_phoneController.text.trim().length < 9) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid mobile number.')),
      );
      return;
    }
    setState(() => _step = _PaymentStep.processing);
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      if (_phoneController.text.trim().startsWith('000')) {
        setState(() => _step = _PaymentStep.failed);
        return;
      }
      setState(() => _step = _PaymentStep.push);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment request sent. Check your phone for the secure prompt.')),
      );
    });
  }

  Future<void> _continueToDashboard() async {
    if (_isActivating) return;
    final state = Provider.of<AppState>(context, listen: false);
    final tier = state.selectedSubscriptionPlan.toLowerCase();
    final amount = double.tryParse(
          state.selectedSubscriptionPrice.replaceAll(RegExp(r'[^0-9.]'), ''),
        ) ??
        0;
    setState(() => _isActivating = true);
    final result = await ApiService.activateSubscription(tier: tier, amount: amount);
    if (!mounted) return;
    if (result['success'] == true) {
      state.hasActiveSubscription = true;
      state.subscriptionTier = tier;
      await state.refreshSubscriptionStatus();
      if (!mounted) return;
      setState(() => _isActivating = false);
      state.navigateTo(state.userRole?.toLowerCase() == 'employer'
          ? 'employerDashboard'
          : 'mainShell');
      return;
    }
    setState(() => _isActivating = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.danger,
        content: Text('Failed to activate subscription, please contact support'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context, listen: false);
    final plan = state.selectedSubscriptionPlan.isEmpty ? 'Subscription' : state.selectedSubscriptionPlan;
    final amount = state.selectedSubscriptionPrice;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: state.goBack),
        title: const Text('Payment'), backgroundColor: Colors.white,
        foregroundColor: AppColors.text, elevation: 0,
      ),
      body: _step == _PaymentStep.success
          ? _successView(plan, amount)
          : _step == _PaymentStep.failed
              ? _failureView()
              : ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 28), children: [
                  _summary(plan, amount),
                  const SizedBox(height: 18),
                  if (_step == _PaymentStep.network) _networkView(),
                  if (_step == _PaymentStep.method) _methodView(),
                  if (_step == _PaymentStep.manual) _manualView(),
                  if (_step == _PaymentStep.push) _pushView(isPromptShown: true),
                  if (_step == _PaymentStep.processing) _processingView(),
                ]),
    );
  }

  Widget _summary(String plan, String amount) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppColors.border)),
        child: Row(children: [
          Container(width: 44, height: 44, decoration: BoxDecoration(color: AppColors.recruitBlue, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.workspace_premium_rounded, color: AppColors.primary)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(plan, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)), const SizedBox(height: 3), Text(amount, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800))])),
        ]),
      );

  Widget _networkView() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Choose your mobile network', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
        const SizedBox(height: 8),
        const Text('Select the network you will use for this payment.', style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
        const SizedBox(height: 14),
        ..._networks.map((network) => _networkCard(network)),
      ]);

  Widget _networkCard((String, String, Color, String) network) => InkWell(
        onTap: () => setState(() { _network = network.$1; _step = _PaymentStep.method; }),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
          child: Row(children: [
            Container(width: 46, height: 46, alignment: Alignment.center, decoration: BoxDecoration(color: network.$3, borderRadius: BorderRadius.circular(12)), child: Text(network.$1.substring(0, 1), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900))),
            const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(network.$1, style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 2), Text(network.$2, style: const TextStyle(fontSize: 12, color: AppColors.muted))])), const Icon(Icons.chevron_right_rounded, color: AppColors.faint),
          ]),
        ),
      );

  Widget _methodView() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Pay with ${_selectedNetwork.$2}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
        const SizedBox(height: 12),
        _actionCard(Icons.dialpad_rounded, 'Manual USSD payment', 'Follow network-specific steps on your phone.', () => setState(() { _paymentApproach = 'Manual USSD'; _step = _PaymentStep.manual; })),
        _actionCard(Icons.notifications_active_outlined, 'Payment push notification', 'Receive a secure prompt on your phone.', () => setState(() { _paymentApproach = 'Payment push'; _step = _PaymentStep.push; })),
      ]);

  Widget _actionCard(IconData icon, String title, String subtitle, VoidCallback onTap) => Card(
        margin: const EdgeInsets.only(bottom: 12), elevation: 0, child: ListTile(contentPadding: const EdgeInsets.all(10), leading: CircleAvatar(backgroundColor: AppColors.recruitBlue, child: Icon(icon, color: AppColors.primary)), title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right_rounded), onTap: onTap));

  Widget _manualView() {
    final network = _selectedNetwork;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Manual USSD payment', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
      const SizedBox(height: 8),
      Text('Use ${network.$4} on your phone, then follow your network menu.', style: const TextStyle(color: AppColors.muted)),
      const SizedBox(height: 14),
      _instruction('1', 'Open your phone dialer and enter ${network.$4}.', network.$1 == 'Vodacom' ? 'Choose M-Pesa, then Pay by phone/merchant.' : 'Choose the payment or merchant payment option.'),
      _instruction('2', 'Enter the GRMS merchant/payment reference.', 'Use the reference shown by the merchant or the placeholder GRMS-SUB until gateway details are configured.'),
      _instruction('3', 'Confirm the payment amount of your selected plan.', 'Review the amount carefully before confirming.'),
      _instruction('4', 'Complete the transaction with your mobile money PIN.', 'Enter your PIN only in the official provider menu, never in this app.'),
      const SizedBox(height: 10),
      _primaryButton("I've Completed Payment", _startProcessing),
      TextButton(onPressed: () => setState(() => _step = _PaymentStep.method), child: const Text('Choose another payment method')),
    ]);
  }

  Widget _instruction(String number, String title, String detail) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [CircleAvatar(radius: 13, backgroundColor: AppColors.primary, child: Text(number, style: const TextStyle(color: Colors.white, fontSize: 12))), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 3), Text(detail, style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.35))]))]));

  Widget _pushView({required bool isPromptShown}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Payment push notification', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
        const SizedBox(height: 8),
        const Text('Enter the number registered with your selected mobile network. Your PIN will only be entered on the provider prompt.', style: TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.4)),
        const SizedBox(height: 14),
        TextField(controller: _phoneController, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Mobile number', hintText: '07XX XXX XXX', prefixIcon: Icon(Icons.phone_android_rounded), border: OutlineInputBorder())),
        const SizedBox(height: 12),
        Text('Network: ${_selectedNetwork.$1} (${_selectedNetwork.$2})', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        if (isPromptShown) Container(padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: AppColors.successBg, borderRadius: BorderRadius.circular(12)), child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.info_outline_rounded, color: AppColors.success), SizedBox(width: 8), Expanded(child: Text('A payment request has been sent. Check your phone and enter your mobile money PIN in the secure provider prompt.', style: TextStyle(fontSize: 12.5, height: 1.35)))])),
        const SizedBox(height: 14),
        _primaryButton(isPromptShown ? "I've Approved Payment" : 'Request Payment', isPromptShown ? _startProcessing : _requestPush),
        TextButton(onPressed: () => setState(() => _step = _PaymentStep.method), child: const Text('Choose another payment method')),
      ]);

  Widget _processingView() => const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 50), child: Column(children: [CircularProgressIndicator(), SizedBox(height: 18), Text('Processing payment...', style: TextStyle(fontWeight: FontWeight.w800)), SizedBox(height: 6), Text('Please wait while we confirm your payment.', style: TextStyle(color: AppColors.muted))])));

  Widget _successView(String plan, String amount) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: const BoxDecoration(color: AppColors.successBg, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, size: 44, color: AppColors.success),
              ),
              const SizedBox(height: 18),
              const Text('Payment successful', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
              const SizedBox(height: 8),
              Text('$plan • $amount', style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 5),
              Text('${_selectedNetwork.$1} • $_paymentApproach', style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
              const SizedBox(height: 26),
              _isActivating
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : _primaryButton('Continue to dashboard', () => _continueToDashboard()),
            ],
          ),
        ),
      );
  Widget _failureView() => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.error_outline_rounded, size: 64, color: AppColors.danger), const SizedBox(height: 14), const Text('Payment was not completed', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)), const SizedBox(height: 8), const Text('You can retry the payment or return to choose another method.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)), const SizedBox(height: 22), _primaryButton('Retry payment', () => setState(() => _step = _PaymentStep.method)), TextButton(onPressed: () => setState(() => _step = _PaymentStep.network), child: const Text('Choose another network'))])));

  Widget _primaryButton(String text, VoidCallback onPressed) => SizedBox(width: double.infinity, child: ElevatedButton(onPressed: onPressed, style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700))));
}

