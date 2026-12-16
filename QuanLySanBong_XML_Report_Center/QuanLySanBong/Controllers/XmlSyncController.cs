using Microsoft.AspNetCore.Mvc;
using QuanLySanBong.Models.Sync;
using QuanLySanBong.Services.Sync;

namespace QuanLySanBong.Controllers;

[Route("xml/sync")]
public sealed class XmlSyncController(MySqlToSqlServerSyncService sync) : Controller
{
    [HttpGet("")]
    public IActionResult Index() => View(new SyncResultViewModel());

    [HttpPost("run")]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Run(CancellationToken cancellationToken)
    {
        var result = await sync.SynchronizeAsync(cancellationToken);
        return View("Index", result);
    }

    [HttpGet("download/{fileName}")]
    public IActionResult Download(string fileName)
    {
        var path = sync.GetXmlPath(fileName);
        if (path is null) return NotFound();
        return PhysicalFile(path, "application/xml; charset=utf-8", fileName);
    }
}
