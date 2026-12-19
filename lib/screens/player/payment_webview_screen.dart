import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../theme/ui.dart';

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
  late final WebViewController _controller;
  bool _isLoading = true;

  // 0 = browsing, 1 = success, 2 = failed
  int _transactionState = 0;

  @override
  void initState() {
    super.initState();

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
      ..loadRequest(
        Uri.parse(widget.billUrl ?? 'https://dev.toyyibpay.com/${widget.billCode}'),
      );
  }

  void _triggerEndGameSequence(bool isSuccess) {
    if (!mounted) return;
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
      body: Stack(
        children: [
          // 1. The browser
          WebViewWidget(controller: _controller),

          // 2. Loading spinner
          if (_isLoading && _transactionState == 0)
            const Center(
              child: CircularProgressIndicator(color: Ui.volt, strokeWidth: 3),
            ),

          // 3. Success overlay
          if (_transactionState == 1)
            Container(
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
            ),

          // 4. Failure overlay
          if (_transactionState == 2)
            Container(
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
            ),
        ],
      ),
    );
  }
}
