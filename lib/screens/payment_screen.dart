import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme.dart';

/// Unified result returned to AddBusinessScreen regardless of payment method
class PaymentResult {
  final String expiresOn;
  final String ref;
  final String method; // 'paypal' | 'bank' | 'cash' | 'linktopay' | 'cashtapp'
  PaymentResult({required this.expiresOn, required this.ref, required this.method});
}

// ─────────────────────────────────────────────────────────────────────────────
/// Main payment chooser screen — shows all payment options available in Jamaica
// ─────────────────────────────────────────────────────────────────────────────
class PaymentChooserScreen extends StatelessWidget {
  final String businessId;
  final String businessName;
  const PaymentChooserScreen({super.key, required this.businessId, required this.businessName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose Payment Method')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // ── Header ────────────────────────────────────────────────────
            const Text('SpotJA — Subscribe',
                style: TextStyle(color: kYellow, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('List your business for \$5.00 USD/month · 30 days',
                style: const TextStyle(color: kTextSecondary, fontSize: 13)),
            const SizedBox(height: 8),
            Row(children: const [
              Icon(Icons.lock, color: kYellow, size: 14),
              SizedBox(width: 4),
              Text('🔒 Secure Payment', style: TextStyle(color: kTextSecondary, fontSize: 11)),
            ]),
            const SizedBox(height: 28),

            Text('PAYMENT OPTIONS', style: sectionLabel()),
            const SizedBox(height: 16),

            // ── PayPal (Sandbox) ──────────────────────────────────────────
            _PayOption(
              icon: '💳', title: 'PayPal', subtitle: 'Pay securely with PayPal (sandbox)',
              badge: 'INTERNATIONAL',
              onTap: () async {
                final result = await Navigator.push<PaymentResult>(context,
                    MaterialPageRoute(builder: (_) => _PayPalWebScreen(
                        businessId: businessId, businessName: businessName)));
                if (result != null && context.mounted) Navigator.pop(context, result);
              },
            ),
            const SizedBox(height: 12),

            // ── Link to Pay / NCB / Scotia (WebView redirect) ────────────
            _PayOption(
              icon: '🏦', title: 'Link to Pay', subtitle: 'NCB / Scotiabank / CIBC online banking',
              badge: 'JAMAICA',
              onTap: () async {
                final result = await Navigator.push<PaymentResult>(context,
                    MaterialPageRoute(builder: (_) => _LinkToPayScreen(
                        businessId: businessId, businessName: businessName)));
                if (result != null && context.mounted) Navigator.pop(context, result);
              },
            ),
            const SizedBox(height: 12),

            // ── CashTapp (Jamaica fintech) ────────────────────────────────
            _PayOption(
              icon: '📱', title: 'CashTapp', subtitle: 'Pay via CashTapp mobile wallet (Jamaica)',
              badge: 'JAMAICA',
              onTap: () async {
                final result = await Navigator.push<PaymentResult>(context,
                    MaterialPageRoute(builder: (_) => _CashTappScreen(
                        businessId: businessId, businessName: businessName)));
                if (result != null && context.mounted) Navigator.pop(context, result);
              },
            ),
            const SizedBox(height: 12),

            // ── Bank Transfer ─────────────────────────────────────────────
            _PayOption(
              icon: '🏛', title: 'Bank Transfer', subtitle: 'Transfer directly to SpotJA\'s JMD account',
              badge: 'MANUAL',
              onTap: () async {
                final result = await Navigator.push<PaymentResult>(context,
                    MaterialPageRoute(builder: (_) => _BankTransferScreen(
                        businessId: businessId, businessName: businessName)));
                if (result != null && context.mounted) Navigator.pop(context, result);
              },
            ),
            const SizedBox(height: 12),

            // ── Cash on Delivery ─────────────────────────────────────────
            _PayOption(
              icon: '💵', title: 'Cash / Pay on Arrival',
              subtitle: 'Contact us to arrange cash payment in Jamaica',
              badge: 'MANUAL',
              onTap: () async {
                final result = await Navigator.push<PaymentResult>(context,
                    MaterialPageRoute(builder: (_) => _CashScreen(
                        businessId: businessId, businessName: businessName)));
                if (result != null && context.mounted) Navigator.pop(context, result);
              },
            ),
          ]),
        ),
      ),
    );
  }
}

// ─── Re-usable option card ────────────────────────────────────────────────────
class _PayOption extends StatelessWidget {
  final String icon, title, subtitle, badge;
  final VoidCallback onTap;
  const _PayOption({required this.icon, required this.title, required this.subtitle,
      required this.badge, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? kSurface : kLightSurface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isDark ? kBorder : kLightBorder),
          ),
          child: Row(children: [
            Text(icon, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: kYellow.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4)),
                  child: Text(badge, style: const TextStyle(color: kYellow, fontSize: 9,
                      fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                ),
              ]),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(
                  fontSize: 12, color: isDark ? kTextSecondary : kLightTextSecondary)),
            ])),
            Icon(Icons.chevron_right, color: isDark ? kTextSecondary : kLightTextSecondary),
          ]),
        ),
      ),
    );
  }
}

