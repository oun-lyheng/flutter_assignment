import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/api_service.dart';
import '../utils/app_colors.dart';

class CheckoutWebViewScreen extends StatefulWidget {
  final String orderId;
  final double totalAmount;

  const CheckoutWebViewScreen({
    Key? key,
    required this.orderId,
    required this.totalAmount,
  }) : super(key: key);

  @override
  State<CheckoutWebViewScreen> createState() => _CheckoutWebViewScreenState();
}

class _CheckoutWebViewScreenState extends State<CheckoutWebViewScreen> {
  // Nullable so build() is safe before the async init completes.
  WebViewController? _controller;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  Future<void> _initWebView() async {
    // Reset state for fresh/retry attempts.
    if (mounted) {
      setState(() {
        _controller = null;
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final apiService = ApiService();
      final token = await apiService.getAccessToken();
      final url =
          '${apiService.baseUrl}/api/payments/checkout-page/${widget.orderId}';

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0x00000000))
        ..setNavigationDelegate(
          NavigationDelegate(
            onProgress: (int progress) {
              // Can be used for a progress indicator if needed
            },
            onPageStarted: (String url) {
              if (mounted) {
                setState(() {
                  _isLoading = true;
                  _errorMessage = null;
                });
              }
            },
            onPageFinished: (String url) {
              if (mounted) {
                setState(() {
                  _isLoading = false;
                });
              }
            },
            onWebResourceError: (WebResourceError error) {
              // Skip errors related to deep-link attempts (e.g. abapay://)
              if (error.url?.startsWith('abapay://') == true) return;

              if (mounted) {
                setState(() {
                  _isLoading = false;
                  _errorMessage = 'Connection error. Please try again.';
                });
              }
            },
            onNavigationRequest: (NavigationRequest request) {
              final targetUrl = request.url.toLowerCase();

              if (targetUrl.contains('/payments/success')) {
                Navigator.of(context).pop(true);
                return NavigationDecision.prevent;
              }

              if (targetUrl.contains('/payments/cancel')) {
                Navigator.of(context).pop(false);
                return NavigationDecision.prevent;
              }

              return NavigationDecision.navigate;
            },
          ),
        )
        ..loadRequest(
          Uri.parse(url),
          headers: token != null ? {'Authorization': 'Bearer $token'} : {},
        );

      // Only assign to state once everything is set up.
      if (mounted) {
        setState(() {
          _controller = controller;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load checkout portal.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF00577B),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.white),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        title: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text(
                  'a',
                  style: TextStyle(
                    color: Color(0xFF00577B),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'sans-serif',
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'ABA PayWay Checkout',
              style: TextStyle(
                color: AppColors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          // ----- Error state -----
          if (_errorMessage != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: AppColors.red, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.secondary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _initWebView,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00577B),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Retry',
                          style: TextStyle(color: AppColors.white)),
                    ),
                  ],
                ),
              ),
            )
          // ----- WebView ready -----
          else if (_controller != null)
            WebViewWidget(controller: _controller!),

          // ----- Loading spinner (shown during init AND page load) -----
          if (_isLoading && _errorMessage == null)
            const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF00577B),
              ),
            ),
        ],
      ),
    );
  }
}
