import 'package:flutter/material.dart';
import '../theme.dart';
import 'manage_business_screen.dart';

class SubscriptionSuccessScreen extends StatelessWidget {
  final String businessName, expiresOn, ref, method;
  const SubscriptionSuccessScreen({super.key,
      required this.businessName, required this.expiresOn,
      required this.ref, required this.method});

  String get _methodLabel {
    switch (method) {
      case 'paypal':    return '💳 PayPal';
      case 'bank':      return '🏛 Bank Transfer';
      case 'cashtapp':  return '📱 CashTapp';
      case 'linktopay': return '🏦 Link to Pay';
      case 'cash':      return '💵 Cash on Arrival';
      default:          return '✅ Processed';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Checkmark matching Android btn_yellow circle
            Center(child: Container(
              width: 88, height: 88,
              decoration: BoxDecoration(color: kYellow, borderRadius: BorderRadius.circular(44)),
              alignment: Alignment.center,
              child: const Text('✓', style: TextStyle(fontSize: 44, color: kDark, fontWeight: FontWeight.bold)),
            )),
            const SizedBox(height: 24),
            const Text('Payment Successful!', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 8),
            const Text('Your business is now live on SpotJA.', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: kTextSecondary)),
            const SizedBox(height: 32),

            // Details card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: kSurface, borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: kBorder)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(businessName,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kYellow)),
                const SizedBox(height: 8),
                Text('Active until $expiresOn',
                    style: const TextStyle(fontSize: 13, color: Color(0xFFCCCCCC))),
                if (ref.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('Ref: $ref', style: const TextStyle(fontSize: 11, color: kTextSecondary)),
                ],
                const SizedBox(height: 6),
                Text('Payment: $_methodLabel', style: const TextStyle(fontSize: 12, color: kTextSecondary)),
              ]),
            ),
            const SizedBox(height: 32),

            SizedBox(height: 54, child: ElevatedButton(
              onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const ManageBusinessScreen()), (_) => false),
              child: const Text('⚙   Manage My Business',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            )),
          ]),
        ),
      ),
    );
  }
}