// ─── Shared helper ────────────────────────────────────────────────────────────
Future<PaymentResult> _recordAndReturn(String businessId, String businessName, String method) async {
  final uid     = FirebaseAuth.instance.currentUser!.uid;
  final now     = DateTime.now().add(const Duration(days: 30));
  final expStr  = '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';
  final ref     = '${method.toUpperCase()}-${DateTime.now().millisecondsSinceEpoch.toRadixString(16).toUpperCase().substring(0,8)}';
  await FirebaseDatabase.instance.ref('Users/$uid/subscriptions/pending').set({
    'businessId': businessId, 'businessName': businessName,
    'expiresOn': expStr, 'paymentRef': ref, 'method': method, 'active': true,
  });
  return PaymentResult(expiresOn: expStr, ref: ref, method: method);
}

// ─────────────────────────────────────────────────────────────────────────────
// 1. PayPal WebView (sandbox)
// ─────────────────────────────────────────────────────────────────────────────
class _PayPalWebScreen extends StatefulWidget {
  final String businessId, businessName;
  const _PayPalWebScreen({required this.businessId, required this.businessName});
  @override State<_PayPalWebScreen> createState() => _PayPalWebScreenState();
}

class _PayPalWebScreenState extends State<_PayPalWebScreen> {
  late final WebViewController _wc;
  bool _loading = true;

  static const _ppBusiness = 'sb-dfy4v50437682@business.example.com';
  static const _returnUrl  = 'https://spotja.app/payment/success';
  static const _cancelUrl  = 'https://spotja.app/payment/cancel';

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    _wc = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) => setState(() => _loading = true),
        onPageFinished: (_) => setState(() => _loading = false),
        onNavigationRequest: (req) {
          if (req.url.startsWith(_returnUrl)) { _onSuccess(); return NavigationDecision.prevent; }
          if (req.url.startsWith(_cancelUrl)) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment cancelled')));
            Navigator.pop(context); return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadHtmlString(_form(uid));
  }

  String _form(String uid) => '''<!DOCTYPE html><html><head>
<meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<style>body{background:#111;display:flex;align-items:center;justify-content:center;height:100vh;margin:0;}
p{color:#FFD600;font-family:sans-serif;font-size:16px;}</style></head><body>
<p>Redirecting to PayPal…</p>
<form id="f" action="https://www.sandbox.paypal.com/cgi-bin/webscr" method="post">
  <input type="hidden" name="cmd" value="_xclick-subscriptions">
  <input type="hidden" name="business" value="$_ppBusiness">
  <input type="hidden" name="lc" value="JM">
  <input type="hidden" name="item_name" value="SpotJA Business Listing – Monthly">
  <input type="hidden" name="item_number" value="SPOTJA-M">
  <input type="hidden" name="currency_code" value="USD">
  <input type="hidden" name="a3" value="5.00">
  <input type="hidden" name="p3" value="1"><input type="hidden" name="t3" value="M">
  <input type="hidden" name="src" value="1">
  <input type="hidden" name="custom" value="$uid|${widget.businessId}">
  <input type="hidden" name="test_ipn" value="1">
  <input type="hidden" name="return" value="$_returnUrl">
  <input type="hidden" name="cancel_return" value="$_cancelUrl">
  <input type="hidden" name="rm" value="2"><input type="hidden" name="no_note" value="1">
</form><script>document.getElementById('f').submit();</script></body></html>''';

  Future<void> _onSuccess() async {
    final result = await _recordAndReturn(widget.businessId, widget.businessName, 'paypal');
    if (mounted) Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('PayPal — Subscribe'),
      leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
      actions: const [
        Padding(padding: EdgeInsets.only(right: 12),
            child: Center(child: Text('🔒 PayPal Sandbox',
                style: TextStyle(color: kTextSecondary, fontSize: 11)))),
      ],
    ),
    body: Stack(children: [
      WebViewWidget(controller: _wc),
      if (_loading)
        LinearProgressIndicator(minHeight: 4,
            backgroundColor: kSurface, color: kYellow),
    ]),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. Link to Pay — Jamaica online banking
// ─────────────────────────────────────────────────────────────────────────────
class _LinkToPayScreen extends StatefulWidget {
  final String businessId, businessName;
  const _LinkToPayScreen({required this.businessId, required this.businessName});
  @override State<_LinkToPayScreen> createState() => _LinkToPayScreenState();
}

