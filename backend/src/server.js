import 'dotenv/config';
import express          from 'express';
import helmet           from 'helmet';
import cors             from 'cors';
import compression      from 'compression';
import morgan           from 'morgan';
import { createServer } from 'http';
import { Server as SocketIO } from 'socket.io';
import jwt from 'jsonwebtoken';

import { connectDB, closeDB, db } from './config/database.js';
import { connectRedis, redis } from './config/redis.js';
import { startScoringWorker } from './videos/videoScoring.worker.js';
import { startSessionCleanupWorker } from './auth/sessionCleanup.worker.js';
import { startAuctionClosingWorker } from './auctions/auctionClosing.worker.js';
import { startEscrowReleaseWorker } from './commerce/escrowRelease.worker.js';
import { rateLimiter }  from './middleware/rateLimiter.js';
import { errorHandler, notFound } from './middleware/errorHandler.js';

import authRoutes         from './auth/auth.routes.js';
import userRoutes         from './users/users.routes.js';
import videoRoutes        from './videos/videos.routes.js';
import commerceRoutes     from './commerce/commerce.routes.js';
import socialRoutes       from './social/social.routes.js';
import liveRoutes         from './live/live.routes.js';
import paymentRoutes      from './payments/payments.routes.js';
import reviewRoutes       from './reviews/reviews.routes.js';
import assistantRoutes    from './assistant/assistant.routes.js';
import notificationRoutes from './notifications/notifications.routes.js';
import messageRoutes      from './messages/messages.routes.js';
import auctionRoutes      from './auctions/auction.routes.js';
import trustRoutes        from './trust/trust.routes.js';
import ambassadorRoutes   from './ambassador/ambassador.routes.js';
import charitiesRoutes    from './charities/charities.routes.js';
import impactRoutes         from './impact/impact.routes.js';
import groupOrdersRoutes  from './group_orders/group_orders.routes.js';
import productsRoutes     from './routes/products.js';
import shippingRoutes from './routes/shipping.js';
import reportsRoutes from './routes/reports.js';
import categoriesRoutes from './routes/categories.js';
import adminRoutes        from './admin/admin.routes.js';
import subscriptionRoutes from './subscriptions/subscriptions.routes.js';
import groupDealsRoutes   from './groupDeals/groupDeals.routes.js';
import sellerRoutes       from './seller/seller.routes.js';
// ==========================================
// CORS - CONFIGURATION CORRIGÉE
// ==========================================

const isDev = !process.env.NODE_ENV || process.env.NODE_ENV === 'development';

const baseOrigins = [
  'http://localhost:3000',
  'http://localhost:50035',
  'http://localhost:49784',
  'http://localhost:61544',
  'http://localhost:62499',
  'http://127.0.0.1:3000',
];

const envOrigins = process.env.ALLOWED_ORIGINS
  ? process.env.ALLOWED_ORIGINS.split(',').map(o => o.trim()).filter(Boolean)
  : [];

if (!isDev && envOrigins.length === 0) {
  console.warn('⚠️ [CORS WARN] ATTENTION : En PRODUCTION, la variable ALLOWED_ORIGINS n\'est pas définie !');
}

const allowedOrigins = [...new Set([...baseOrigins, ...envOrigins])];

console.log('🔍 [CORS] Mode:', isDev ? 'DEVELOPMENT' : 'PRODUCTION');
console.log('🔍 [CORS] Origines explicitement autorisées:', allowedOrigins);

const app        = express();
app.set('trust proxy', 1); // ⚠️ ajuster selon le nombre de proxies réels devant Node (1 = un seul reverse proxy/LB)
app.disable('etag'); // API JSON dynamique : pas d'ETag, évite les 304 sur des données qui viennent de changer
const httpServer = createServer(app);
const io         = new SocketIO(httpServer, {
  cors: {
    origin: (origin, callback) => {
      if (!origin) return callback(null, true);
      if (allowedOrigins.includes(origin)) return callback(null, true);
      if (isDev && /^http:\/\/(localhost|127\.0\.0\.1|10\.0\.2\.2):\d+$/.test(origin)) {
        return callback(null, true);
      }
      callback(new Error(`Socket.IO CORS bloqué: ${origin}`));
    },
    methods: ['GET', 'POST'],
    credentials: true,
  }
});
const PORT       = process.env.PORT || 3000;

