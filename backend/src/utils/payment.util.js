const crypto = require("crypto");

// This function generates a timestamp string in the format YYYYMMDDHHmmss
// It explicitly forces the Asia/Phnom_Penh (Cambodia) timezone.
function getReqTime() {
  const d = new Date();
  const options = {
    timeZone: 'Asia/Phnom_Penh',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
    hour12: false
  };
  const formatter = new Intl.DateTimeFormat('en-US', options);
  const parts = formatter.formatToParts(d);
  
  const partMap = {};
  parts.forEach(p => { partMap[p.type] = p.value; });
  
  // Format: YYYYMMDDHHmmss
  return `${partMap.year}${partMap.month}${partMap.day}${partMap.hour}${partMap.minute}${partMap.second}`;
}

// This function creates a digital signature to prove the request is legitimate and came from you
function signPayWay(raw) {
  console.log("raw signature string:", raw);  
  return crypto
    .createHmac("sha512", process.env.ABA_PAYWAY_API_KEY)
    .update(raw)
    .digest("base64");
}

// This function combines all order fields into one string then signs it.
// It follows the exact official sequence specified by the ABA PayWay documentation:
// req_time + merchant_id + tran_id + amount + items + shipping + ctid + pwt + firstname + lastname + email + phone + type + payment_option + return_url + cancel_url + continue_success_url + return_deeplink + currency + custom_fields + return_params
// It uses default fallback to empty strings "" to prevent literal "undefined" strings from being hashed.
function buildPurchaseHash(payload) {
  const raw =
    (payload.req_time || "") +
    (payload.merchant_id || "") +
    (payload.tran_id || "") +
    (payload.amount || "") +
    (payload.items || "") +
    (payload.shipping || "") +
    (payload.ctid || "") +
    (payload.pwt || "") +
    (payload.firstname || "") +
    (payload.lastname || "") +
    (payload.email || "") +
    (payload.phone || "") +
    (payload.type || "") +
    (payload.payment_option || "") +
    (payload.return_url || "") +
    (payload.cancel_url || "") +
    (payload.continue_success_url || "") +
    (payload.return_deeplink || "") +
    (payload.currency || "") +
    (payload.custom_fields || "") +
    (payload.return_params || "");

  return signPayWay(raw);
}

// format it to base64
const encodeBase64 = (url) => {
  return Buffer.from(url).toString("base64");
};

const buildCheckTransactionHash = ({ req_time, merchant_id, tran_id }) => {
  const raw = (req_time || "") + (merchant_id || "") + (tran_id || "");
  return signPayWay(raw);
};

module.exports = {
  getReqTime,
  buildPurchaseHash,
  encodeBase64,
  buildCheckTransactionHash
};
