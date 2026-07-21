import express from 'express';
import * as impactController from './impact.controller.js';

const router = express.Router();

router.get('/', impactController.getDashboard);

export default router;