app.use(cors({
  origin: (origin, callback) => {
    if (!origin) return callback(null, true);
    if (allowedOrigins.includes(origin)) return callback(null, true);
    if (isDev && /^http:\/\/(localhost|127\.0\.0\.1|10\.0\.2\.2):\d+$/.test(origin)) {
      console.log(`[CORS DEV] Auto-autorisé: ${origin}`);
      return callback(null, true);
    }
    console.error(`[CORS BLOQUÉ] Origine non autorisée: ${origin}`);
    callback(new Error('Origin non autorisée par CORS'));
  },
  credentials: true,
  methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization', 'Idempotency-Key', 'X-Request-ID', 'X-Device-ID', 'X-Device-Type', 'X-Client-Platform', 'ngrok-skip-browser-warning'],
}));

app.options('*', cors());

// ==========================================
// MIDDLEWARES STANDARD
// ==========================================

app.use(helmet({
  contentSecurityPolicy: isDev
    ? false
    : {
        directives: {
          defaultSrc: ["'self'"],
          scriptSrc: ["'self'", 'https://accounts.google.com'],
          connectSrc: ["'self'", 'https:', 'wss:'],
          imgSrc: ["'self'", 'data:', 'https://res.cloudinary.com', 'https:'],
          mediaSrc: ["'self'", 'https://res.cloudinary.com', 'https:'],
          frameAncestors: ["'none'"],
        },
      },
  crossOriginEmbedderPolicy: false,
}));
app.use(compression());
app.use('/api/v1/payments/webhook/nowpayments', express.json({
  verify: (req, res, buf) => { req.rawBody = JSON.parse(buf.toString()); }
}));
// FedaPay Webhook.constructEvent() a besoin du corps BRUT (string), pas du JSON parsé
app.use('/api/v1/payments/webhook/fedapay', express.json({
  verify: (req, res, buf) => { req.rawBodyString = buf.toString(); }
}));
import { i18nMiddleware } from './middleware/i18n.js';

app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));
app.use(morgan('dev'));
app.use(i18nMiddleware);

app.use('/api/', rateLimiter.general);
app.use('/api/v1/auth/', rateLimiter.auth);

// ==========================================
// WEBSOCKET (Authentifié JWT + Contrôle d'accès rooms)
// ==========================================

io.use((socket, next) => {
  try {
    const rawToken =
      socket.handshake.auth?.token ||
      socket.handshake.headers?.authorization?.replace(/^Bearer\s+/i, '') ||
      socket.handshake.query?.token;

    if (!rawToken || typeof rawToken !== 'string') {
      return next(new Error('AUTH_REQUIRED'));
    }

    const decoded = jwt.verify(rawToken, process.env.JWT_PRIVATE_KEY, {
      algorithms: ['HS256'],
    });
    socket.user = decoded;
    return next();
  } catch {
    return next(new Error('INVALID_TOKEN'));
  }
});

io.on('connection', (socket) => {
  const authUserId = socket.user.id;
  socket.join(`user:${authUserId}`);

  // Ignorer tout userId arbitraire envoyé par le client : seul l'utilisateur JWT est autorisé
  socket.on('join', () => {
    socket.join(`user:${authUserId}`);
  });

  socket.on('join_conversation', async (convId) => {
    if (!convId || typeof convId !== 'string') return;
    try {
      const check = await db.query(
        `SELECT id FROM conversations WHERE id = $1 AND (participant1 = $2 OR participant2 = $2)`,
        [convId, authUserId]
      );
      if (check.rows.length === 0) {
        socket.emit('error_event', { code: 'FORBIDDEN_CONVERSATION', message: 'Accès conversation refusé' });
        return;
      }
      socket.join(`conv:${convId}`);
    } catch {
      socket.emit('error_event', { code: 'CONVERSATION_CHECK_ERROR' });
    }
  });

  socket.on('typing', (payload) => {
    const conversationId = payload?.conversationId;
    if (typeof conversationId !== 'string' || !socket.rooms.has(`conv:${conversationId}`)) return;
    socket.to(`conv:${conversationId}`).emit('typing', { userId: authUserId });
  });

  socket.on('stop_typing', (payload) => {
    const conversationId = payload?.conversationId;
    if (typeof conversationId !== 'string' || !socket.rooms.has(`conv:${conversationId}`)) return;
    socket.to(`conv:${conversationId}`).emit('stop_typing', { userId: authUserId });
  });

  socket.on('auction:join', (auctionId) => {
    if (!auctionId || typeof auctionId !== 'string') return;
    socket.join(`auction:${auctionId}`);
  });

  socket.on('auction:leave', (auctionId) => {
    if (!auctionId || typeof auctionId !== 'string') return;
    socket.leave(`auction:${auctionId}`);
  });

  socket.on('disconnect', () => {
    console.log('🔌 Socket déconnecté:', socket.id);
  });
});

