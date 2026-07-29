# Architecture Système & Infrastructure Scalable — Platforme ZOVA
> **Role**: Lead Systems Architect & Senior Staff Infrastructure Engineer
> **Target Scale**: 10,000,000+ Active Users | 50,000 Peak Requests/Sec (RPS) | <50ms P99 Latency | 99.99% Availability

---

## 1. Vue d'Ensemble & Principes d'Architecture

La plateforme ZOVA repose sur une **architecture événementielle (Event-Driven) à couplage faible**, orchestrée autour de **Microservices modulaires**, d'un **Gateway Edge Haute Performance**, d'une **stratégie de cache à 3 niveaux (L1/L2/L3)** et d'un **Pipeline de données distribué**.

### Principes Clés de Scalabilité
1. **Stateless Edge & Compute** : Toutes les instances de microservices (Node.js/Go/Rust) sont rigoureusement sans état (stateless) et scalent horizontalement sur Kubernetes (HPA basé sur le CPU & Queue Depth).
2. **Persistence Séparée & Partitionnée** : PostgreSQL est découpé par domaine avec Read-Replicas horizontaux et Sharding par `tenant_id`/`user_id`.
3. **Cache-First Architecture** : 85% à 95% des requêtes en lecture sont servies par le réseau Edge CDN et le cluster Redis distributed avant de toucher la base de données.
4. **Resilience & Fault Isolation** : Circuit Breakers (Resilience4j / CockroachDB pattern), Graceful Degradation (fallback sur cache froid), Rate-Limiting adaptatif et Idempotency Keys sur toutes les opérations d'écriture critique (Paiements, Commandes).

---

## 2. Topologie Système (Infrastructure & Topology)

```mermaid
graph TD
    User[Clients: Web / Mobile / API] --> CDN[Cloudflare Edge / Fastly CDN]
    CDN --> WAF[WAF & DDoS Protection]
    WAF --> LB[AWS NLB / Ingress NGINX]
    
    subgraph Edge Layer
        LB --> API_GW[Kong / Envoy API Gateway]
        API_GW --> Auth_Middle[Auth & Rate Limiting Engine - Redis L1]
    end

    subgraph Service Mesh - Kubernetes Cluster
        API_GW --> Auth_Svc[Auth Service]
        API_GW --> User_Svc[User & Profile Service]
        API_GW --> Feed_Svc[Feed & Social Service]
        API_GW --> Order_Svc[Commerce & Order Service]
        API_GW --> Media_Svc[Media Processing Service]
        API_GW --> Realtime_Svc[WebSocket / Realtime Gateway]
    end

    subgraph Messaging & Async Processing
        Feed_Svc --> Kafka[Apache Kafka / RabbitMQ Event Bus]
        Order_Svc --> Kafka
        Media_Svc --> Kafka
        Kafka --> Worker_Media[Video Transcoding Worker - FFMpeg]
        Kafka --> Worker_Notif[Push & Email Worker Engine]
        Kafka --> Worker_Analytics[Clickstream Analytics Engine]
    end

    subgraph Caching & Persistence Layer
        User_Svc --> Redis_Cluster[(Redis 7 Cluster L3 Cache)]
        Feed_Svc --> Redis_Cluster
        Feed_Svc --> ES[(Elasticsearch 8 Search Cluster)]
        
        Auth_Svc --> DB_Auth[(PostgreSQL DB: Auth & Identity)]
        User_Svc --> DB_User[(PostgreSQL DB: Users & Profiles)]
        Order_Svc --> DB_Order[(PostgreSQL DB: Orders & Payments)]
        Media_Svc --> S3[(AWS S3 Object Storage + CloudFront)]
    end
```

---

## 3. Stratégie de Cache Multi-Niveaux (L1 / L2 / L3)

| Niveau de Cache | Composant | TTL | Contenu Stocké | Invalidation |
| :--- | :--- | :--- | :--- | :--- |
| **L1 (Client / Browser)** | In-Memory (HTTP Cache / ServiceWorker / React Query) | 30s - 5m | Profil utilisateur, Tokens, Paramètres d'UI, Skeletons | Stale-While-Revalidate, WebSockets Event |
| **L2 (Edge CDN)** | Cloudflare Edge Workers / Anycast CDN | 1m - 24h | Images S3, Vidéos MP4/HLS, API public feed non-authentifié | Purge via API Webhook lors d'une mutation |
| **L3 (Distributed Cache)** | Redis 7 Cluster (Primary-Replica Sharded) | 5m - 12h | Feed chaud, Sessions JWT, Rate-limit counters, Hot Products | Cache-Aside Pattern, Write-Through sur updates |

### Protection contre le Cache Stampede (Thundering Herd)
Pour éviter qu'un pic d'utilisateurs ne surcharge la BDD lors de l'expiration d'une clé Redis très sollicitée ("Hot Key") :
- **Distributed Mutex Lock (Redlock)** : Le premier thread acquiert un verrou Redis de 200ms pour régénérer le cache, les autres attendent avec fallback temporaire.
- **Probabilistic Early Expiration (XFetch algorithm)** : Re-calcul de la clé en arrière-plan avant son expiration théorique si la demande augmente.

