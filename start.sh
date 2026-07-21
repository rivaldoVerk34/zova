#!/bin/bash
echo "🚀 Démarrage ZOVA..."

# Tuer les anciens processus
pkill -f "node src/server.js" 2>/dev/null
sleep 1

# Lancer le backend
cd ~/zova/backend
node src/server.js &
BACKEND_PID=$!
echo "✅ Backend lancé (PID: $BACKEND_PID)"
sleep 2

# Vérifier
curl -s http://localhost:3000/health | python3 -m json.tool

echo ""
echo "📱 Lance Flutter dans un autre terminal :"
echo "   cd ~/zova/mobile/zova_app && flutter run -d chrome"
echo ""
echo "Pour arrêter : kill $BACKEND_PID"
