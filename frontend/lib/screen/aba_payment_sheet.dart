import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../providers/order_provider.dart';
import '../services/api_service.dart';
import '../utils/app_colors.dart';

/// Shows the ABA PayWay checkout as a bottom-sheet popup.
///
/// [fields]  — the complete form fields map returned by /api/payments/initiate
/// [action]  — ABA purchase URL (e.g. https://checkout-sandbox.payway.com.kh/...)
/// [sdkUrl]  — ABA checkout2-0.js URL (sandbox or production)
///
/// Returns `true` if payment confirmed, `false` if cancelled, `null` on dismiss.
Future<bool?> showAbaPaymentSheet(
  BuildContext context, {
  required String orderId,
  required String tranId,
  required double amount,
  required Map<String, dynamic> fields,
  required String action,
  required String sdkUrl,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) => _AbaPaymentSheet(
      orderId: orderId,
      tranId: tranId,
      amount: amount,
      fields: fields,
      action: action,
      sdkUrl: sdkUrl,
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────

class _AbaPaymentSheet extends StatefulWidget {
  final String orderId;
  final String tranId;
  final double amount;
  final Map<String, dynamic> fields;
  final String action;
  final String sdkUrl;

  const _AbaPaymentSheet({
    required this.orderId,
    required this.tranId,
    required this.amount,
    required this.fields,
    required this.action,
    required this.sdkUrl,
  });

  @override
  State<_AbaPaymentSheet> createState() => _AbaPaymentSheetState();
}

class _AbaPaymentSheetState extends State<_AbaPaymentSheet> {
  late final WebViewController _controller;
  bool _webViewReady = false;
  bool _paid         = false;
  Timer? _pollTimer;

  // Poll every 5 seconds — only AFTER the page finishes loading
  static const _pollInterval = Duration(seconds: 5);

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      _initWebView();
    } else {
      _webViewReady = true;
      _openWebCheckout();
      _startPolling();
    }
  }

  Future<void> _openWebCheckout() async {
    try {
      final token = await ApiService().getAccessToken();
      final url = '${ApiService().baseUrl}/api/payments/checkout-page/${widget.orderId}?token=$token';
      final uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Error launching web checkout: $e');
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  // ── Build HTML (same pattern as Pospage.tsx) ──────────────────────────────

  String _buildHtml() {
    // Build hidden inputs from every field in the payload
    final inputs = widget.fields.entries.map((e) {
      final k = _escapeHtml(e.key);
      final v = _escapeHtml(e.value?.toString() ?? '');
      return '<input type="hidden" name="$k" value="$v" />';
    }).join('\n    ');

    return '''<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <style>
    body { margin: 0; padding: 0; background: #ffffff; }
  </style>
  <!-- ABA PayWay SDK — same as checkout.payway.com.kh used on web -->
  <script src="${widget.sdkUrl}"></script>
</head>
<body>
  <!-- Hidden form — AbaPayway.checkout() reads this form by id -->
  <form id="aba_merchant_request"
        method="POST"
        action="${widget.action}"
        target="aba_webservice">
    $inputs
  </form>

  <script>
    // Exactly matching Pospage.tsx:
    //   document.body.appendChild(form)
    //   AbaPayway?.checkout()
    function triggerCheckout() {
      if (typeof AbaPayway !== 'undefined') {
        AbaPayway.checkout();
      } else {
        setTimeout(triggerCheckout, 300);
      }
    }
    window.addEventListener('load', triggerCheckout);
  </script>
</body>
</html>''';
  }

  String _escapeHtml(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('"', '&quot;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');

  // ── WebView init ──────────────────────────────────────────────────────────

  void _initWebView() async {
    _controller = WebViewController();
    if (!kIsWeb) {
      _controller
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.white)
        ..setOnConsoleMessage((message) {
          debugPrint('WebView Console: ${message.message}');
        })
        ..setNavigationDelegate(NavigationDelegate(
          onPageFinished: (url) {
            if (!mounted) return;
            if (!_webViewReady) {
              setState(() => _webViewReady = true);
              _startPolling();
            }
            // If the success page loaded, auto-confirm via checkNow with a short delay
            // (backend has already marked payment Paid via continue_success_url handler)
            if (url.contains('/api/payments/success') ||
                url.contains('/payments/success')) {
              debugPrint('WebView loaded success page — triggering final check');
              _pollTimer?.cancel();
              Future.delayed(const Duration(milliseconds: 500), _checkNow);
            }
          },
          onWebResourceError: (err) {
            debugPrint('WebView Resource Error: ${err.errorCode} - ${err.description} for ${err.url}');
            // Ignore ABA deep-link errors
            if (err.url?.startsWith('abapay://') == true) return;
          },
          onNavigationRequest: (req) {
            final url = req.url.toLowerCase();

            // Let /success URL load — the backend will auto-confirm the payment.
            // We catch the page via onPageFinished above.
            if (url.contains('/api/payments/success') ||
                url.contains('/payments/success')) {
              debugPrint('Navigating to success URL: ${req.url}');
              return NavigationDecision.navigate;
            }

            if (url.contains('/api/payments/cancel') ||
                url.contains('/payments/cancel')) {
              _cancel();
              return NavigationDecision.prevent;
            }

            // Intercept and prevent non-http/https schemes (e.g. intent://, abapay://)
            if (!req.url.startsWith('http://') && !req.url.startsWith('https://')) {
              debugPrint('Intercepted custom scheme deep link: ${req.url}');
              _launchExternalApp(req.url);
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
        ));

      try {
        final token = await ApiService().getAccessToken();
        final url = '${ApiService().baseUrl}/api/payments/checkout-page/${widget.orderId}?token=$token';
        debugPrint('WebView loading URL: $url');
        _controller.loadRequest(Uri.parse(url));
      } catch (e) {
        debugPrint('Error loading webview request: $e');
      }
    } else {
      // On Web, webview_flutter_web doesn't support NavigationDelegate.
      // So we set _webViewReady to true and start polling after a short delay.
      _webViewReady = true;
      Timer(const Duration(seconds: 2), () {
        if (mounted) {
          _startPolling();
        }
      });
    }
  }

  // ── Polling ───────────────────────────────────────────────────────────────

  void _startPolling() {
    // Ensure only one timer at a time
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollInterval, (_) => _checkNow());
  }

  Future<void> _checkNow() async {
    if (!mounted || _paid) return;

    final orderProvider = Provider.of<OrderProvider>(context, listen: false);
    final result = await orderProvider.checkTransaction(widget.tranId);
    if (result == null || !mounted) return;

    final bool paid = result['paid'] == true;
    final String orderStatus = result['order']?['status']?.toString() ?? '';

    if (paid || orderStatus == 'Completed' || orderStatus == 'Paid') {
      _onPaymentConfirmed();
    }
  }

  // ── Handlers ──────────────────────────────────────────────────────────────

  void _onPaymentConfirmed() {
    _pollTimer?.cancel();
    if (!mounted || _paid) return;
    setState(() => _paid = true);
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) Navigator.of(context).pop(true);
    });
  }

  void _cancel() {
    _pollTimer?.cancel();
    if (mounted) Navigator.of(context).pop(false);
  }

  Future<void> _launchExternalApp(String url) async {
    try {
      debugPrint('Attempting to launch external app URL: $url');
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }

      // If it starts with intent://, attempt to extract the scheme and build a proper custom URI scheme URL
      if (url.startsWith('intent://')) {
        String parsedUrl = url;
        final intentMatch = RegExp(r'#Intent;scheme=([^;]+);').firstMatch(url);
        if (intentMatch != null && intentMatch.groupCount >= 1) {
          final scheme = intentMatch.group(1)!;
          parsedUrl = url.replaceFirst('intent://', '$scheme://');
        } else {
          parsedUrl = url.replaceFirst('intent://', 'abamobilebank://');
        }

        // Remove the #Intent;... fragment at the end
        final hashIdx = parsedUrl.indexOf('#Intent;');
        if (hashIdx != -1) {
          parsedUrl = parsedUrl.substring(0, hashIdx);
        }

        debugPrint('Parsed intent URL to: $parsedUrl');
        final parsedUri = Uri.parse(parsedUrl);
        if (await canLaunchUrl(parsedUri)) {
          await launchUrl(parsedUri, mode: LaunchMode.externalApplication);
        } else {
          // Fallback: try launching the parsed scheme URL directly anyway, in case queries list was missed
          debugPrint('canLaunchUrl returned false for parsed URI. Trying launchUrl directly...');
          await launchUrl(parsedUri, mode: LaunchMode.externalApplication);
        }
      }
    } catch (e) {
      debugPrint('Error launching deep link: $e');
    }
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;

    return Container(
      height: screenH * 0.90,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _paid
                ? _buildSuccess()
                : (kIsWeb ? _buildWebInstruction() : _buildWebView()),
          ),
        ],
      ),
    );
  }

  Widget _buildWebInstruction() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF00577B).withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.open_in_new_rounded,
                color: Color(0xFF00577B),
                size: 64,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Complete Payment on ABA PayWay',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'We have opened the ABA checkout page in a new browser tab.\nIf it did not open, or if you closed it, click the button below.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _openWebCheckout,
              icon: const Icon(Icons.launch_rounded, size: 18),
              label: const Text('Open Payment Page'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00577B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: const Color(0xFF00577B).withOpacity(0.8),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Waiting for payment confirmation...',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: const BoxDecoration(
        color: Color(0xFF00577B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: const BoxDecoration(
              color: Colors.white, shape: BoxShape.circle),
            child: const Center(
              child: Text('a',
                  style: TextStyle(
                    color: Color(0xFF00577B),
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  )),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ABA PayWay',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    )),
                Text('Scan QR code to complete payment',
                    style: TextStyle(color: Colors.white70, fontSize: 11)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '\$${widget.amount.toStringAsFixed(2)}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
          IconButton(
            onPressed: _cancel,
            icon: const Icon(Icons.close_rounded,
                color: Colors.white70, size: 22),
            tooltip: 'Cancel',
          ),
        ],
      ),
    );
  }

  Widget _buildWebView() {
    return Stack(
      children: [
        WebViewWidget(controller: _controller),

        // Loading overlay until SDK fires
        if (!_webViewReady)
          Container(
            color: Colors.white,
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Color(0xFF00577B)),
                  SizedBox(height: 16),
                  Text(
                    'Opening ABA PayWay...',
                    style: TextStyle(
                      color: Color(0xFF00577B),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Polling badge (non-intrusive)
        if (_webViewReady)
          Positioned(
            bottom: 12, left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 10, height: 10,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text('Waiting for payment...',
                        style:
                            TextStyle(color: Colors.white, fontSize: 11)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSuccess() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_rounded,
                color: Colors.green, size: 72),
          ),
          const SizedBox(height: 20),
          const Text('Payment Confirmed!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              )),
          const SizedBox(height: 8),
          Text('Your order has been paid successfully.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
        ],
      ),
    );
  }
}
