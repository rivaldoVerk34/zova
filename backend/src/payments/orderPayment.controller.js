import * as orderPaymentService from './orderPayment.service.js';
import { verifyIpnSignature } from './gateways/nowpayments.gateway.js';
import { Webhook } from 'fedapay';

export async function initiate(req, res, next) {
  try {
    const data = await orderPaymentService.initiatePayment(req.user.id, {
      orderId: req.body.order_id,
      provider: req.body.provider,
      method: req.body.method,
      payCurrency: req.body.payCurrency,
    });
    res.status(201).json(data);
  } catch (err) { next(err); }
}

export async function getStatus(req, res, next) {
  try {
    const { payments, orderStatus } = await orderPaymentService.getPaymentStatus(req.params.orderId, req.user.id);
    res.json({ payments, order_status: orderStatus });
  } catch (err) { next(err); }
}

export async function fedapayWebhook(req, res) {
  try {
    const signature = req.headers['x-fedapay-signature'];
    let event;
    try {
      event = Webhook.constructEvent(req.rawBodyString, signature, process.env.FEDAPAY_WEBHOOK_SECRET);
    } catch (sigErr) {
      console.error('FedaPay webhook: signature invalide -', sigErr.message);
      return res.sendStatus(401);
    }
    await orderPaymentService.handleFedapayWebhook(event.data || req.body);
    res.sendStatus(200);
  } catch (err) {
    console.error('FedaPay webhook error:', err.message);
    res.sendStatus(500);
  }
}

export async function cinetpayWebhook(req, res) {
  try {
    await orderPaymentService.handleCinetpayWebhook(req.body);
    res.sendStatus(200);
  } catch (err) {
    console.error('CinetPay webhook error:', err.message);
    res.sendStatus(500);
  }
}

export async function listCryptoCurrencies(req, res, next) {
  try {
    const currencies = await orderPaymentService.listCryptoCurrencies();
    res.json({ success: true, data: currencies });
  } catch (err) { next(err); }
}

export async function nowpaymentsWebhook(req, res) {
  try {
    const signature = req.headers['x-nowpayments-sig'];
    const rawBody = req.rawBody || req.body;

    if (!verifyIpnSignature(rawBody, signature)) {
      console.error('NOWPayments webhook: signature invalide ou manquante');
      return res.sendStatus(401);
    }

    await orderPaymentService.handleNowpaymentsWebhook(req.body);
    res.sendStatus(200);
  } catch (err) {
    console.error('NOWPayments webhook error:', err.message);
    res.sendStatus(500);
  }
}
