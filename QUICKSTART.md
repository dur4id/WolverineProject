# Quick Start Guide

Get up and running with Wolverine, Kafka, and Grafana in 5 minutes!

## Step 1: Start All Services

```bash
docker-compose up -d
```

Wait about 30 seconds for all services to initialize.

## Step 2: Verify Services

Check that all services are running:

```bash
docker-compose ps
```

You should see all services in "Up" state:
- zookeeper
- kafka
- kafka-exporter
- prometheus
- grafana
- kafka-ui
- test-app

## Step 3: Test the Application

### Option A: Using the Test Script

**On macOS/Linux:**
```bash
./test-kafka.sh
```

**On Windows (PowerShell):**
```powershell
.\test-kafka.ps1
```

### Option B: Manual Testing

Send a test message:

```bash
# macOS/Linux
curl -X POST http://localhost:8081/orders/$(uuidgen)/process

# Windows PowerShell
$orderId = [guid]::NewGuid()
Invoke-WebRequest -Method POST -Uri "http://localhost:8081/orders/$orderId/process"
```

## Step 4: View the Results

### 1. Check Application Logs

```bash
docker-compose logs -f test-app
```

You should see:
- "Processing order {OrderId} from Kafka"
- "Successfully processed order {OrderId}"

### 2. View Messages in Kafka UI

1. Open http://localhost:8085
2. Click on "Topics"
3. Click on "orders"
4. View the messages

### 3. Monitor in Grafana

1. Open http://localhost:3000
2. Login: `admin` / `admin`
3. Go to Dashboards
4. Open "Wolverine & Kafka Monitoring"
5. Send more messages and watch the metrics update in real-time!

### 4. Query Metrics in Prometheus

1. Open http://localhost:9090
2. Try these queries:
   - `rate(http_server_requests_received_total[5m])`
   - `kafka_consumergroup_lag`
   - `kafka_topic_partition_current_offset`

## Step 5: Send More Messages

Generate some load to see the metrics:

```bash
# Send 10 messages
for i in {1..10}; do
  curl -X POST http://localhost:8081/orders/$(uuidgen)/process
  sleep 1
done
```

Or on Windows PowerShell:

```powershell
# Send 10 messages
1..10 | ForEach-Object {
  $orderId = [guid]::NewGuid()
  Invoke-WebRequest -Method POST -Uri "http://localhost:8081/orders/$orderId/process"
  Start-Sleep -Seconds 1
}
```

## What's Happening?

1. **HTTP Request** → Your POST request hits the OrdersController
2. **Message Published** → Wolverine publishes a ProcessOrder message to Kafka
3. **Kafka Storage** → Message is stored in the "orders" topic
4. **Message Consumed** → Wolverine consumes the message from Kafka
5. **Handler Execution** → ProcessOrderHandler processes the order
6. **Metrics Export** → OpenTelemetry exports metrics to Prometheus
7. **Visualization** → Grafana displays the metrics in dashboards

## Architecture Flow

```
┌─────────────┐
│   Client    │
└──────┬──────┘
       │ HTTP POST
       ▼
┌─────────────────┐
│ OrdersController│
└──────┬──────────┘
       │ Publish
       ▼
┌─────────────────┐      ┌──────────────┐
│   Wolverine     │─────▶│    Kafka     │
│   (Producer)    │      │   (orders)   │
└─────────────────┘      └──────┬───────┘
                                │
                                ▼
                         ┌──────────────┐
                         │  Wolverine   │
                         │  (Consumer)  │
                         └──────┬───────┘
                                │
                                ▼
                         ┌──────────────┐
                         │ProcessOrder  │
                         │   Handler    │
                         └──────┬───────┘
                                │
                                ▼
                         ┌──────────────┐
                         │OpenTelemetry │
                         └──────┬───────┘
                                │
                                ▼
                         ┌──────────────┐      ┌──────────────┐
                         │  Prometheus  │─────▶│   Grafana    │
                         └──────────────┘      └──────────────┘
```

## Troubleshooting

### Services won't start

```bash
# Stop everything
docker-compose down

# Remove volumes
docker-compose down -v

# Start fresh
docker-compose up -d
```

### Can't connect to Kafka

```bash
# Check Kafka logs
docker-compose logs kafka

# Restart Kafka
docker-compose restart kafka
```

### No metrics in Grafana

1. Check Prometheus targets: http://localhost:9090/targets
2. All should be "UP"
3. If not, restart services: `docker-compose restart`

## Next Steps

- Read the full [README.md](README.md) for detailed documentation
- Explore the Wolverine configuration in [Program.cs](Program.cs)
- Customize the Grafana dashboard
- Add more message handlers
- Implement error handling and dead letter queues

## Cleanup

When you're done:

```bash
# Stop all services
docker-compose down

# Remove all data (optional)
docker-compose down -v
```

## Support

- [Wolverine Documentation](https://wolverinefx.net/)
- [Wolverine Discord](https://discord.gg/WMxrvegf8H)
- [GitHub Issues](https://github.com/JasperFx/wolverine/issues)

Happy messaging! 🚀

