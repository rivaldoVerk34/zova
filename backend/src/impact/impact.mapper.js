export function toMetricsDTO(row) {
  return {
    total_gmv: Number(row.total_gmv) || 0,
    total_users: Number(row.total_users) || 0,
    active_creators: Number(row.active_creators) || 0,
    total_orders: Number(row.total_orders) || 0,
    total_donations: Number(row.total_donations) || 0,
    countries_reached: Number(row.countries_reached) || 0,
    jobs_created: null,
    women_entrepreneurs: null,
    youth_entrepreneurs: null,
  };
}

export function toTopCreatorDTO(row) {
  return {
    username: row.username,
    orders: Number(row.orders) || 0,
    revenue: Number(row.revenue) || 0,
  };
}

export function toTopCharityDTO(row) {
  return {
    name: row.name,
    total_raised: Number(row.total_raised) || 0,
    donor_count: Number(row.donor_count) || 0,
  };
}
