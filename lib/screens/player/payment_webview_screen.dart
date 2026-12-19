import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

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
  
  // 🔥 THE NEW UX STATES
  // 0 = Browsing, 1 = Success, 2 = Failed
  int _transactionState = 0; 

  @override
  void initState() {
    super.initState();
    
    // Initialize the Smart Webview
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            if (mounted) setState(() => _isLoading = false);
          },
          // 🔥 THE INTERCEPTOR ENGINE 🔥
          onNavigationRequest: (NavigationRequest request) {
            // 1. Did ToyyibPay try to send them to our Return URL?
            if (request.url.startsWith('https://jombola.com/success')) {
              
              // 2. Read the URL to see if it was a success or failure
              Uri uri = Uri.parse(request.url);
              String? statusId = uri.queryParameters['status_id'];
              
              // status_id = 1 means SUCCESS!
              if (statusId == '1') {
                _triggerEndGameSequence(true);
              } else {
                _triggerEndGameSequence(false);
              }
              
              return NavigationDecision.prevent; // Stop the browser from moving!
            }
            return NavigationDecision.navigate; // Let normal pages load
          },
        ),
      )
      ..loadRequest(
        Uri.parse(widget.billUrl ?? 'https://dev.toyyibpay.com/${widget.billCode}'),
      );
  }

  // 🔥 THE VICTORY / DEFEAT DELAY ROUTINE
  void _triggerEndGameSequence(bool isSuccess) {
    if (!mounted) return;
    
    // 1. Show the massive overlay
    setState(() {
      _transactionState = isSuccess ? 1 : 2;
    });

    // 2. Hold the screen for 2.5 seconds so they can read it
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) {
        // 3. Finally, pop the screen back to the app!
        Navigator.pop(context, isSuccess);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _transactionState == 0 
        ? AppBar(
            backgroundColor: Colors.black,
            title: const Text("SECURE CHECKOUT", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
            iconTheme: const IconThemeData(color: Colors.white),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context, false), // User cancelled
            ),
          )
        : null, // Hide AppBar during the Victory/Defeat screen
      body: Stack(
        children: [
          // 1. THE ACTUAL BROWSER
          WebViewWidget(controller: _controller),
          
          // 2. THE LOADING SPINNER
          if (_isLoading && _transactionState == 0)
            const Center(
              child: CircularProgressIndicator(color: Color(0xFF39B54A), strokeWidth: 6),
            ),

          // 3. 🔥 THE SUCCESS OVERLAY
          if (_transactionState == 1)
            Container(
              width: double.infinity,
              height: double.infinity,
              color: const Color(0xFF39B54A), // JomBola Green
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle, color: Colors.black, size: 100),
                  SizedBox(height: 24),
                  Text("PAYMENT\nSECURED.", textAlign: TextAlign.center, style: TextStyle(fontSize: 50, fontWeight: FontWeight.w900, letterSpacing: -2, height: 1.0, color: Colors.black)),
                  SizedBox(height: 16),
                  Text("ROUTING YOU BACK TO HOME SCREEN...", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.black54, letterSpacing: 1)),
                ],
              ),
            ),

          // 4. 🔥 THE FAILURE OVERLAY
          if (_transactionState == 2)
            Container(
              width: double.infinity,
              height: double.infinity,
              color: Colors.redAccent, 
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, color: Colors.white, size: 100),
                  SizedBox(height: 24),
                  Text("TRANSACTION\nFAILED.", textAlign: TextAlign.center, style: TextStyle(fontSize: 50, fontWeight: FontWeight.w900, letterSpacing: -2, height: 1.0, color: Colors.white)),
                  SizedBox(height: 16),
                  Text("RETURNING TO DRAFT ROOM...", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.white70, letterSpacing: 1)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}