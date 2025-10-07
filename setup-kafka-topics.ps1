# Setup Kafka Topics for Wolverine Project
# This script creates all required Kafka topics

Write-Host "🔧 Setting up Kafka topics..." -ForegroundColor Cyan

# Wait for Kafka to be ready
Write-Host "⏳ Waiting for Kafka to be ready..." -ForegroundColor Yellow
$maxAttempts = 30
$attempt = 0

while ($attempt -lt $maxAttempts) {
    try {
        docker exec kafka kafka-broker-api-versions --bootstrap-server localhost:9092 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✅ Kafka is ready!" -ForegroundColor Green
            break
        }
    }
    catch {
        # Continue waiting
    }
    
    $attempt++
    Write-Host "   Attempt $attempt/$maxAttempts - Kafka not ready yet..." -ForegroundColor Gray
    Start-Sleep -Seconds 2
}

if ($attempt -eq $maxAttempts) {
    Write-Host "❌ Kafka failed to start after $maxAttempts attempts" -ForegroundColor Red
    exit 1
}

# Create topics
Write-Host ""
Write-Host "📝 Creating Kafka topics..." -ForegroundColor Cyan

# Check if 'orders' topic exists
$existingTopics = docker exec kafka kafka-topics --list --bootstrap-server localhost:9092

if ($existingTopics -contains "orders") {
    Write-Host "   ℹ️  Topic 'orders' already exists" -ForegroundColor Yellow
}
else {
    docker exec kafka kafka-topics `
        --create `
        --topic orders `
        --bootstrap-server localhost:9092 `
        --partitions 3 `
        --replication-factor 1 `
        --config retention.ms=604800000 `
        --config segment.ms=86400000
    
    Write-Host "   ✅ Created topic 'orders' (3 partitions, 7-day retention)" -ForegroundColor Green
}

# List all topics
Write-Host ""
Write-Host "📋 Current Kafka topics:" -ForegroundColor Cyan
docker exec kafka kafka-topics --list --bootstrap-server localhost:9092

# Describe the orders topic
Write-Host ""
Write-Host "📊 Topic 'orders' details:" -ForegroundColor Cyan
docker exec kafka kafka-topics --describe --topic orders --bootstrap-server localhost:9092

Write-Host ""
Write-Host "✅ Kafka topics setup complete!" -ForegroundColor Green
Write-Host ""
Write-Host "🚀 You can now:" -ForegroundColor Cyan
Write-Host "   1. Start your app: dotnet run"
Write-Host "   2. Send messages: curl -X POST http://localhost:5000/orders/`$(New-Guid)/process"
Write-Host "   3. View in Kafka UI: http://localhost:8085"

