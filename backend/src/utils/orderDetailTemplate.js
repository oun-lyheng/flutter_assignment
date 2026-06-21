'use strict';

/**
 * Maps color hex codes to readable names.
 * Falls back to the hex code if no match is found.
 */
const getColorName = (hex) => {
  if (!hex) return 'Unknown';
  let cleanHex = hex.trim().toUpperCase();
  
  // Normalize short hex codes (e.g. #FFF to #FFFFFF)
  if (cleanHex.startsWith('#') && cleanHex.length === 4) {
    cleanHex = '#' + cleanHex[1] + cleanHex[1] + cleanHex[2] + cleanHex[2] + cleanHex[3] + cleanHex[3];
  }

  const colorMap = {
    '#000000': 'Black',
    '#FFFFFF': 'White',
    '#E53935': 'Red',
    '#1E88E5': 'Blue',
    '#4CAF50': 'Green',
    '#757575': 'Grey',
    '#FF9800': 'Orange',
    '#CCCCCC': 'Grey',
    '#FF4400': 'Orange',
    '#00FF00': 'Green',
    '#0000FF': 'Blue',
    '#E5A93C': 'Yellow',
    '#FF0055': 'Pink',
    '#FF00FF': 'Pink',
    '#004C8F': 'Dark Blue',
    // Standard fallbacks
    '#FF0000': 'Red',
    '#808080': 'Grey',
  };

  return colorMap[cleanHex] || hex;
};

/**
 * Builds a clean Telegram Markdown message for a confirmed order payment.
 *
 * @param {object} params
 * @param {object} params.order      - Sequelize Order instance (id, total)
 * @param {object} params.user       - Sequelize User instance (name, email)
 * @param {Array}  params.orderItems - Array of Sequelize OrderItem instances
 * @param {string} params.paymentMethod - Label shown at the bottom (e.g. 'ABA PayWay (QR)')
 * @returns {string} Formatted Telegram message string (Markdown)
 */
const buildOrderPaidMessage = ({ order, user, orderItems, paymentMethod = 'ABA PayWay' }) => {
  const now = new Date().toLocaleString('en-US', {
    timeZone: 'Asia/Phnom_Penh',
    hour12: false,
  });

  const DIVIDER = '━━━━━━━━━━━━━━━━━━━━';

  const itemLines = orderItems.map((item, idx) => {
    const colorName = getColorName(item.color);
    const unitPrice = parseFloat(item.price).toFixed(2);
    const subtotal = (item.price * item.quantity).toFixed(2);

    return [
      `*${idx + 1}. ${item.name}*`,
      `   Color: *${colorName}*  |  Size: *${item.size}*`,
      `   Quantity: ${item.quantity} × $${unitPrice}`,
      `   Subtotal: *$${subtotal}*`,
    ].join('\n');
  }).join('\n\n');

  const lines = [
    `✅ *Payment Confirmed*`,
    DIVIDER,
    `🧾 *Order:*    #${order.id}`,
    `👤 *Customer:* ${user?.name || 'Unknown'}`,
    `📧 *Email:*    ${user?.email || 'N/A'}`,
    `💰 *Total:*    $${parseFloat(order.total).toFixed(2)}`,
    `🕐 *Time:*     ${now}`,
    DIVIDER,
    `*Order Items:*`,
    ``,
    itemLines,
    DIVIDER,
    `💳 *Payment:*  ${paymentMethod}`,
  ];

  return lines.join('\n');
};

module.exports = { buildOrderPaidMessage };