app.set('io', io);

// ==========================================
// ROUTES
// ==========================================

app.get('/health', (_req, res) => res.json({
  status: 'ok',
  version: '1.0.0',
  env: process.env.NODE_ENV || 'development',
  time: new Date().toISOString(),
}));

app.use('/api/v1/auth',          authRoutes);
app.use('/api/v1/users',         userRoutes);
app.use('/api/v1/videos',        videoRoutes);
app.use('/api/v1/reports', reportsRoutes);
app.use('/api/v1/orders', shippingRoutes);
app.use('/api/v1/commerce',      commerceRoutes);
app.use('/api/v1/auctions',       auctionRoutes);
app.use('/api/v1/trust',          trustRoutes);
app.use('/api/v1/ambassador',      ambassadorRoutes);
app.use('/api/v1/charities',       charitiesRoutes);
app.use('/api/v1/impact',         impactRoutes);
app.use('/api/v1/group-orders',    groupOrdersRoutes);
app.use('/api/v1/social',        socialRoutes);
app.use('/api/v1/live',          liveRoutes);
app.use('/api/v1/payments',      paymentRoutes);
app.use('/api/v1/reviews',       reviewRoutes);
app.use('/api/v1/assistant',     assistantRoutes);
app.use('/api/v1/notifications', notificationRoutes);
app.use('/api/v1/messages',      messageRoutes);
app.use('/api/v1/products',      productsRoutes);
app.use('/api/v1/categories',    categoriesRoutes);
app.use('/api/v1/admin',          adminRoutes);
app.use('/api/v1/subscriptions',  subscriptionRoutes);
app.use('/api/v1/group-deals',    groupDealsRoutes);
app.use('/api/v1/seller',         sellerRoutes);

app.use(notFound);
app.use(errorHandler);

// ==========================================
// GESTION ERREURS & GRACEFUL SHUTDOWN
// ==========================================

let isShuttingDown = false;

async function shutdown(signal, exitCode = 0) {
  if (isShuttingDown) return;
  isShuttingDown = true;
  console.log(`\n🛑 Arrêt propre (${signal})...`);

  const forceExitTimer = setTimeout(() => {
    console.error('⏱️  Timeout arrêt propre — sortie forcée');
    process.exit(1);
  }, 10_000);
  forceExitTimer.unref();

  try {
    await new Promise((resolve) => io.close(() => resolve()));
    await new Promise((resolve) => httpServer.close(() => resolve()));
    await closeDB();
    if (redis) await redis.quit().catch(() => {});
  } catch (err) {
    console.error('Erreur lors de l\'arrêt propre:', err.message);
  } finally {
    process.exit(exitCode);
  }
}

process.on('SIGTERM', () => shutdown('SIGTERM', 0));
process.on('SIGINT',  () => shutdown('SIGINT', 0));

process.on('uncaughtException', (err) => {
  console.error('💥 Erreur non capturée:', err);
  if (process.env.NODE_ENV === 'production') {
    shutdown('uncaughtException', 1);
  }
});

process.on('unhandledRejection', (reason) => {
  console.error('💥 Promesse rejetée:', reason);
});

// ==========================================
// DÉMARRAGE
// ==========================================

async function bootstrap() {
  let services = { db: false, redis: false };

  try {
    await connectDB();
    console.log('✅ PostgreSQL connecté');
    services.db = true;
    startSessionCleanupWorker();
    startAuctionClosingWorker();
    startEscrowReleaseWorker();
  } catch (err) {
    console.error('❌ PostgreSQL:', err.message);
    if (process.env.NODE_ENV === 'production') process.exit(1);
  }

  try {
    await connectRedis();
    console.log('✅ Redis connecté');
    services.redis = true;
    startScoringWorker();
  } catch (err) {
    console.log('⚠️  Redis indisponible:', err.message);
    console.log('   → Cache désactivé');
  }

  httpServer.listen(PORT, '0.0.0.0', () => {
    console.log(`\n🚀 ZOVA API      → http://localhost:${PORT} (LAN: http://192.168.1.200:${PORT})`);
    console.log(`📋 Health check  → http://localhost:${PORT}/health`);
    console.log(`💾 Database      → ${services.db ? 'ONLINE ✅' : 'OFFLINE ❌'}`);
    console.log(`⚡ Redis         → ${services.redis ? 'ONLINE ✅' : 'OFFLINE ⚠️'}`);
    console.log(`🌍 Environment   → ${process.env.NODE_ENV || 'development'}\n`);
  });
}

bootstrap();
