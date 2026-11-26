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
    await sendSmsOTP({ identifier, code, label });
  }
}

async function sendSmsOTP({ identifier, code, label }) {
  const provider = (process.env.SMS_PROVIDER || '').toLowerCase();
  const message = `ZOVA — ${label} : votre code de verification est ${code}. Valable 5 min.`;

  if (provider === 'twilio') {
    const sid = process.env.TWILIO_ACCOUNT_SID;
    const token = process.env.TWILIO_AUTH_TOKEN;
    const from = process.env.TWILIO_FROM_NUMBER;
    if (!sid || !token || !from) {
      throw { status: 500, message: 'Configuration Twilio manquante', code: 'SMS_CONFIG_ERROR' };
    }
    const auth = Buffer.from(`${sid}:${token}`).toString('base64');
    const body = new URLSearchParams({ To: identifier, From: from, Body: message });
    const res = await fetch(`https://api.twilio.com/2010-04-01/Accounts/${sid}/Messages.json`, {
      method: 'POST',
      headers: { Authorization: `Basic ${auth}`, 'Content-Type': 'application/x-www-form-urlencoded' },
      body: body.toString(),
    });
    if (!res.ok) {
      const errText = await res.text();
      throw { status: 502, message: `Échec envoi SMS Twilio: ${errText}`, code: 'SMS_SEND_ERROR' };
    }
    return;
  }

  if (provider === 'africastalking') {
    const apiKey = process.env.AT_API_KEY;
    const username = process.env.AT_USERNAME;
    if (!apiKey || !username) {
      throw { status: 500, message: 'Configuration Africa\'s Talking manquante', code: 'SMS_CONFIG_ERROR' };
    }
    const body = new URLSearchParams({ username, to: identifier, message });
    const res = await fetch('https://api.africastalking.com/version1/messaging', {
      method: 'POST',
      headers: { apiKey, Accept: 'application/json', 'Content-Type': 'application/x-www-form-urlencoded' },
      body: body.toString(),
    });
    if (!res.ok) {
      const errText = await res.text();
      throw { status: 502, message: `Échec envoi SMS Africa's Talking: ${errText}`, code: 'SMS_SEND_ERROR' };
    }
    return;
  }

  if (process.env.NODE_ENV === 'production') {
    throw { status: 500, message: 'Aucun fournisseur SMS configuré (SMS_PROVIDER)', code: 'SMS_NOT_CONFIGURED' };
  }
  console.warn(`⚠️ [DEV] SMS_PROVIDER non configuré — OTP SMS non envoyé pour ${identifier}`);
}