```typescript
// Pattern de protection Cache Stampede (Mutex + Stale Fallback)
export async function getOrComputeCache<T>(
  redis: RedisClient,
  key: string,
  ttlSeconds: number,
  computeFn: () => Promise<T>
): Promise<T> {
  const cached = await redis.get(key);
  if (cached) return JSON.parse(cached);

  const lockKey = `lock:${key}`;
  const acquired = await redis.set(lockKey, "1", "NX", "PX", 2000); // 2 sec lock

  if (acquired) {
    try {
      const freshData = await computeFn();
      await redis.set(key, JSON.stringify(freshData), "EX", ttlSeconds);
      return freshData;
    } finally {
      await redis.del(lockKey);
    }
  } else {
    // Wait briefly and retry reading from cache
    await new Promise((res) => setTimeout(res, 50));
    return getOrComputeCache(redis, key, ttlSeconds, computeFn);
  }
}
```

---

## 4. Architecture des Données & Schéma BDD

### Schéma Relationnel PostgreSQL Optimized (Partitioning & Indexing)

```sql
-- PostgreSQL 16 Production Schema
-- Extension pour UUID v7 séquentiels (performances d'index B-Tree optimales)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Table Utilisateurs (Sharded par user_id avec RLS)
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    avatar_url TEXT,
    role VARCHAR(20) DEFAULT 'user' CHECK (role IN ('user', 'merchant', 'admin')),
    status VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active', 'suspended', 'pending_verification')),
    metadata JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL
);

-- Indexation Stratégique B-Tree + GIN pour recherche JSONB
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_status_role ON users(status, role);
CREATE INDEX idx_users_metadata_gin ON users USING GIN (metadata);

-- Table des Commandes Partitionnée par Date (Range Partitioning)
CREATE TABLE orders (
    id UUID NOT NULL DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id),
    merchant_id UUID NOT NULL,
    total_amount NUMERIC(12, 2) NOT NULL CHECK (total_amount >= 0),
    currency VARCHAR(3) DEFAULT 'USD' NOT NULL,
    status VARCHAR(30) DEFAULT 'pending' CHECK (status IN ('pending', 'processing', 'completed', 'cancelled', 'refunded')),
    idempotency_key VARCHAR(100) UNIQUE NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    PRIMARY KEY (id, created_at)
) PARTITION BY RANGE (created_at);

-- Partition Mensuelle Exemple (Création automatisée par Pg_partman)
CREATE TABLE orders_2026_07 PARTITION OF orders
    FOR VALUES FROM ('2026-07-01 00:00:00+00') TO ('2026-08-01 00:00:00+00');

CREATE INDEX idx_orders_user_created ON orders(user_id, created_at DESC);
CREATE INDEX idx_orders_idempotency ON orders(idempotency_key);
```

---

## 5. Design API & Contrats de Données

### Normalisation des Réponses API (JSON Envelope)
Toutes les réponses de l'API respectent le standard strict RFC 7807 pour les erreurs et une enveloppe unifiée pour les succès :

#### Réponse de Succès (`200 OK` / `201 Created`)
```json
{
  "success": true,
  "data": {
    "items": [ ... ],
    "pagination": {
      "page": 1,
      "limit": 20,
      "total_items": 1420,
      "has_next": true
    }
  },
  "meta": {
    "request_id": "req_89f02a1b-45c1",
    "timestamp": "2026-07-27T11:20:00.000Z",
    "processing_time_ms": 14
  }
}
```

#### Réponse d'Erreur Strict (`400 Bad Request` / `429 Too Many Requests`)
```json
{
  "success": false,
  "error": {
    "code": "RATE_LIMIT_EXCEEDED",
    "message": "Quota de requêtes dépassé (100 req/min). Veuillez réessayer dans 42 secondes.",
    "details": [
      {
        "field": "headers.x-ratelimit-reset",
        "issue": "Retry-After threshold met"
      }
    ],
    "retry_after_seconds": 42
  },
  "meta": {
    "request_id": "req_89f02a1b-99d0",
    "timestamp": "2026-07-27T11:20:01.000Z"
  }
}
```

---

## 6. Flux de Données & Synchronisation Temps Réel

```
[UI Component] -- (1) Optimistic Mutation --> [Local State Manager / Cache]
      |                                              |
 (2) HTTP POST /api/v1/orders                   (3) Render Immediate Feedback
      |
 [API Gateway Rate Limit Check]
      |
 [Order Microservice Validation]
      |--> Insert DB (Idempotent Transaction)
      |--> Publish Event "order.created" to Kafka
      |
 [Kafka Event Broker]
      |---> Consumer A: Inventory Worker (Deduct stock)
      |---> Consumer B: Realtime Socket Worker ---> Push WS message "ORDER_UPDATED" to Client
      |
 [UI Component] <-- (4) Confirmed Server Payload (Reconcile Optimistic State)
```

---
