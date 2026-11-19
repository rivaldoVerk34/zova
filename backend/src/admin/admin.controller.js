import * as adminService from './admin.service.js';
import { ok } from '../core/http/respond.js';

export async function banUser(req, res, next) {
  try {
    const result = await adminService.banUser(req.params.userId, req.user.id, req.body?.reason);
    ok(res, result);
  } catch (err) { next(err); }
}

export async function suspendUser(req, res, next) {
  try {
    const result = await adminService.suspendUser(req.params.userId, req.user.id, req.body?.reason);
    ok(res, result);
  } catch (err) { next(err); }
}

export async function unbanUser(req, res, next) {
  try {
    const result = await adminService.unbanUser(req.params.userId, req.user.id, req.body?.reason);
    ok(res, result);
  } catch (err) { next(err); }
}

// ── Dashboard Revenus Plateforme ─────────────────────────────────────────────
export async function getRevenueStats(req, res, next) {
  try {
    const stats = await adminService.getRevenueStats(req.query);
    ok(res, stats);
  } catch (err) { next(err); }
}

export async function getDashboardOverview(req, res, next) {
  try {
    const overview = await adminService.getDashboardOverview();
    ok(res, overview);
  } catch (err) { next(err); }
}
