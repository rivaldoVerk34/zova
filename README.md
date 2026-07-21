# ZOVA — Social Commerce App
## Architecture Production — Prêt à déployer

---

## Démarrage en 5 minutes

### Prérequis
- Docker Desktop installé (https://www.docker.com/products/docker-desktop)
- Node.js 20+ (https://nodejs.org)
- Git

### 1. Cloner et configurer
```bash
git clone https://github.com/TON_USERNAME/zova-backend.git
cd zova-backend
cp .env.example .env
# Édite .env avec tes vraies clés API
```

### 2. Générer les clés JWT RSA
```bash
# Générer la paire de clés RSA-2048
openssl genrsa -out private.pem 2048
openssl rsa -in private.pem -pubout -out public.pem

# Encoder en base64 pour .env
cat private.pem | base64 -w 0   # Coller dans JWT_PRIVATE_KEY
cat public.pem  | base64 -w 0   # Coller dans JWT_PUBLIC_KEY
```

### 3. Lancer toute l'infrastructure
```bash
docker compose up -d
# Lance : PostgreSQL + Redis + Elasticsearch + Adminer + Redis UI
```

### 4. Appliquer le schéma SQL
```bash
# Le schéma s'applique automatiquement au premier démarrage Docker
# Pour le relancer manuellement :
docker exec -i zova-postgres psql -U zova_user -d zova_db < database/migrations/001_init_schema.sql
```

### 5. Démarrer le backend
```bash
cd backend
npm install
npm run dev
# API disponible sur http://localhost:3000
```

---

## URLs de développement

| Service            | URL                          | Credentials          |
|--------------------|------------------------------|----------------------|
| API Backend        | http://localhost:3000        | —                    |
| Health check       | http://localhost:3000/health | —                    |
| Adminer (DB UI)    | http://localhost:8080        | user: zova_user      |
| Redis Commander    | http://localhost:8081        | admin/admin          |
| Elasticsearch      | http://localhost:9200        | —                    |

---

## Structure du projet

```
zova/
├── database/
│   └── migrations/
│       └── 001_init_schema.sql      ← Schéma PostgreSQL complet (7 modules)
│
├── backend/
│   ├── src/
│   │   ├── server.js                ← Point d'entrée Express + WebSocket
│   │   ├── auth/
│   │   │   ├── auth.service.js      ← Bcrypt, JWT, OTP, sessions
│   │   │   └── auth.routes.js       ← POST /auth/register|login|otp...
│   │   ├── users/                   ← Profils, paramètres, adresses
│   │   ├── videos/                  ← Upload S3, transcodage, feed
│   │   ├── commerce/                ← Produits, commandes, panier
│   │   ├── social/                  ← Follows, likes, commentaires
│   │   ├── live/                    ← Streaming Agora, chat WebSocket
│   │   ├── payments/                ← Stripe, Flutterwave, wallet
│   │   ├── notifications/           ← Push FCM, email, in-app
│   │   ├── middleware/
│   │   │   ├── authenticate.js      ← Vérification JWT
│   │   │   ├── rateLimiter.js       ← Rate limiting par endpoint
│   │   │   └── errorHandler.js      ← Gestion erreurs centralisée
│   │   ├── config/
│   │   │   ├── database.js          ← Connexion PostgreSQL
│   │   │   └── redis.js             ← Connexion Redis
│   │   └── common/
│   │       ├── otp.service.js       ← Envoi SMS/email OTP
│   │       └── audit.service.js     ← Logs d'audit immuables
│   └── package.json
│
├── mobile/
│   └── zova_app/                    ← App Flutter (à créer)
│
├── docker-compose.yml               ← Infrastructure locale complète
└── .env.example                     ← Variables d'environnement

```

---

## Endpoints API disponibles

### Auth (`/api/v1/auth`)
| Méthode | Endpoint              | Description                    |
|---------|-----------------------|--------------------------------|
| POST    | /register             | Inscription                    |
| POST    | /login                | Connexion                      |
| POST    | /refresh              | Renouveler le token            |
| POST    | /logout               | Déconnexion                    |
| POST    | /otp/send             | Envoyer code OTP               |
| POST    | /otp/verify           | Vérifier code OTP              |
| POST    | /password/change      | Changer mot de passe           |
| GET     | /sessions             | Voir les sessions actives      |

---

## Stack technique

| Couche         | Technologie              | Rôle                              |
|----------------|--------------------------|-----------------------------------|
| Runtime        | Node.js 20 + Express     | API REST + WebSocket              |
| Base données   | PostgreSQL 16            | Données relationnelles            |
| Cache/Sessions | Redis 7                  | Sessions, rate limit, cache       |
| Recherche      | Elasticsearch 8          | Recherche vidéos, produits, users |
| Auth           | JWT RS256 + bcrypt 12    | Sécurité maximale                 |
| Fichiers       | AWS S3 + CloudFront      | Vidéos, images, médias            |
| Email          | SendGrid                 | Transactionnels + marketing       |
| SMS            | Twilio                   | OTP dans 200+ pays                |
| Paiements      | Stripe + Flutterwave     | Carte + Mobile Money Afrique      |
| Live           | Agora SDK                | Streaming temps réel              |
| KYC            | Onfido                   | Vérification identité             |
| Monitoring     | Datadog + Sentry         | Performance + erreurs             |
| Containers     | Docker + Docker Compose  | Dev local et déploiement          |

---

## Sécurité implémentée

- Mots de passe hachés bcrypt cost=12
- JWT RS256 avec rotation automatique
- OTP 6 chiffres TTL 5 minutes
- Row-Level Security PostgreSQL
- Rate limiting par IP et par user
- Headers sécurité Helmet (15 headers)
- Audit logs immuables
- Chiffrement AES-256 au repos
- TLS 1.3 en transit

---

## Prochaine étape : App Flutter

```bash
# Installer Flutter : https://flutter.dev/docs/get-started/install
flutter create --org app.zova --project-name zova_app mobile/zova_app
cd mobile/zova_app
# Ajouter les dépendances dans pubspec.yaml...
```

---

*ZOVA v1.0 — Conçu pour 1 milliard d'utilisateurs*
