# Startup Guide - Wolverine + Kafka Project

Complete step-by-step guide to get the project running.

## 🚀 Quick Start (5 Minutes)

### Step 1: Start Infrastructure

```bash
# Start all Docker services
docker-compose up -d

# Wait for services to be ready (~30 seconds)
sleep 30
```

### Step 2: Create Kafka Topics

```bash
# macOS/Linux
./setup-kafka-topics.sh

# Windows PowerShell
.\setup-kafka-topics.ps1
```

### Step 3: Run the Application

**Option A: Run in Docker**
```bash
# Uncomment the test-app service in docker-compose.yaml
# Then restart
docker-compose up -d test-app
```

**Option B: Run Locally (Recommended for Development)**
```bash
# Run with auto-restart on file changes
dotnet watch run

# Or just run normally
dotnet run
```

### Step 4: Test It

```bash
# Send a test message
curl -X POST http://localhost:8888/orders/$(uuidgen)/process

# Or use the test script
./test-kafka.sh
```

### Step 5: Monitor

- **Grafana**: http://localhost:3000 (admin/admin)
- **Kafka UI**: http://localhost:8085
- **Prometheus**: http://localhost:9090

## 📋 Detailed Setup

### Prerequisites

- **Docker Desktop** installed and running
- **.NET 9.0 SDK** (for local development)
- **curl** (for testing)

### First-Time Setup

#### 1. Clone and Navigate

```bash
cd /path/to/WolverineProject
```

#### 2. Start Docker Services

```bash
docker-compose up -d
```

This starts:
- ✅ Zookeeper (Kafka coordination)
- ✅ Kafka (message broker)
- ✅ Kafka Exporter (metrics)
- ✅ Prometheus (metrics storage)
- ✅ Grafana (dashboards)
- ✅ Kafka UI (topic browser)

#### 3. Wait for Kafka to Be Ready

```bash
# Check if Kafka is ready
docker-compose logs kafka | grep "Kafka Server started"

# Or wait 30 seconds
sleep 30
```

#### 4. Create Kafka Topics

**Why?** The "orders" topic needs to exist before the app can publish/consume messages.

```bash
# Automated setup (recommended)
./setup-kafka-topics.sh

# Or manual creation
docker exec kafka kafka-topics \
  --create \
  --topic orders \
  --bootstrap-server localhost:9092 \
  --partitions 3 \
  --replication-factor 1
```

#### 5. Verify Topics

```bash
# List all topics
docker exec kafka kafka-topics --list --bootstrap-server localhost:9092

# Should show:
# __consumer_offsets
# orders
```

#### 6. Run the Application

**For Local Development:**
```bash
# Configuration is already set in appsettings.Development.json
# It uses localhost:9094 to connect to Kafka

dotnet watch run
```

**For Docker Deployment:**
```bash
# Uncomment test-app in docker-compose.yaml
# Then run:
docker-compose up -d test-app
```

#### 7. Test the Application

```bash
# Health check
curl http://localhost:8888/

# Send a message
curl -X POST http://localhost:8888/orders/12345678-1234-1234-1234-123456789012/process

# Expected response:
# {"orderId":"12345678-1234-1234-1234-123456789012","status":"processing"}
```

#### 8. Verify Message Processing

**Check Application Logs:**
```bash
# If running locally
# Logs appear in the terminal

# If running in Docker
docker-compose logs -f test-app
```

**Expected logs:**
```
info: OrdersController[0]
      Received request to process order 12345678-1234-1234-1234-123456789012
info: OrdersController[0]
      Published ProcessOrder message for 12345678-1234-1234-1234-123456789012
info: ProcessOrderHandler[0]
      Processing order 12345678-1234-1234-1234-123456789012 from Kafka
info: ProcessOrderHandler[0]
      Successfully processed order 12345678-1234-1234-1234-123456789012
```

**Check Kafka UI:**
1. Open http://localhost:8085
2. Click **Topics** → **orders**
3. Click **Messages** tab
4. You should see your message

**Check Grafana:**
1. Open http://localhost:3000
2. Login: admin / admin
3. Go to **Dashboards** → **Wolverine & Kafka Monitoring**
4. See metrics updating in real-time

## 🔧 Configuration

### Environment-Specific Configuration

| Environment | Kafka Bootstrap | Config File |
|-------------|----------------|-------------|
| **Local Development** | `localhost:9094` | `appsettings.Development.json` |
| **Docker** | `kafka:9092` | `appsettings.json` |
| **Production** | Set via env var | `KAFKA__BOOTSTRAP` |

### Kafka Topic Configuration

The "orders" topic is configured with:
- **Partitions**: 3 (for parallel processing)
- **Replication Factor**: 1 (single broker setup)
- **Retention**: 7 days (604800000 ms)
- **Consumer Group**: "orders-consumer"

## 🐛 Troubleshooting

### Issue: "Unknown topic or partition: orders"

**Cause**: The Kafka topic doesn't exist yet.

**Solution**:
```bash
./setup-kafka-topics.sh
```

### Issue: "Failed to resolve 'kafka:9092'"

**Cause**: Running app locally but using Docker hostname.

**Solution**: Configuration is already set in `appsettings.Development.json` to use `localhost:9094`. Just restart the app:
```bash
pkill -f WolverineProject
dotnet run
```

### Issue: "Connection refused on localhost:9094"

**Cause**: Kafka is not running.

**Solution**:
```bash
docker-compose up -d kafka
sleep 30  # Wait for Kafka to start
```

