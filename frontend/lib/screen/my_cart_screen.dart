import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/app_colors.dart';
import '../models/cart_item_model.dart';
import '../providers/cart_provider.dart';
import '../providers/order_provider.dart';
import '../services/api_service.dart';
import 'aba_payment_sheet.dart';

class MyCartScreen extends StatefulWidget {
  final bool showNavBar;
  const MyCartScreen({Key? key, this.showNavBar = true}) : super(key: key);

  @override
  State<MyCartScreen> createState() => _MyCartScreenState();
}

class _MyCartScreenState extends State<MyCartScreen> {
  bool _isPaying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CartProvider>(context, listen: false).fetchCart();
    });
  }

  String _getImageUrl(String path) {
    if (path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '${ApiService().baseUrl}$path';
  }

  void _removeItem(String cartItemId) async {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    await cartProvider.removeFromCart(cartItemId);
  }

  void _updateQuantity(String cartItemId, int newQty) async {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    if (newQty <= 0) {
      await cartProvider.removeFromCart(cartItemId);
    } else {
      await cartProvider.updateQuantity(cartItemId, newQty);
    }
  }

  // ── Checkout flow ──────────────────────────────────────────────────────────

  Future<void> _checkout() async {
    if (_isPaying || !mounted) return;
    setState(() => _isPaying = true);

    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);

    // ── Step 1: Create the order ───────────────────────────────────────────
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final orderData = await cartProvider.checkout();

    if (mounted) Navigator.pop(context); // close loading

    if (!mounted || orderData == null) {
      if (mounted) {
        setState(() => _isPaying = false);
        final errorMsg = cartProvider.errorMessage ?? 'Checkout failed. Please try again.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: AppColors.red,
          ),
        );
      }
      return;
    }

    final orderId = orderData['id']?.toString() ?? '';
    final double total =
        double.tryParse(orderData['total']?.toString() ?? '') ??
            cartProvider.totalAmount;

    // ── Step 2: Generate ABA QR ────────────────────────────────────────────
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final paymentData = await orderProvider.initiatePayment(orderId);

    if (mounted) Navigator.pop(context); // close loading

    if (!mounted) return;

    if (paymentData == null) {
      setState(() => _isPaying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Failed to generate QR code. Please try again.'),
          backgroundColor: AppColors.red,
        ),
      );
      return;
    }

    final String tranId = paymentData['tran_id']?.toString() ?? '';
    final Map<String, dynamic> fields = Map<String, dynamic>.from(paymentData['fields'] ?? {});
    final String action = paymentData['action']?.toString() ?? '';
    final String sdkUrl = paymentData['sdkUrl']?.toString() ?? 'https://checkout.payway.com.kh/plugins/checkout2-0.js';

    setState(() => _isPaying = false);

    // ── Step 3: Show ABA checkout bottom sheet ────────────────────────
    // Exactly like Pospage.tsx: build form from fields + call AbaPayway.checkout()
    final bool? paid = await showAbaPaymentSheet(
      context,
      orderId: orderId,
      tranId: tranId,
      amount: total,
      fields: fields,
      action: action,
      sdkUrl: sdkUrl,
    );

    // ── Step 4: React to result ────────────────────────────────────────────
    if (!mounted) return;

    await Provider.of<CartProvider>(context, listen: false).fetchCart();

    if (paid == true) {
      _showOrderSuccessDialog();
    } else if (paid == false) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Payment cancelled. You can complete it later from Order History.'),
          backgroundColor: AppColors.secondary,
        ),
      );
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'My Cart',
              style: TextStyle(
                color: AppColors.secondary,
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
            Text(
              '${cartProvider.items.length} items',
              style: TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          ],
        ),
        automaticallyImplyLeading: widget.showNavBar,
      ),
      body: cartProvider.isLoading && cartProvider.items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : cartProvider.items.isEmpty
              ? _buildEmpty()
              : _buildCart(cartProvider),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.shopping_bag_outlined,
                color: AppColors.primary, size: 60),
          ),
          const SizedBox(height: 20),
          const Text('Your cart is empty',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.secondary)),
          const SizedBox(height: 8),
          Text('Add some shoes to get started',
              style: TextStyle(color: AppColors.grey, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildCart(CartProvider cartProvider) {
    return Stack(
      children: [
        ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 200),
          itemCount: cartProvider.items.length,
          itemBuilder: (context, index) {
            final item = cartProvider.items[index];
            final product = item.product;

            if (product == null) return const SizedBox.shrink();

            return Dismissible(
              key: Key(item.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  color: AppColors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.delete_outline, color: AppColors.red),
              ),
              onDismissed: (_) => _removeItem(item.id),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: product.imagePath.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.network(
                                _getImageUrl(product.imagePath),
                                width: 80,
                                height: 80,
                                fit: BoxFit.cover,
                                errorBuilder: (c, e, s) => Icon(
                                  Icons.sports_basketball,
                                  size: 40,
                                  color: AppColors.primary.withOpacity(0.3),
                                ),
                              ),
                            )
                          : Icon(Icons.sports_basketball,
                              size: 45,
                              color: AppColors.primary.withOpacity(0.3)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(product.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: AppColors.secondary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text(
                            product.category.isNotEmpty
                                ? '${product.category} • Size ${item.size} • Color ${AppColors.getColorName(item.color)}'
                                : 'Size ${item.size} • Color ${AppColors.getColorName(item.color)}',
                            style: TextStyle(
                                color: AppColors.grey, fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          Text('\$${product.price.toStringAsFixed(0)}',
                              style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15)),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        GestureDetector(
                          onTap: () =>
                              _updateQuantity(item.id, item.quantity + 1),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.add,
                                color: AppColors.white, size: 16),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text('${item.quantity}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppColors.secondary)),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () =>
                              _updateQuantity(item.id, item.quantity - 1),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.lightGrey,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.remove,
                                color: AppColors.darkGrey, size: 16),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        _buildBottomBar(cartProvider),
      ],
    );
  }

  Widget _buildBottomBar(CartProvider cartProvider) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPriceRow(
                'Subtotal',
                '\$${cartProvider.totalAmount.toStringAsFixed(2)}'),
            const SizedBox(height: 8),
            _buildPriceRow('Shipping', 'Free'),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(),
            ),
            _buildPriceRow(
              'Total',
              '\$${cartProvider.totalAmount.toStringAsFixed(2)}',
              isBold: true,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed:
                    (cartProvider.items.isNotEmpty && !_isPaying)
                        ? _checkout
                        : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: _isPaying
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Proceed to Checkout',
                            style: TextStyle(
                                color: AppColors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward_rounded,
                              color: AppColors.white, size: 18),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRow(String label, String value,
      {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                color: isBold ? AppColors.secondary : AppColors.grey,
                fontWeight:
                    isBold ? FontWeight.w800 : FontWeight.normal,
                fontSize: isBold ? 16 : 14)),
        Text(value,
            style: TextStyle(
                color: isBold ? AppColors.primary : AppColors.secondary,
                fontWeight:
                    isBold ? FontWeight.w800 : FontWeight.w600,
                fontSize: isBold ? 18 : 14)),
      ],
    );
  }

  void _showOrderSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.green.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: AppColors.green, size: 48),
                ),
                const SizedBox(height: 16),
                const Text('Payment Confirmed!',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.secondary)),
                const SizedBox(height: 8),
                Text(
                  'Your payment was verified successfully.\nTracking details are added to your alerts feed.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.grey, height: 1.5, fontSize: 13),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Provider.of<CartProvider>(context, listen: false)
                          .fetchCart();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: const Text('Continue Shopping',
                        style: TextStyle(
                            color: AppColors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}