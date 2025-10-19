#!/bin/bash

# Complete startup and testing script for Wolverine + Kafka + Grafana

set -e

echo "🚀 Starting Wolverine + Kafka + Grafana Stack"
echo "=============================================="
echo ""

# Step 1: Start infrastructure
echo "📦 Step 1: Starting Docker infrastructure..."
docker-compose up -d zookeeper kafka kafka-exporter prometheus grafana kafka-ui

echo "⏳ Waiting for services to be ready (30 seconds)..."
sleep 30

# Step 2: Setup Kafka topics
echo ""
echo "📝 Step 2: Setting up Kafka topics..."
./setup-kafka-topics.sh

# Step 3: Start the application
echo ""
echo "🎯 Step 3: Starting Wolverine application..."
echo "   The app will run in the background."
echo "   Logs will be saved to: wolverine-app.log"
echo ""

# Kill any existing instance
pkill -f "WolverineProject" || true
sleep 2

# Start the app in the background
nohup dotnet run > wolverine-app.log 2>&1 &
APP_PID=$!

echo "   ✅ App started with PID: $APP_PID"
echo "   📄 View logs: tail -f wolverine-app.log"

# Wait for app to start
echo "   ⏳ Waiting for app to be ready..."
sleep 10

# Check if app is responding
MAX_ATTEMPTS=10
ATTEMPT=0
while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
    if curl -s http://localhost:8888/ > /dev/null 2>&1; then
        echo "   ✅ App is ready!"
        break
    fi
    ATTEMPT=$((ATTEMPT + 1))
    echo "   Attempt $ATTEMPT/$MAX_ATTEMPTS - waiting..."
    sleep 2
done

if [ $ATTEMPT -eq $MAX_ATTEMPTS ]; then
    echo "   ❌ App failed to start. Check wolverine-app.log for errors."
    exit 1
fi

# Step 4: Generate test data
echo ""
echo "📊 Step 4: Generating test data for Grafana..."
echo "   Sending 20 test messages..."

for i in {1..20}; do
    ORDER_ID=$(uuidgen)
    RESPONSE=$(curl -s -X POST http://localhost:8888/orders/$ORDER_ID/process)
    if [ $? -eq 0 ]; then
        echo "   ✅ Message $i sent: $ORDER_ID"
    else
        echo "   ❌ Failed to send message $i"
    fi
    sleep 0.5
done

echo ""
echo "⏳ Waiting for metrics to be collected (15 seconds)..."
sleep 15

# Step 5: Verify everything
echo ""
echo "🔍 Step 5: Verifying setup..."
echo ""

# Check Prometheus targets
echo "📊 Prometheus Targets:"
TARGETS=$(curl -s http://localhost:9090/api/v1/targets | python3 -c "import sys, json; data=json.load(sys.stdin); print('\n'.join([f\"  - {t['labels']['job']}: {t['health']}\" for t in data['data']['activeTargets']]))")
echo "$TARGETS"

# Check Kafka messages
echo ""
echo "📨 Kafka Messages:"
MESSAGE_COUNT=$(docker exec kafka kafka-run-class kafka.tools.GetOffsetShell --broker-list localhost:9092 --topic orders | awk -F':' '{sum += $3} END {print sum}')
echo "   Total messages in 'orders' topic: $MESSAGE_COUNT"

# Check Grafana
echo ""
echo "📈 Grafana:"
if curl -s http://localhost:3000/api/health | grep -q "ok"; then
    echo "   ✅ Grafana is healthy"
else
    echo "   ❌ Grafana is not responding"
fi

# Summary
echo ""
echo "=============================================="
echo "✅ Setup Complete!"
echo "=============================================="
echo ""
echo "🌐 Access URLs:"
echo "   • Grafana:    http://localhost:3000 (admin/admin)"
echo "   • Prometheus: http://localhost:9090"
echo "   • Kafka UI:   http://localhost:8085"
echo "   • App:        http://localhost:8888"
echo "   • Metrics:    http://localhost:8888/metrics"
echo ""
echo "📊 Grafana Dashboard:"
echo "   1. Open http://localhost:3000"
echo "   2. Login: admin / admin"
echo "   3. Go to: Dashboards → Wolverine & Kafka Monitoring"
echo "   4. You should see metrics from the 20 test messages!"
echo ""
echo "📝 Application Logs:"
echo "   tail -f wolverine-app.log"
echo ""
echo "🛑 Stop the app:"
echo "   kill $APP_PID"
echo "   or: pkill -f WolverineProject"
echo ""
echo "🔄 Send more test messages:"
echo "   curl -X POST http://localhost:8888/orders/\$(uuidgen)/process"
echo ""

