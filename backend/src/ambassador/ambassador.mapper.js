export function toAmbassadorProfileDTO(stats, commissions, referrals) {
  return {
    userId: stats.user_id,
    referralCode: stats.referral_code,
    tier: stats.tier,
    totalReferrals: Number(stats.total_referrals) || 0,
    activeReferrals: Number(stats.active_referrals) || 0,
    totalCommission: Number(stats.total_commission) || 0,
    commissions: commissions.map(toCommissionDTO),
    referrals: referrals.map(toReferralDTO),
  };
}

export function toCommissionDTO(c) {
  return {
    id: c.id,
    amount: Number(c.amount) || 0,
    status: c.status,
    referredUsername: c.referred_username,
    createdAt: c.created_at,
  };
}

export function toReferralDTO(r) {
  return {
    id: r.id,
    status: r.status,
    referredUsername: r.referred_username,
    joinedAt: r.joined_at,
    createdAt: r.created_at,
  };
}

export function toLeaderboardEntryDTO(row) {
  return {
    userId: row.user_id,
    username: row.username,
    referralCode: row.referral_code,
    tier: row.tier,
    totalReferrals: Number(row.total_referrals) || 0,
    totalCommission: Number(row.total_commission) || 0,
  };
}
