import nodemailer from 'nodemailer';

const LABELS = {
  verify_account: 'Vérification de compte',
  reset_password: 'Réinitialisation du mot de passe',
  '2fa':          'Connexion sécurisée',
};

function createTransporter() {
  return nodemailer.createTransport({
    host:   process.env.SMTP_HOST || 'smtp.gmail.com',
    port:   parseInt(process.env.SMTP_PORT || '587'),
    secure: false,
    auth: {
      user: process.env.SMTP_USER,
      pass: process.env.SMTP_PASS,
    },
  });
}

export async function sendOTP({ identifier, code, channel, purpose }) {
  const label = LABELS[purpose] || purpose;

  if (channel === 'email') {
    try {
      const transporter = createTransporter();
      await transporter.sendMail({
        from:    `"ZOVA" <${process.env.SMTP_USER}>`,
        to:      identifier,
        subject: `${code} — Ton code ZOVA`,
        html: `<!DOCTYPE html><html lang="fr"><head><meta charset="UTF-8"></head>
<body style="margin:0;padding:0;background:#0A0A0F;font-family:'Helvetica Neue',Arial,sans-serif;">
<table width="100%" cellpadding="0" cellspacing="0" style="background:#0A0A0F;padding:40px 20px;">
<tr><td align="center">
<table width="480" cellpadding="0" cellspacing="0" style="background:#13131a;border-radius:20px;border:1px solid #2a2a3a;overflow:hidden;">
<tr><td style="background:linear-gradient(135deg,#7B4DFF,#FF4D8D);padding:32px;text-align:center;">
<h1 style="margin:0;color:#fff;font-size:32px;font-weight:800;letter-spacing:-1px;">ZOVA</h1>
<p style="margin:6px 0 0;color:rgba(255,255,255,0.85);font-size:14px;">${label}</p>
</td></tr>
<tr><td style="padding:40px 32px;text-align:center;">
<p style="margin:0 0 8px;color:#9999aa;font-size:15px;">Ton code de vérification est :</p>
<div style="background:#1a1a2e;border:2px solid #7B4DFF;border-radius:16px;padding:28px;margin:24px 0;">
<span style="font-size:48px;font-weight:800;color:#fff;letter-spacing:14px;">${code}</span>
</div>
<p style="margin:0 0 24px;color:#9999aa;font-size:14px;">⏱️ Ce code expire dans <strong style="color:#fff;">5 minutes</strong></p>
<div style="background:#1a1a2e;border-radius:12px;padding:16px;text-align:left;border:1px solid #2a2a3a;">
<p style="margin:0;color:#9999aa;font-size:12px;line-height:1.8;">
🔒 Si tu n'as pas demandé ce code, ignore cet email.<br>
⚠️ Ne partage jamais ce code avec quelqu'un.<br>
🌍 ZOVA — Shop while you scroll
</p></div></td></tr>
<tr><td style="padding:20px 32px;border-top:1px solid #2a2a3a;text-align:center;">
<p style="margin:0;color:#555566;font-size:11px;">© 2025 ZOVA Inc. — Tous droits réservés</p>
</td></tr>
</table></td></tr></table>
</body></html>`,
      });
      console.log(`✅ Email OTP envoyé → ${identifier}`);
    } catch (err) {
      console.error(`❌ Erreur envoi email:`, err.message);
      throw { status: 500, message: 'Erreur envoi email. Réessaie.', code: 'EMAIL_SEND_ERROR' };
    }
  } else if (channel === 'sms') {
    console.log(`📱 [SMS TODO] Code : ${code} → ${identifier}`);
  }
}