class _LinkToPayScreenState extends State<_LinkToPayScreen> {
  bool _confirming = false;
  String? _selectedBank;

  final _banks = [
    _BankInfo('NCB Jamaica', 'https://www.jncb.com', '🏦'),
    _BankInfo('Scotiabank Jamaica', 'https://jm.scotiabank.com', '🏛'),
    _BankInfo('CIBC FirstCaribbean', 'https://jm.cibcfcib.com', '🏦'),
    _BankInfo('JMMB', 'https://www.jmmb.com', '💼'),
    _BankInfo('Sagicor', 'https://www.sagicorjamaica.com', '🏢'),
  ];

  Future<void> _confirm() async {
    if (_selectedBank == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select your bank')));
      return;
    }
    setState(() => _confirming = true);
    final result = await _recordAndReturn(widget.businessId, widget.businessName, 'linktopay');
    if (mounted) Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Link to Pay')),
      body: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _AmountCard(),
        const SizedBox(height: 24),
        Text('SELECT YOUR BANK', style: sectionLabel()),
        const SizedBox(height: 12),
        ..._banks.map((b) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: _selectedBank == b.name
                ? kYellow.withOpacity(0.15)
                : (isDark ? kSurface : kLightSurface),
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _selectedBank = b.name),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _selectedBank == b.name ? kYellow : (isDark ? kBorder : kLightBorder)),
                ),
                child: Row(children: [
                  Text(b.emoji, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(b.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                  if (_selectedBank == b.name)
                    const Icon(Icons.check_circle, color: kYellow, size: 20),
                ]),
              ),
            ),
          ),
        )),
        const SizedBox(height: 8),
        _InfoBox('You will be redirected to your selected bank\'s secure online payment portal to complete the transaction.', isDark),
        const SizedBox(height: 24),
        SizedBox(height: 54, child: ElevatedButton(
          onPressed: _confirming ? null : _confirm,
          child: _confirming
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kDark))
              : const Text('Proceed to Bank'),
        )),
      ])),
    );
  }
}

class _BankInfo { final String name, url, emoji; _BankInfo(this.name, this.url, this.emoji); }

// ─────────────────────────────────────────────────────────────────────────────
// 3. CashTapp — Jamaica mobile wallet
// ─────────────────────────────────────────────────────────────────────────────
class _CashTappScreen extends StatefulWidget {
  final String businessId, businessName;
  const _CashTappScreen({required this.businessId, required this.businessName});
  @override State<_CashTappScreen> createState() => _CashTappScreenState();
}

class _CashTappScreenState extends State<_CashTappScreen> {
  final _phoneCtrl = TextEditingController();
  bool _confirming = false;

  Future<void> _confirm() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter your CashTapp phone number')));
      return;
    }
    setState(() => _confirming = true);
    final result = await _recordAndReturn(widget.businessId, widget.businessName, 'cashtapp');
    if (mounted) Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('CashTapp')),
      body: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _AmountCard(),
        const SizedBox(height: 24),
        Text('CASHTAPP DETAILS', style: sectionLabel()),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? kSurface : kLightSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isDark ? kBorder : kLightBorder),
          ),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('CashTapp ID', style: TextStyle(color: isDark ? kTextSecondary : kLightTextSecondary)),
              const Text('@spotja', style: TextStyle(color: kYellow, fontWeight: FontWeight.bold)),
            ]),
            const Divider(height: 20),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Amount', style: TextStyle(color: isDark ? kTextSecondary : kLightTextSecondary)),
              const Text('J\$780 / \$5 USD', style: TextStyle(color: kYellow, fontWeight: FontWeight.bold)),
            ]),
          ]),
        ),
        const SizedBox(height: 20),
        Text('YOUR CASHTAPP NUMBER', style: sectionLabel()),
        const SizedBox(height: 6),
        SizedBox(height: 52, child: TextField(controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: spotjaInput(hint: '+1 (876) 555-0000', isDark: isDark))),
        const SizedBox(height: 8),
        _InfoBox('Send J\$780 to @spotja via CashTapp, then enter your phone number above to confirm. Your listing will be activated within 1 hour after verification.', isDark),
        const SizedBox(height: 24),
        SizedBox(height: 54, child: ElevatedButton(
          onPressed: _confirming ? null : _confirm,
          child: _confirming
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kDark))
              : const Text('Confirm CashTapp Payment'),
        )),
      ])),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. Bank Transfer
// ─────────────────────────────────────────────────────────────────────────────
class _BankTransferScreen extends StatefulWidget {
  final String businessId, businessName;
  const _BankTransferScreen({required this.businessId, required this.businessName});
  @override State<_BankTransferScreen> createState() => _BankTransferScreenState();
}

class _BankTransferScreenState extends State<_BankTransferScreen> {
  final _refCtrl = TextEditingController();
  bool _confirming = false;

