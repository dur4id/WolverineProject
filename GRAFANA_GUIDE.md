# Grafana Monitoring Guide

Complete guide to viewing metrics and dashboards in Grafana.

## 🌐 Accessing Grafana

**URL**: http://localhost:3000

**Login**:
- Username: `admin`
- Password: `admin`

(You may be prompted to change the password on first login - you can skip this)

## 📊 Viewing the Dashboard

### Quick Access

1. Open http://localhost:3000
2. Login with admin/admin
3. Click **Dashboards** in the left sidebar (or the hamburger menu)
4. Click **Wolverine & Kafka Monitoring**

### Dashboard Panels

The dashboard has 4 main panels:

**1. HTTP Request Rate**
- Shows requests per second to your API
- Should increase when you send messages
- Query: `rate(http_server_requests_received_total[5m])`

**2. HTTP P95 Latency**
- Shows 95th percentile response time
- Lower is better (< 100ms is good)
- Query: `histogram_quantile(0.95, ...)`

**3. Kafka Consumer Lag**
- Shows how many messages are waiting to be processed
- Should be 0 or very low
- High lag = messages piling up
- Query: `kafka_consumergroup_lag{consumergroup="orders-consumer"}`

**4. Kafka Message Rate**
- Shows messages per second being produced
- Should match your send rate
- Query: `rate(kafka_topic_partition_current_offset{topic="orders"}[5m])`

## 🚀 Quick Start

### Generate Test Data

To see metrics in Grafana, you need to send some messages:

```bash
# Option 1: Use the automated script
./start-and-test.sh

# Option 2: Manual testing
for i in {1..20}; do
  curl -X POST http://localhost:5000/orders/$(uuidgen)/process
  sleep 0.5
done
```

### View Metrics

1. Open Grafana: http://localhost:3000
2. Go to **Dashboards** → **Wolverine & Kafka Monitoring**
3. Wait 10-15 seconds for metrics to appear
4. You should see:
   - HTTP Request Rate showing activity
   - Latency measurements
   - Kafka metrics updating

## 🔍 Troubleshooting

### Issue: Dashboard shows "No Data"

**Possible Causes**:
1. Application is not running
2. No messages have been sent
3. Prometheus is not scraping metrics
4. Datasource is not configured

**Solutions**:

**Check 1: Is the app running?**
```bash
# Check if app is listening on port 5000
lsof -i :5000

# If not running, start it:
dotnet run
# or
./start-and-test.sh
```

**Check 2: Send test messages**
```bash
curl -X POST http://localhost:5000/orders/$(uuidgen)/process
```

**Check 3: Verify Prometheus is scraping**
1. Open http://localhost:9090
2. Go to **Status** → **Targets**
3. Check if `wolverine-app-local` is **UP**
4. If DOWN, check the error message

**Check 4: Verify datasource**
1. In Grafana, go to **Connections** → **Data sources**
2. Click **Prometheus**
3. Scroll down and click **Save & Test**
4. Should show "Successfully queried the Prometheus API"

### Issue: Prometheus target is DOWN

**Check Prometheus targets**:
```bash
curl http://localhost:9090/api/v1/targets | python3 -m json.tool
```

**Common issues**:

**1. App not running**
```bash
# Start the app
dotnet run
```

**2. Wrong port in prometheus.yml**
- Local app should use port 5000
- Docker app should use port 8081
- Check `infra/prometheus.yml`

**3. Prometheus needs restart**
```bash
docker-compose restart prometheus
```

### Issue: Metrics are old/stale

**Cause**: Dashboard time range is wrong

**Solution**:
1. In Grafana dashboard, look at top-right corner
2. Click the time range dropdown (e.g., "Last 6 hours")
3. Select "Last 5 minutes" or "Last 15 minutes"
4. Click "Refresh dashboard" icon

### Issue: Some panels show data, others don't

**Cause**: Different metrics sources

**Check each metric**:

**HTTP metrics** (from your app):
```bash
curl http://localhost:5000/metrics | grep http_server
```

**Kafka metrics** (from kafka-exporter):
```bash
curl http://localhost:9308/metrics | grep kafka_
```

If one is missing, that service is down.

### Issue: "Failed to query Prometheus"

**Cause**: Prometheus is not running or not accessible

**Solution**:
```bash
# Check Prometheus is running
docker-compose ps prometheus

# Restart Prometheus
docker-compose restart prometheus

# Check Prometheus logs
docker-compose logs prometheus
```

## 📈 Understanding the Metrics

### HTTP Request Rate

**What it shows**: Requests per second

**Good values**:
- 0 = No traffic
- 1-10 = Light traffic
- 10+ = Active traffic

**How to increase**:
```bash
# Send more requests
for i in {1..100}; do
  curl -X POST http://localhost:5000/orders/$(uuidgen)/process &
done
wait
```

### HTTP P95 Latency

**What it shows**: 95% of requests complete within this time

**Good values**:
- < 50ms = Excellent
- 50-100ms = Good
- 100-500ms = Acceptable
- > 500ms = Slow (investigate)

**High latency causes**:
- Kafka is slow
- Database is slow
- High CPU usage
- Network issues

