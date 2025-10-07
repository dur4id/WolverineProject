using System;
using System.Threading;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using OpenTelemetry.Metrics;
using Wolverine;
using Wolverine.ErrorHandling;
using Wolverine.Kafka;

var builder = WebApplication.CreateBuilder(args);

builder.Services
    .AddOpenTelemetry()
    .WithMetrics(m =>
    {
        m.AddAspNetCoreInstrumentation();
        m.AddHttpClientInstrumentation();
        m.AddRuntimeInstrumentation();
        m.AddPrometheusExporter();
    });

builder.Host.UseWolverine(opts =>
{
    var bootstrap = builder.Configuration["KAFKA:BOOTSTRAP"] ?? "kafka:9092";
    opts.UseKafka(bootstrap)
        .ConfigureClient(client => { })
        .ConfigureConsumers(consumer => { })
        .ConfigureProducers(producer => { });

    opts.PublishMessage<ProcessOrder>()
        .ToKafkaTopic("orders");

    opts.ListenToKafkaTopic("orders")
        .ConfigureConsumer(config =>
        {
            config.GroupId = "orders-consumer";
            config.BootstrapServers = bootstrap;
        });

    opts.Policies
        .OnException<TimeoutException>()
        .RetryTimes(3);
});

builder.Services.AddControllers();

var app = builder.Build();

app.MapPrometheusScrapingEndpoint();
app.MapControllers();
app.MapGet("/", () => Results.Ok(new { ok = true, service = "WolverineProject", }));

app.Run();

public record ProcessOrder(Guid OrderId);
public class ProcessOrderHandler(ILogger<ProcessOrderHandler> logger)
{
    public Task Handle(ProcessOrder msg)
    {
        logger.LogInformation("Processing order {OrderId} from Kafka", msg.OrderId);

        // Simulate some processing work
        Thread.Sleep(100);

        logger.LogInformation("Successfully processed order {OrderId}", msg.OrderId);

        return Task.CompletedTask;
    }
}
