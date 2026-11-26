#!/bin/bash
# ============================================================
# ZOVA — start.sh
# Lance le backend ZOVA en développement local.
# Usage: ./start.sh [--migrate]
# ============================================================

set -e

echo "🚀 Démarrage de ZOVA..."

# Arrêter les anciens processus backend
pkill -f "node src/server.js" 2>/dev/null || true
sleep 1

# Optionnel : lancer les migrations SQL au démarrage
if [[ "$1" == "--migrate" ]]; then
  if [ -z "$DATABASE_URL" ] && [ -f ~/zova/backend/.env ]; then
    DATABASE_URL=$(grep -m1 '^DATABASE_URL=' ~/zova/backend/.env | cut -d= -f2- | tr -d '"' | tr -d "'")
  fi
  if [ -z "$DATABASE_URL" ]; then
    echo "❌ DATABASE_URL introuvable dans ~/zova/backend/.env"
    exit 1
  fi
  echo "🗃️  Application des migrations..."
  cd ~/zova/database
  for f in migrations/*.sql; do
    echo "   → $f"
    psql "$DATABASE_URL" -v ON_ERROR_STOP=0 -f "$f" >/dev/null || echo "   ⚠️  Avertissement sur $f"
  done
  cd ~/zova
fi

# Lancer le backend sur le port 3001
cd ~/zova/backend
node src/server.js &
BACKEND_PID=$!
echo "✅ Backend lancé (PID: $BACKEND_PID) — port 3001"
sleep 2

# Vérification santé
echo "🔍 Vérification health check..."
curl -sf http://localhost:3001/health | python3 -m json.tool 2>/dev/null || echo "⚠️  Health check échoué — vérifie les logs du backend"

echo ""
echo "📱 Lance Flutter dans un autre terminal :"
echo "   cd ~/zova/mobile/zova_app"
echo "   flutter run --dart-define=API_URL=http://localhost:3001"
echo ""
echo "🌐 Lance le frontend web dans un autre terminal :"
echo "   cd ~/zova/frontend && npm run dev"
echo ""
echo "Pour arrêter le backend : kill $BACKEND_PID"
