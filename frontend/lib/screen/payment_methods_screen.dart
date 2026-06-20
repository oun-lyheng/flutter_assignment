import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({Key? key}) : super(key: key);

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  List<Map<String, dynamic>> _cards = [];
  bool _isLoading = true;

  final List<List<Color>> _cardGradients = [
    [const Color(0xFF2E305C), const Color(0xFF14163C)], // Deep Blue/Black
    [const Color(0xFF0F2027), const Color(0xFF203A43), const Color(0xFF2C5364)], // Teal gradient
    [const Color(0xFF8E2DE2), const Color(0xFF4A00E0)], // Purple gradient
    [const Color(0xFFED213A), const Color(0xFF93291E)], // Crimson gradient
  ];

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  Future<void> _loadCards() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final cardsString = prefs.getString('saved_payment_cards');
      if (cardsString != null) {
        final List<dynamic> decoded = jsonDecode(cardsString);
        setState(() {
          _cards = decoded.map((c) => Map<String, dynamic>.from(c)).toList();
        });
      } else {
        // Populate default dummy cards if empty first time
        _cards = [
          {
            'id': '1',
            'cardHolder': 'John Doe',
            'cardNumber': '4242 5555 1234 5678',
            'expiryDate': '12/28',
            'cardType': 'Visa',
            'cardColorIndex': 0,
            'isDefault': true,
          },
          {
            'id': '2',
            'cardHolder': 'John Doe',
            'cardNumber': '5105 8888 8765 4321',
            'expiryDate': '08/29',
            'cardType': 'Mastercard',
            'cardColorIndex': 2,
            'isDefault': false,
          }
        ];
        await _saveCardsToPrefs();
      }
    } catch (e) {
      debugPrint('[PaymentMethods] Error loading cards: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveCardsToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_payment_cards', jsonEncode(_cards));
    } catch (e) {
      debugPrint('[PaymentMethods] Error saving cards: $e');
    }
  }

  Future<void> _addCard(String holder, String number, String expiry, int colorIndex) async {
    String cardType = 'Generic';
    final trimmedNum = number.replaceAll(' ', '');
    if (trimmedNum.startsWith('4')) {
      cardType = 'Visa';
    } else if (trimmedNum.startsWith('5')) {
      cardType = 'Mastercard';
    }

    final newCard = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'cardHolder': holder.trim().isEmpty ? 'Cardholder Name' : holder.toUpperCase(),
      'cardNumber': number,
      'expiryDate': expiry,
      'cardType': cardType,
      'cardColorIndex': colorIndex,
      'isDefault': _cards.isEmpty, // Default if first card
    };

    setState(() {
      _cards.add(newCard);
    });
    await _saveCardsToPrefs();
  }

  Future<void> _deleteCard(String id) async {
    final deletedCard = _cards.firstWhere((c) => c['id'] == id);
    setState(() {
      _cards.removeWhere((c) => c['id'] == id);
      // If we deleted default card, set another as default
      if (deletedCard['isDefault'] == true && _cards.isNotEmpty) {
        _cards[0]['isDefault'] = true;
      }
    });
    await _saveCardsToPrefs();
  }

  Future<void> _setDefaultCard(String id) async {
    setState(() {
      for (var card in _cards) {
        card['isDefault'] = (card['id'] == id);
      }
    });
    await _saveCardsToPrefs();
  }

  void _showAddCardSheet() {
    final holderController = TextEditingController();
    final numberController = TextEditingController();
    final expiryController = TextEditingController();
    final cvvController = TextEditingController();
    int selectedColor = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              margin: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.add_card_rounded, color: AppColors.primary, size: 24),
                        const SizedBox(width: 10),
                        const Text(
                          'Add Card',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.secondary),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: AppColors.grey),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Card visual preview
                    Container(
                      height: 140,
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: _cardGradients[selectedColor],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: _cardGradients[selectedColor].last.withOpacity(0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ]
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                numberController.text.startsWith('4')
                                    ? 'Visa'
                                    : numberController.text.startsWith('5')
                                        ? 'Mastercard'
                                        : 'Generic Card',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic),
                              ),
                              const Icon(Icons.nfc_rounded, color: Colors.white, size: 20),
                            ],
                          ),
                          Text(
                            numberController.text.isEmpty ? '•••• •••• •••• ••••' : numberController.text,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('CARDHOLDER', style: TextStyle(color: Colors.white60, fontSize: 8)),
                                  Text(
                                    holderController.text.isEmpty ? 'NAME' : holderController.text.toUpperCase(),
                                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('EXPIRES', style: TextStyle(color: Colors.white60, fontSize: 8)),
                                  Text(
                                    expiryController.text.isEmpty ? 'MM/YY' : expiryController.text,
                                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Inputs
                    const Text('Cardholder Name', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.grey)),
                    const SizedBox(height: 6),
                    _buildTextField(
                      controller: holderController,
                      hint: 'e.g. JOHN DOE',
                      onChanged: (_) => setSheetState(() {}),
                    ),
                    const SizedBox(height: 16),

                    const Text('Card Number', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.grey)),
                    const SizedBox(height: 6),
                    _buildTextField(
                      controller: numberController,
                      hint: '0000 0000 0000 0000',
                      keyboard: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(16),
                        _CardNumberInputFormatter(),
                      ],
                      onChanged: (_) => setSheetState(() {}),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Expiry Date', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.grey)),
                              const SizedBox(height: 6),
                              _buildTextField(
                                controller: expiryController,
                                hint: 'MM/YY',
                                keyboard: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(4),
                                  _CardExpiryInputFormatter(),
                                ],
                                onChanged: (_) => setSheetState(() {}),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('CVV', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.grey)),
                              const SizedBox(height: 6),
                              _buildTextField(
                                controller: cvvController,
                                hint: '•••',
                                keyboard: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(3),
                                ],
                                obscure: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Color select
                    const Text('Select Card Style', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.grey)),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(_cardGradients.length, (index) {
                        return GestureDetector(
                          onTap: () {
                            setSheetState(() {
                              selectedColor = index;
                            });
                          },
                          child: Container(
                            width: 50,
                            height: 40,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: _cardGradients[index]),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: selectedColor == index ? AppColors.primary : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 24),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () {
                          final holder = holderController.text.trim();
                          final num = numberController.text.trim();
                          final exp = expiryController.text.trim();
                          final cvv = cvvController.text.trim();

                          if (num.length < 19 || exp.length < 5 || cvv.length < 3) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter valid card details.'),
                                backgroundColor: AppColors.red,
                              ),
                            );
                            return;
                          }

                          _addCard(holder, num, exp, selectedColor);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Card added successfully!'),
                              backgroundColor: AppColors.green,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: const Text('Add This Card', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboard = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    bool obscure = false,
    void Function(String)? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        inputFormatters: inputFormatters,
        obscureText: obscure,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.secondary),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: AppColors.grey, fontSize: 13),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Payment Methods',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.secondary),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.secondary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _cards.isEmpty
              ? _buildEmptyState()
              : _buildCardsList(),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddCardSheet,
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.credit_card_off_rounded, color: AppColors.primary, size: 48),
          ),
          const SizedBox(height: 20),
          const Text(
            'No cards saved',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.secondary),
          ),
          const SizedBox(height: 6),
          const Text(
            'Add a credit or debit card to checkout instantly.',
            style: TextStyle(fontSize: 13, color: AppColors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildCardsList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      itemCount: _cards.length,
      itemBuilder: (context, index) {
        final card = _cards[index];
        final gradient = _cardGradients[card['cardColorIndex'] ?? 0];
        final isDefault = card['isDefault'] ?? false;

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradient,
            ),
            boxShadow: [
              BoxShadow(
                color: gradient.last.withOpacity(0.2),
                blurRadius: 12,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: AspectRatio(
            aspectRatio: 1.6,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        card['cardType'] ?? 'Card',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      Row(
                        children: [
                          if (isDefault)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'DEFAULT',
                                style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                              ),
                            ),
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
                            onSelected: (val) {
                              if (val == 'default') {
                                _setDefaultCard(card['id']);
                              } else if (val == 'delete') {
                                _deleteCard(card['id']);
                              }
                            },
                            itemBuilder: (ctx) => [
                              if (!isDefault)
                                const PopupMenuItem(
                                  value: 'default',
                                  child: Text('Set Default'),
                                ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete Card', style: TextStyle(color: AppColors.red)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    card['cardNumber'] ?? '•••• •••• •••• ••••',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('CARD HOLDER', style: TextStyle(color: Colors.white60, fontSize: 8)),
                            const SizedBox(height: 4),
                            Text(
                              card['cardHolder'] ?? '',
                              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('EXPIRES', style: TextStyle(color: Colors.white60, fontSize: 8)),
                          const SizedBox(height: 4),
                          Text(
                            card['expiryDate'] ?? '',
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// Formatters for credit card input styling
class _CardNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text;
    if (newValue.selection.baseOffset == 0) {
      return newValue;
    }
    var buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      var nonZeroIndex = i + 1;
      if (nonZeroIndex % 4 == 0 && nonZeroIndex != text.length) {
        buffer.write(' ');
      }
    }
    var string = buffer.toString();
    return newValue.copyWith(
      text: string,
      selection: TextSelection.collapsed(offset: string.length),
    );
  }
}

class _CardExpiryInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text;
    if (newValue.selection.baseOffset == 0) {
      return newValue;
    }
    var buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      var nonZeroIndex = i + 1;
      if (nonZeroIndex == 2 && nonZeroIndex != text.length) {
        buffer.write('/');
      }
    }
    var string = buffer.toString();
    return newValue.copyWith(
      text: string,
      selection: TextSelection.collapsed(offset: string.length),
    );
  }
}
