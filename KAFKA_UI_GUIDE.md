# Kafka UI Guide

Complete guide to using Kafka UI to view and manage your Kafka topics and messages.

## 🌐 Accessing Kafka UI

**URL**: http://localhost:8085

No login required - just open the URL in your browser.

## 📊 Main Features

### 1. Dashboard (Home Page)

When you first open Kafka UI, you'll see:
- **Cluster Overview**: "local" cluster status
- **Brokers**: Number of Kafka brokers (should show 1)
- **Topics**: Number of topics
- **Consumer Groups**: Active consumer groups

### 2. Topics View

**Navigation**: Click **Topics** in the left sidebar

You'll see a list of all topics:
- `__consumer_offsets` (internal Kafka topic)
- `orders` (your application topic)

**For each topic, you can see**:
- Number of partitions
- Replication factor
- Number of messages
- Size on disk

### 3. Viewing Messages in a Topic

**Steps to view messages**:

1. Click **Topics** in the sidebar
2. Click on the **orders** topic
3. Click the **Messages** tab
4. Messages will load automatically

**What you'll see**:
- **Partition**: Which partition the message is in (0, 1, or 2)
- **Offset**: Message position in the partition
- **Timestamp**: When the message was produced
- **Key**: Message key (if any)
- **Value**: The actual message content (JSON)

**Example message**:
```json
{
  "orderId": "12345678-1234-1234-1234-123456789012"
}
```

### 4. Filtering Messages

**Live Mode** (default):
- Shows newest messages as they arrive
- Auto-refreshes

**Offset Mode**:
- View messages from a specific offset
- Useful for debugging specific messages

**Filters**:
- Filter by partition
- Filter by offset range
- Search message content

### 5. Consumer Groups

**Navigation**: Click **Consumers** in the left sidebar

You'll see:
- **orders-consumer**: Your Wolverine app's consumer group

**Click on a consumer group to see**:
- **Members**: Active consumers
- **Lag**: How many messages are waiting to be processed
- **Offset**: Current position in each partition

**Healthy consumer**:
- Lag should be 0 or very low
- Members should show your app

**Unhealthy consumer**:
- High lag (messages piling up)
- No members (app not running)

### 6. Brokers

**Navigation**: Click **Brokers** in the left sidebar

Shows:
- Broker ID: 1
- Host: kafka
- Port: 9092
- Status: Online

## 🧪 Testing with Kafka UI

### Test 1: Send a Message and View It

```bash
# 1. Send a message
curl -X POST http://localhost:5000/orders/test-12345/process

# 2. Open Kafka UI
open http://localhost:8085

# 3. Navigate to Topics → orders → Messages

# 4. You should see your message:
{
  "orderId": "test-12345"
}
```

### Test 2: Monitor Consumer Lag

```bash
# 1. Send multiple messages
for i in {1..10}; do
  curl -X POST http://localhost:5000/orders/$(uuidgen)/process
  sleep 0.5
done

# 2. Open Kafka UI → Consumers → orders-consumer

# 3. Watch the lag:
# - Should start at 10 (10 messages waiting)
# - Should quickly drop to 0 (all processed)
```

### Test 3: View Message Details

1. Go to **Topics** → **orders** → **Messages**
2. Click on any message row
3. See detailed view:
   - Headers
   - Key
   - Value (formatted JSON)
   - Partition
   - Offset
   - Timestamp

## 🔍 Troubleshooting

### Issue: Kafka UI shows "No topics"

**Cause**: Kafka is not ready or topics don't exist

**Solution**:
```bash
# Check if Kafka is running
docker-compose ps kafka

# Create topics
./setup-kafka-topics.sh

# Refresh Kafka UI
```

### Issue: "orders" topic exists but no messages

**Possible causes**:
1. No messages have been sent yet
2. Messages were sent but consumed and deleted (if retention is low)
3. Wrong topic name

**Solution**:
```bash
# Send a test message
curl -X POST http://localhost:5000/orders/$(uuidgen)/process

# Refresh the Messages tab in Kafka UI
```

### Issue: Messages not appearing in real-time

**Cause**: Live mode might be off

**Solution**:
1. In the Messages tab, check the toggle at the top
2. Enable "Live Mode"
3. Messages should appear as they arrive

### Issue: Consumer group shows high lag

**Cause**: Consumer is slow or not running

**Solution**:
```bash
# Check if your app is running
ps aux | grep WolverineProject

# Check app logs for errors
# If running in Docker:
docker-compose logs test-app

# If running locally:
# Check the terminal where you ran dotnet run
```

### Issue: "Connection refused" or "Cannot connect to Kafka"

**Cause**: Kafka is not running or not ready

