import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../data/supabase_client.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';

class PaymentWebviewScreen extends StatefulWidget {
  final String billCode;
  final String? billUrl;

  const PaymentWebviewScreen({
    super.key,
    required this.billCode,
    this.billUrl,
  });

  @override
  _PaymentWebviewScreenState createState() => _PaymentWebviewScreenState();
}

class _PaymentWebviewScreenState extends State<PaymentWebviewScreen> {
  // Native only (webview_flutter has no web implementation — on web we open
  // the ToyyibPay bill URL in a new tab and poll the payments table instead).
  WebViewController? _controller;
  bool _isLoading = true;

  // 0 = browsing, 1 = success, 2 = failed
  int _transactionState = 0;

  // Web fallback state.
  Timer? _pollTimer;
  bool _checking = false;
  String? _webNotice;

  String get _billUrl =>
      widget.billUrl ?? 'https://dev.toyyibpay.com/${widget.billCode}';

  @override
  void initState() {
    super.initState();

    if (kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openExternalTab();
        _startPolling();
      });
      return;
    }

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            if (mounted) setState(() => _isLoading = false);
          },
          onNavigationRequest: (NavigationRequest request) {
            // Did ToyyibPay send them to our Return URL?
            if (request.url.startsWith('https://jombola.com/success')) {
              Uri uri = Uri.parse(request.url);
              String? statusId = uri.queryParameters['status_id'];

              // status_id = 1 means SUCCESS
              if (statusId == '1') {
                _triggerEndGameSequence(true);
              } else {
                _triggerEndGameSequence(false);
              }

              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(_billUrl));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Web fallback: ToyyibPay in a new tab + poll the payments row written by the
  // toyyibpay-callback Edge Function.
  // ---------------------------------------------------------------------------

  Future<void> _openExternalTab() async {
    try {
      await launchUrl(Uri.parse(_billUrl), webOnlyWindowName: '_blank');
    } catch (_) {
      if (mounted) {
        setState(() => _webNotice =
            'Could not open the payment tab automatically. Tap "Open payment page".');
      }
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_transactionState == 0) _pollPaymentStatus();
    });
  }

  Future<void> _pollPaymentStatus({bool manual = false}) async {
    if (_transactionState != 0) return;
    if (manual && mounted) setState(() => _checking = true);

    try {
      final row = await supabase
          .from('payments')
          .select('status')
          .eq('bill_code', widget.billCode)
          .maybeSingle();

      final status = row?['status']?.toString();
      if (!mounted) return;

      if (status == 'paid') {
        _pollTimer?.cancel();
        _triggerEndGameSequence(true);
        return;
      }
      if (manual) {
        setState(() {
          _checking = false;
          _webNotice = status == 'failed'
              ? 'ToyyibPay reported this payment as failed. Tap "Open payment page" to try again.'
              : "We haven't received confirmation yet. Finish the payment in the ToyyibPay tab, then tap check again.";
        });
      } else {
        setState(() => _checking = false);
      }
    } catch (_) {
      if (mounted && manual) {
        setState(() {
          _checking = false;
          _webNotice = "Couldn't check payment status. Check your connection and try again.";
        });
      }
    }
  }

  void _triggerEndGameSequence(bool isSuccess) {
    if (!mounted) return;
    _pollTimer?.cancel();
    setState(() {
      _transactionState = isSuccess ? 1 : 2;
    });
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) {
        Navigator.pop(context, isSuccess);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Ui.canvas,
      appBar: _transactionState == 0
          ? AppBar(
              backgroundColor: Ui.canvas,
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              centerTitle: false,
              title: Text('Secure checkout', style: Ui.display(size: 22, color: Ui.ink)),
              iconTheme: const IconThemeData(color: Ui.ink),
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1, color: Ui.hairline),
              ),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context, false),
              ),
            )
          : null,
      body: _transactionState == 0 && kIsWeb
          ? _buildWebFallback()
          : Stack(
              children: [
                // 1. The browser
                if (_controller != null) WebViewWidget(controller: _controller!),

                // 2. Loading spinner
                if (_isLoading && _transactionState == 0 && _controller != null)
                  const Center(
                    child: CircularProgressIndicator(color: Ui.volt, strokeWidth: 3),
                  ),

                // 3. Success overlay
                if (_transactionState == 1) _buildSuccessOverlay(),

                // 4. Failure overlay
                if (_transactionState == 2) _buildFailureOverlay(),
              ],
            ),
    );
  }

  /// Web-only checkout panel: the ToyyibPay bill opens in a new tab; this
  /// screen polls `payments.status` (set by the server-side callback) and
  /// completes the join when it flips to `paid`.
  Widget _buildWebFallback() {
    return UiBackground(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Ui.pagePad, 20, Ui.pagePad, 28),
          children: [
            const UiEyebrow('ToyyibPay · secure payment'),
            const SizedBox(height: 8),
            UiTitle('Complete payment in the new tab', size: 22),
            const SizedBox(height: 10),
            Text(
              'ToyyibPay opened in a new tab. Finish the FPX / DuitNow payment there, then '
              "come back to this tab — we'll pick up the confirmation automatically and add you to the match.",
              style: Ui.body(size: 13, color: Ui.muted),
            ),
            const SizedBox(height: 18),
            UiCard(
              watermark: 'RM',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const UiEyebrow('Bill code', color: Ui.muted),
                  const SizedBox(height: 6),
                  UiNumber(widget.billCode, size: 18),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Ui.volt),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _checking
                              ? 'Checking payment status…'
                              : 'Waiting for ToyyibPay confirmation…',
                          style: Ui.body(size: 12, color: Ui.muted, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_webNotice != null) ...[
              const SizedBox(height: 12),
              UiErrorBanner(message: _webNotice!),
            ],
            const SizedBox(height: 18),
            UiButton(
              'I\'ve paid — check status',
              onTap: () => _pollPaymentStatus(manual: true),
              busy: _checking,
              arrow: true,
            ),
            const SizedBox(height: 10),
            UiButton(
              'Open payment page again',
              onTap: _openExternalTab,
              variant: UiButtonVariant.ghost,
            ),
            const SizedBox(height: 18),
            Text(
              'Paid already but still stuck? Tap "check status" — confirmation usually arrives within a few seconds of '
              'ToyyibPay approving the payment.',
              style: Ui.body(size: 11.5, color: Ui.dim),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessOverlay() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Ui.volt,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle, color: Ui.onVolt, size: 72),
          const SizedBox(height: 20),
          Text('Payment secured', style: Ui.display(size: 44, color: Ui.onVolt)),
          const SizedBox(height: 10),
          Text(
            'Returning you to the app…',
            style: Ui.body(size: 14, color: Ui.onVolt, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildFailureOverlay() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Ui.canvas,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(width: 3, height: 60, color: Ui.red),
          const SizedBox(height: 16),
          Text('Payment failed', style: Ui.display(size: 44, color: Ui.ink)),
          const SizedBox(height: 10),
          Text(
            'Nothing was charged. Returning you to checkout…',
            textAlign: TextAlign.center,
            style: Ui.body(size: 14, color: Ui.muted),
          ),
        ],
      ),
    );
  }
}
