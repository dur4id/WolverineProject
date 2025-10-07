#!/bin/bash

# Setup Kafka Topics for Wolverine Project
# This script creates all required Kafka topics

set -e

echo "🔧 Setting up Kafka topics..."

# Wait for Kafka to be ready
echo "⏳ Waiting for Kafka to be ready..."
max_attempts=30
attempt=0

while [ $attempt -lt $max_attempts ]; do
    if docker exec kafka kafka-broker-api-versions --bootstrap-server localhost:9092 > /dev/null 2>&1; then
        echo "✅ Kafka is ready!"
        break
    fi
    attempt=$((attempt + 1))
    echo "   Attempt $attempt/$max_attempts - Kafka not ready yet..."
    sleep 2
done

if [ $attempt -eq $max_attempts ]; then
    echo "❌ Kafka failed to start after $max_attempts attempts"
    exit 1
fi

# Create topics
echo ""
echo "📝 Creating Kafka topics..."

# Create 'orders' topic
if docker exec kafka kafka-topics --list --bootstrap-server localhost:9092 | grep -q "^orders$"; then
    echo "   ℹ️  Topic 'orders' already exists"
else
    docker exec kafka kafka-topics \
        --create \
        --topic orders \
        --bootstrap-server localhost:9092 \
        --partitions 3 \
        --replication-factor 1 \
        --config retention.ms=604800000 \
        --config segment.ms=86400000
    echo "   ✅ Created topic 'orders' (3 partitions, 7-day retention)"
fi

# List all topics
echo ""
echo "📋 Current Kafka topics:"
docker exec kafka kafka-topics --list --bootstrap-server localhost:9092

# Describe the orders topic
echo ""
echo "📊 Topic 'orders' details:"
docker exec kafka kafka-topics --describe --topic orders --bootstrap-server localhost:9092

echo ""
echo "✅ Kafka topics setup complete!"
echo ""
echo "🚀 You can now:"
echo "   1. Start your app: dotnet run"
echo "   2. Send messages: curl -X POST http://localhost:5000/orders/\$(uuidgen)/process"
echo "   3. View in Kafka UI: http://localhost:8085"

