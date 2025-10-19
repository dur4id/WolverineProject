using Microsoft.AspNetCore.Mvc;
using Wolverine;

namespace WolverineProject.Controllers;

[ApiController]
[Route("[controller]")]
public class OrdersController(IMessageBus messageBus, ILogger<OrdersController> logger) : ControllerBase
{
    [HttpPost("{id:guid}/process")]
    public async Task<IActionResult> ProcessOrder(Guid id)
    {
        logger.LogInformation("Received request to process order {OrderId}", id);
        var message = new ProcessOrder(id);
        await messageBus.PublishAsync(message);
        logger.LogInformation("Published ProcessOrder message for {OrderId}", id);
        return Accepted(new { id, status = "processing", });
    }

    [HttpGet("{id:guid}")]
    public IActionResult GetOrder(Guid id) => Ok(new { id, status = "pending", });
}
