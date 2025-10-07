#!/bin/bash

# Test script for Wolverine Kafka integration

echo "🚀 Testing Wolverine Kafka Integration"
echo "======================================="
echo ""

# Check if services are running
echo "📋 Checking services..."
if ! docker ps | grep -q "test-app"; then
    echo "❌ test-app is not running. Please start with: docker-compose up -d"
    exit 1
fi

if ! docker ps | grep -q "kafka"; then
    echo "❌ kafka is not running. Please start with: docker-compose up -d"
    exit 1
fi

echo "✅ Services are running"
echo ""

# Wait for services to be ready
echo "⏳ Waiting for services to be ready..."
sleep 5

# Test health endpoint
echo "🏥 Testing health endpoint..."
HEALTH_RESPONSE=$(curl -s http://localhost:8081/)
if echo "$HEALTH_RESPONSE" | grep -q "ok"; then
    echo "✅ Health check passed"
else
    echo "❌ Health check failed"
    exit 1
fi
echo ""

# Send test messages
echo "📨 Sending test messages to Kafka..."
for i in {1..5}; do
    ORDER_ID=$(uuidgen)
    RESPONSE=$(curl -s -X POST http://localhost:8081/orders/$ORDER_ID/process)
    if echo "$RESPONSE" | grep -q "processing"; then
        echo "✅ Message $i sent successfully (Order ID: $ORDER_ID)"
    else
        echo "❌ Failed to send message $i"
    fi
    sleep 1
done
echo ""

# Check metrics endpoint
echo "📊 Checking metrics endpoint..."
METRICS=$(curl -s http://localhost:8081/metrics)
if echo "$METRICS" | grep -q "http_server_requests"; then
    echo "✅ Metrics endpoint is working"
else
    echo "❌ Metrics endpoint failed"
fi
echo ""

# Display service URLs
echo "🌐 Service URLs:"
echo "   Grafana:        http://localhost:3000 (admin/admin)"
echo "   Prometheus:     http://localhost:9090"
echo "   Kafka UI:       http://localhost:8085"
echo "   Wolverine App:  http://localhost:8081"
echo "   Metrics:        http://localhost:8081/metrics"
echo ""

echo "✨ Test completed successfully!"
echo ""
echo "💡 Next steps:"
echo "   1. Open Grafana at http://localhost:3000"
echo "   2. View the 'Wolverine & Kafka Monitoring' dashboard"
echo "   3. Check Kafka UI at http://localhost:8085 to see messages"
echo "   4. View logs: docker-compose logs -f test-app"

