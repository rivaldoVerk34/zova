// Format de réponse unique dans toute l'app — plus de divergence entre modules
export function ok(res, data, extra = {}) {
  return res.json({ success: true, data, ...extra });
}

export function created(res, data) {
  return res.status(201).json({ success: true, data });
}

export function noContent(res, message) {
  return res.json({ success: true, message });
}