  Future<void> _confirm() async {
    setState(() => _confirming = true);
    final result = await _recordAndReturn(widget.businessId, widget.businessName, 'bank');
    if (mounted) Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Bank Transfer')),
      body: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _AmountCard(),
        const SizedBox(height: 24),
        Text('BANK DETAILS', style: sectionLabel()),
        const SizedBox(height: 12),
        _BankDetailCard(isDark: isDark, rows: const [
          _DetailRow('Bank', 'National Commercial Bank Jamaica'),
          _DetailRow('Account Name', 'SpotJA Ltd'),
          _DetailRow('Account Number', '123 456 789'),
          _DetailRow('Branch', 'Kingston — Half Way Tree'),
          _DetailRow('Amount', 'J\$780 / \$5.00 USD'),
          _DetailRow('Reference', 'Your business name'),
        ]),
        const SizedBox(height: 20),
        Text('TRANSFER CONFIRMATION', style: sectionLabel()),
        const SizedBox(height: 6),
        SizedBox(height: 52, child: TextField(controller: _refCtrl,
            decoration: spotjaInput(hint: 'e.g. NCB12345', isDark: isDark))),
        const SizedBox(height: 8),
        _InfoBox('Make the transfer then enter your bank reference number above. Your listing will activate within 1–2 business days once payment is confirmed.', isDark),
        const SizedBox(height: 24),
        SizedBox(height: 54, child: ElevatedButton(
          onPressed: _confirming ? null : _confirm,
          child: _confirming
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kDark))
              : const Text('I\'ve Made the Transfer'),
        )),
      ])),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. Cash / Pay on Arrival
// ─────────────────────────────────────────────────────────────────────────────
class _CashScreen extends StatefulWidget {
  final String businessId, businessName;
  const _CashScreen({required this.businessId, required this.businessName});
  @override State<_CashScreen> createState() => _CashScreenState();
}

class _CashScreenState extends State<_CashScreen> {
  bool _confirming = false;
  Future<void> _confirm() async {
    setState(() => _confirming = true);
    final result = await _recordAndReturn(widget.businessId, widget.businessName, 'cash');
    if (mounted) Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Cash / Pay on Arrival')),
      body: Padding(padding: const EdgeInsets.all(24), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _AmountCard(),
        const SizedBox(height: 24),
        Text('HOW IT WORKS', style: sectionLabel()),
        const SizedBox(height: 12),
        _InfoBox(
          '1. Tap "Request Listing" below.\n'
          '2. Our team will contact you within 24 hours.\n'
          '3. Arrange cash payment of J\$780 / \$5.00 USD at our Kingston office.\n'
          '4. Your business will be live within 1 business day.',
          isDark, large: true,
        ),
        const SizedBox(height: 16),
        _InfoBox('📞 Contact: +1 (876) 555-SPOT  |  spotja@gmail.com', isDark),
        const Spacer(),
        SizedBox(height: 54, child: ElevatedButton(
          onPressed: _confirming ? null : _confirm,
          child: _confirming
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kDark))
              : const Text('Request Listing (Pay Later)'),
        )),
      ])),
    );
  }
}

// ─── Shared widgets ───────────────────────────────────────────────────────────
class _AmountCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kYellow.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: kYellow.withOpacity(0.4)),
      ),
      child: Row(children: [
        const Text('💰', style: TextStyle(fontSize: 24)),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Monthly Listing Fee',
              style: TextStyle(color: kYellow, fontWeight: FontWeight.bold, fontSize: 14)),
          Text('\$5.00 USD  ·  ~J\$780  ·  30 days',
              style: TextStyle(color: isDark ? kTextSecondary : kLightTextSecondary, fontSize: 12)),
        ]),
      ]),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String text;
  final bool isDark, large;
  const _InfoBox(this.text, this.isDark, {this.large = false});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: isDark ? kSurfaceVar : kLightSurfaceVar,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(text, style: TextStyle(
        color: isDark ? kTextSecondary : kLightTextSecondary,
        fontSize: large ? 13 : 12, height: 1.6)),
  );
}

class _BankDetailCard extends StatelessWidget {
  final bool isDark;
  final List<_DetailRow> rows;
  const _BankDetailCard({required this.isDark, required this.rows});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: isDark ? kSurface : kLightSurface,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: isDark ? kBorder : kLightBorder),
    ),
    child: Column(children: rows.map((r) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(r.label, style: TextStyle(color: isDark ? kTextSecondary : kLightTextSecondary, fontSize: 12)),
        Flexible(child: Text(r.value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            textAlign: TextAlign.right)),
      ]),
    )).toList()),
  );
}

class _DetailRow {
  final String label, value;
  const _DetailRow(this.label, this.value);
}