### Issue: Kafka won't start

**Cause**: Port conflict or corrupted data.

**Solution**:
```bash
# Stop everything
docker-compose down

# Remove data
rm -rf data/

# Start fresh
docker-compose up -d
sleep 30
./setup-kafka-topics.sh
```

### Issue: No messages appearing in Kafka

**Cause**: App might not be connected or topic doesn't exist.

**Solution**:
1. Check topic exists: `docker exec kafka kafka-topics --list --bootstrap-server localhost:9092`
2. Check app logs for errors
3. Verify Kafka is running: `docker-compose ps kafka`

### Issue: Consumer lag growing

**Cause**: Consumer is slow or erroring.

**Solution**:
1. Check app logs for exceptions
2. Check Grafana dashboard for consumer lag metrics
3. Increase consumer instances if needed

## 📊 Monitoring

### Grafana Dashboard

**URL**: http://localhost:3000 (admin/admin)

**Panels**:
1. **HTTP Request Rate** - Incoming API requests
2. **HTTP P95 Latency** - Response time percentile
3. **Kafka Consumer Lag** - Messages waiting to be processed
4. **Kafka Message Rate** - Messages per second

### Kafka UI

**URL**: http://localhost:8085

**Features**:
- Browse topics and partitions
- View messages
- Monitor consumer groups
- Check consumer lag

### Prometheus

**URL**: http://localhost:9090

**Useful Queries**:
```promql
# HTTP request rate
rate(http_server_requests_received_total[5m])

# Kafka consumer lag
kafka_consumergroup_lag{consumergroup="orders-consumer"}

# Message processing rate
rate(kafka_topic_partition_current_offset{topic="orders"}[5m])
```

### Application Metrics

**URL**: http://localhost:8888/metrics

Raw Prometheus metrics from the application.

## 🧪 Testing

### Manual Testing

```bash
# Send a single message
curl -X POST http://localhost:8888/orders/$(uuidgen)/process

# Send multiple messages
for i in {1..10}; do
  curl -X POST http://localhost:8888/orders/$(uuidgen)/process
  echo "Sent message $i"
  sleep 0.5
done
```

### Automated Testing

```bash
# Run the test script
./test-kafka.sh

# Or PowerShell
.\test-kafka.ps1
```

### Load Testing

```bash
# Send 100 messages
for i in {1..100}; do
  curl -X POST http://localhost:8888/orders/$(uuidgen)/process &
done
wait

# Monitor in Grafana
open http://localhost:3000
```

## 🔄 Daily Workflow

### Starting Your Day

```bash
# 1. Start infrastructure (if not already running)
docker-compose up -d

# 2. Verify Kafka is ready
docker-compose logs kafka | tail -20

# 3. Ensure topics exist
./setup-kafka-topics.sh

# 4. Start your app
dotnet watch run

# 5. Open monitoring
open http://localhost:3000  # Grafana
open http://localhost:8085  # Kafka UI
```

### During Development

```bash
# App auto-restarts on code changes (if using dotnet watch run)
# Just edit files and save

# Test your changes
curl -X POST http://localhost:8888/orders/$(uuidgen)/process

# Check logs in terminal
# Monitor in Grafana
```

### Ending Your Day

```bash
# Stop the app (Ctrl+C)

# Optional: Stop infrastructure (or leave running)
docker-compose down

# Optional: Keep infrastructure running for faster startup tomorrow
# Just leave it running
```

## 🧹 Cleanup

### Soft Cleanup (Keep Data)

```bash
# Stop all services
docker-compose down

# Data persists in ./data/ directory
```

### Hard Cleanup (Remove Everything)

```bash
# Stop all services
docker-compose down

# Remove all data
rm -rf data/

# Remove build artifacts
dotnet clean
rm -rf bin/ obj/
```

### Fresh Start

```bash
# Complete reset
docker-compose down
rm -rf data/
dotnet clean

# Start fresh
docker-compose up -d
sleep 30
./setup-kafka-topics.sh
dotnet run
```

## 📚 Additional Resources

- **[README.md](README.md)** - Project overview and architecture
- **[LOCAL_DEVELOPMENT.md](LOCAL_DEVELOPMENT.md)** - Local development guide
- **[PORTS_REFERENCE.md](PORTS_REFERENCE.md)** - Port configuration reference
- **[DATA_VOLUMES.md](DATA_VOLUMES.md)** - Data persistence and backup
- **[QUICKSTART.md](QUICKSTART.md)** - 5-minute quick start

## ✅ Checklist

Before starting development, ensure:

- [ ] Docker Desktop is running
- [ ] `docker-compose up -d` completed successfully
- [ ] Kafka is ready (wait 30 seconds or check logs)
- [ ] Topics created (`./setup-kafka-topics.sh`)
- [ ] App configuration correct (`appsettings.Development.json`)
- [ ] App starts without errors (`dotnet run`)
- [ ] Can send test message successfully
- [ ] Message appears in Kafka UI
- [ ] Grafana dashboard shows metrics

## 🎉 Success Indicators

You know everything is working when:

✅ `docker-compose ps` shows all services as "Up"
✅ `curl http://localhost:8888/` returns `{"ok":true}`
✅ Sending a message returns HTTP 202 Accepted
✅ App logs show "Processing order ... from Kafka"
✅ Kafka UI shows messages in "orders" topic
✅ Grafana dashboard shows activity
✅ No errors in application logs

Happy coding! 🚀