**Solution**:
```bash
# Restart Kafka
docker-compose restart kafka

# Wait for it to be ready
sleep 30

# Restart Kafka UI
docker-compose restart kafka-ui
```

## 📈 Monitoring Best Practices

### 1. Check Consumer Lag Regularly

- **Good**: Lag = 0 (all messages processed)
- **Warning**: Lag = 1-10 (slight backlog)
- **Bad**: Lag > 100 (messages piling up)

### 2. Monitor Message Rate

- Go to **Topics** → **orders**
- Check "Messages/sec" metric
- Should match your application's send rate

### 3. Watch for Errors

- Check **Consumers** tab
- Look for consumer group errors
- Check if members are active

### 4. Verify Partitions

- **Topics** → **orders** → **Partitions** tab
- All 3 partitions should have messages
- Messages should be distributed evenly

## 🎯 Common Tasks

### View Latest Messages

1. **Topics** → **orders** → **Messages**
2. Enable "Live Mode"
3. Latest messages appear at the top

### Search for a Specific Order ID

1. **Topics** → **orders** → **Messages**
2. Use the search box
3. Enter the order ID (e.g., "test-12345")
4. Messages matching the search will be highlighted

### Check Message Count

1. **Topics** → **orders**
2. Look at "Messages" column
3. Shows total messages across all partitions

### View Partition Distribution

1. **Topics** → **orders** → **Partitions** tab
2. See message count per partition:
   - Partition 0: X messages
   - Partition 1: Y messages
   - Partition 2: Z messages

### Delete Messages (Clear Topic)

⚠️ **Warning**: This deletes all messages!

1. **Topics** → **orders**
2. Click the **⋮** (three dots) menu
3. Select "Clear Messages"
4. Confirm

**Alternative (command line)**:
```bash
docker exec kafka kafka-topics \
  --delete \
  --topic orders \
  --bootstrap-server localhost:9092

# Recreate the topic
./setup-kafka-topics.sh
```

## 🔧 Advanced Features

### Create a New Topic

1. Click **Topics**
2. Click **Add Topic** button
3. Enter topic name
4. Set partitions (e.g., 3)
5. Set replication factor (1 for single broker)
6. Click **Create**

### Modify Topic Configuration

1. **Topics** → **orders**
2. Click **Edit Settings**
3. Modify retention, segment size, etc.
4. Click **Save**

### Produce a Test Message

1. **Topics** → **orders**
2. Click **Produce Message** button
3. Enter message content:
```json
{
  "orderId": "manual-test-123"
}
```
4. Click **Produce**

### View Topic Configuration

1. **Topics** → **orders**
2. Click **Settings** tab
3. See all configuration:
   - Retention time
   - Segment size
   - Compression type
   - etc.

## 📱 UI Layout

```
┌─────────────────────────────────────────────────────────┐
│ Kafka UI                                    [Settings]  │
├──────────┬──────────────────────────────────────────────┤
│          │                                              │
│ Dashboard│  Cluster: local                              │
│          │  ┌────────────────────────────────────────┐  │
│ Topics   │  │ Topics: 2                              │  │
│          │  │ Brokers: 1                             │  │
│ Consumers│  │ Consumer Groups: 1                     │  │
│          │  └────────────────────────────────────────┘  │
│ Brokers  │                                              │
│          │  Recent Topics:                              │
│ Schema   │  • orders (3 partitions, 5 messages)         │
│ Registry │  • __consumer_offsets                        │
│          │                                              │
│ Connect  │                                              │
│          │                                              │
└──────────┴──────────────────────────────────────────────┘
```

## ✅ Verification Checklist

After sending messages, verify in Kafka UI:

- [ ] **Topics** page shows "orders" topic
- [ ] Topic shows correct partition count (3)
- [ ] **Messages** tab shows your messages
- [ ] Messages have correct JSON format
- [ ] **Consumers** page shows "orders-consumer"
- [ ] Consumer lag is 0 or very low
- [ ] Consumer group has active members

## 🎉 Success Indicators

You know Kafka UI is working correctly when:

✅ Can access http://localhost:8085
✅ Dashboard shows cluster "local" as online
✅ Topics page lists "orders" topic
✅ Messages tab shows sent messages
✅ Consumer group "orders-consumer" is visible
✅ Consumer lag is low (< 10)
✅ Can search and filter messages
✅ Live mode shows new messages in real-time

## 📚 Additional Resources

- **Kafka UI GitHub**: https://github.com/provectus/kafka-ui
- **Kafka Documentation**: https://kafka.apache.org/documentation/
- **Project README**: [README.md](README.md)
- **Startup Guide**: [STARTUP_GUIDE.md](STARTUP_GUIDE.md)

Happy monitoring! 🚀

