export function toPaymentMethodDTO(m) {
  return {
    id: m.id,
    type: m.type,
    lastFour: m.last_four,
    cardBrand: m.card_brand,
    mobileNumber: m.mobile_number,
    mobileProvider: m.mobile_provider,
    walletAddress: m.wallet_address,
    cryptoNetwork: m.crypto_network,
    countryCode: m.country_code,
    currencyCode: m.currency_code,
    isDefault: m.is_default,
    isVerified: m.is_verified,
    expiresAt: m.expires_at,
    createdAt: m.created_at,
  };
}

export function toWalletDTO(w) {
  if (!w) return { availableBalance: 0, pendingBalance: 0, totalEarned: 0, totalWithdrawn: 0 };
  return {
    availableBalance: Number(w.available_balance) || 0,
    pendingBalance: Number(w.pending_balance) || 0,
    totalEarned: Number(w.total_earned) || 0,
    totalWithdrawn: Number(w.total_withdrawn) || 0,
    currencyCode: w.currency_code,
    updatedAt: w.updated_at,
  };
}

export function toTransactionDTO(t) {
  return {
    id: t.id,
    referenceNumber: t.reference_number,
    type: t.type,
    amount: Number(t.amount) || 0,
    currencyCode: t.currency_code,
    status: t.status,
    gatewayName: t.gateway_name,
    gatewayRef: t.gateway_ref,
    failureReason: t.failure_reason,
    processedAt: t.processed_at,
    createdAt: t.created_at,
  };
}