### Kafka Consumer Lag

**What it shows**: Messages waiting to be processed

**Good values**:
- 0 = All caught up ✅
- 1-10 = Slight backlog ⚠️
- 100+ = Serious backlog ❌

**High lag causes**:
- Consumer is slow
- Consumer crashed
- Too many messages
- Processing errors

**Fix high lag**:
```bash
# Check app logs for errors
tail -f wolverine-app.log

# Restart the app
pkill -f WolverineProject
dotnet run
```

### Kafka Message Rate

**What it shows**: Messages produced per second

**Should match**: Your send rate

**Example**:
- Sending 10 msg/sec → Should show ~10
- Sending 1 msg/sec → Should show ~1

## 🎯 Common Tasks

### View Real-Time Metrics

1. Open dashboard
2. Set time range to "Last 5 minutes"
3. Enable auto-refresh (top-right, select "5s" or "10s")
4. Send messages and watch metrics update

### Compare Time Periods

1. Click time range dropdown
2. Select "Last 6 hours"
3. See how metrics changed over time
4. Identify patterns or issues

### Export Dashboard

1. Open dashboard
2. Click share icon (top-right)
3. Go to **Export** tab
4. Click **Save to file**
5. Downloads JSON file

### Create Alert

1. Edit a panel (click title → Edit)
2. Go to **Alert** tab
3. Create alert rule (e.g., "Lag > 100")
4. Configure notification channel
5. Save

## 🔧 Advanced Features

### Explore Metrics

1. Click **Explore** in left sidebar (compass icon)
2. Select **Prometheus** datasource
3. Enter a query:
```promql
# All HTTP metrics
{__name__=~"http_.*"}

# All Kafka metrics
{__name__=~"kafka_.*"}

# Specific metric
http_server_requests_received_total
```
4. Click **Run query**

### Custom Queries

**Request rate by endpoint**:
```promql
rate(http_server_requests_received_total[5m])
```

**Error rate**:
```promql
rate(http_server_requests_failed_total[5m])
```

**Consumer lag by partition**:
```promql
kafka_consumergroup_lag{consumergroup="orders-consumer"}
```

**Topic size**:
```promql
kafka_topic_partition_current_offset{topic="orders"}
```

### Add New Panel

1. Open dashboard
2. Click **Add** → **Visualization**
3. Select **Prometheus** datasource
4. Enter query
5. Choose visualization type (Graph, Stat, Gauge, etc.)
6. Click **Apply**
7. Click **Save dashboard** (top-right)

## ✅ Verification Checklist

Before expecting to see data in Grafana:

- [ ] Grafana is accessible at http://localhost:3000
- [ ] Can login with admin/admin
- [ ] Dashboard "Wolverine & Kafka Monitoring" exists
- [ ] Prometheus datasource is configured
- [ ] Prometheus is running (http://localhost:9090)
- [ ] Application is running on port 5000
- [ ] Application exposes metrics at http://localhost:5000/metrics
- [ ] Kafka is running
- [ ] Kafka-exporter is running
- [ ] Test messages have been sent
- [ ] Time range is set to recent (Last 5-15 minutes)

## 🎉 Success Indicators

You know Grafana is working when:

✅ Can access http://localhost:3000
✅ Dashboard loads without errors
✅ At least one panel shows data
✅ HTTP Request Rate shows activity after sending messages
✅ Kafka Consumer Lag shows 0 or low numbers
✅ Metrics update in real-time (with auto-refresh)
✅ Prometheus datasource test succeeds

## 📚 Quick Reference

### URLs
- **Grafana**: http://localhost:3000
- **Prometheus**: http://localhost:9090
- **App Metrics**: http://localhost:5000/metrics
- **Kafka Metrics**: http://localhost:9308/metrics

### Commands
```bash
# Start everything and generate test data
./start-and-test.sh

# Send a single message
curl -X POST http://localhost:5000/orders/$(uuidgen)/process

# Send 20 messages
for i in {1..20}; do
  curl -X POST http://localhost:5000/orders/$(uuidgen)/process
  sleep 0.5
done

# Check Prometheus targets
curl http://localhost:9090/api/v1/targets

# Check app metrics
curl http://localhost:5000/metrics

# Restart Prometheus
docker-compose restart prometheus

# Restart Grafana
docker-compose restart grafana
```

### Default Credentials
- **Username**: admin
- **Password**: admin

## 🆘 Still Not Working?

If you've tried everything and Grafana still shows no data:

1. **Run the automated script**:
   ```bash
   ./start-and-test.sh
   ```

2. **Check all services are running**:
   ```bash
   docker-compose ps
   lsof -i :5000  # App
   ```

3. **Verify Prometheus can scrape**:
   ```bash
   curl http://localhost:5000/metrics
   ```

4. **Check Prometheus targets**:
   - Open http://localhost:9090/targets
   - All should be UP

5. **Restart everything**:
   ```bash
   docker-compose restart
   pkill -f WolverineProject
   dotnet run
   ```

6. **Check logs**:
   ```bash
   docker-compose logs grafana
   docker-compose logs prometheus
   tail -f wolverine-app.log
   ```

Happy monitoring! 📊

