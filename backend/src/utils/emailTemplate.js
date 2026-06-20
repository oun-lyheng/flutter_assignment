/**
 * Generates a premium HTML email template for OTP codes
 * @param {string} otpCode - The 4-digit verification code
 * @param {string} userName - The name of the user (or email fallback)
 * @param {string} type - The type of OTP ('verification' or 'reset')
 * @returns {string} - Styled HTML string
 */
const getEmailTemplate = (otpCode, userName, type = 'verification') => {
  const isReset = type === 'reset';
  const title = isReset ? 'Reset Your Password' : 'Verify Your Email';
  const preheader = isReset 
    ? 'Verify your password reset request at Nike Shop.' 
    : 'Verify your email address to activate your Nike Account.';
  const introText = isReset
    ? `We received a request to reset your password. Use the verification code below to complete the reset process:`
    : `Thank you for registering at Nike Shop! Please use the verification code below to activate your account and complete your setup:`;
  const cautionText = isReset
    ? 'If you did not request a password reset, please ignore this email or contact support if you suspect unauthorized access.'
    : 'If you did not create a Nike account, you can safely ignore this email.';

  return `
    <!DOCTYPE html>
    <html lang="en">
    <head>
      <meta charset="UTF-8">
      <meta name="viewport" content="width=device-width, initial-scale=1.0">
      <meta http-equiv="X-UA-Compatible" content="IE=edge">
      <title>${title}</title>
      <style>
        body {
          margin: 0;
          padding: 0;
          width: 100% !important;
          background-color: #f7f9fc;
          font-family: 'Outfit', 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif;
          -webkit-font-smoothing: antialiased;
        }
        table {
          border-spacing: 0;
          width: 100%;
        }
        td {
          padding: 0;
        }
        img {
          border: 0;
        }
        .wrapper {
          width: 100%;
          table-layout: fixed;
          background-color: #f7f9fc;
          padding-bottom: 40px;
          padding-top: 40px;
        }
        .main-card {
          background-color: #ffffff;
          margin: 0 auto;
          width: 100%;
          max-width: 550px;
          border-radius: 16px;
          box-shadow: 0 4px 12px rgba(0, 0, 0, 0.05);
          overflow: hidden;
        }
        .header {
          background-color: #0057FF;
          padding: 30px 40px;
          text-align: center;
        }
        .brand-name {
          color: #ffffff;
          font-size: 20px;
          font-weight: 800;
          letter-spacing: 2px;
          text-transform: uppercase;
          margin: 0;
        }
        .content {
          padding: 40px;
        }
        .greeting {
          font-size: 22px;
          font-weight: 700;
          color: #111111;
          margin-top: 0;
          margin-bottom: 15px;
        }
        .intro-text {
          font-size: 15px;
          line-height: 1.6;
          color: #4a5568;
          margin-bottom: 30px;
        }
        .otp-container {
          background-color: #f8fafc;
          border: 1px solid #e2e8f0;
          border-radius: 12px;
          padding: 24px;
          text-align: center;
          margin-bottom: 30px;
        }
        .otp-label {
          font-size: 12px;
          font-weight: 600;
          text-transform: uppercase;
          letter-spacing: 1px;
          color: #718096;
          margin-bottom: 8px;
        }
        .otp-code {
          font-size: 32px;
          font-weight: 800;
          letter-spacing: 6px;
          color: #FF5400; /* Nike Accent Orange */
          margin: 0;
        }
        .expiry-text {
          font-size: 13px;
          color: #a0aec0;
          margin-top: 8px;
          font-weight: 500;
        }
        .caution-text {
          font-size: 13px;
          line-height: 1.5;
          color: #718096;
          border-left: 3px solid #cbd5e0;
          padding-left: 15px;
          margin-bottom: 30px;
        }
        .footer {
          text-align: center;
          padding: 0 40px;
          font-size: 12px;
          color: #a0aec0;
          line-height: 1.5;
        }
        .footer-line {
          border-top: 1px solid #e2e8f0;
          margin-bottom: 20px;
        }
      </style>
    </head>
    <body>
      <center class="wrapper">
        <table class="main-card">
          <tr>
            <td class="header">
              <h1 class="brand-name">Nike E-Commerce</h1>
            </td>
          </tr>
          <tr>
            <td class="content">
              <h2 class="greeting">Hello ${userName || 'Customer'},</h2>
              <p class="intro-text">${introText}</p>
              
              <div class="otp-container">
                <div class="otp-label">One-Time Verification Code</div>
                <div class="otp-code">${otpCode}</div>
                <div class="expiry-text">Expires in 15 minutes</div>
              </div>
              
              <p class="caution-text">${cautionText}</p>
              
              <div class="footer-line"></div>
              <p class="footer">
                This is an automated transmission. Please do not reply directly to this email.<br>
                &copy; 2026 Nike Shoe Shopping Project. All rights reserved.
              </p>
            </td>
          </tr>
        </table>
      </center>
    </body>
    </html>
  `;
};

module.exports = getEmailTemplate;
