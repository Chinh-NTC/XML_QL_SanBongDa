using System.Text;
using Microsoft.AspNetCore.Mvc;
using QuanLySanBong.Models.Reports;
using QuanLySanBong.Services;

namespace QuanLySanBong.Controllers;

[Route("xml/reports")]
public sealed class XmlReportsController(XmlReportService reports) : Controller
{
    [HttpGet("")]
    public IActionResult Index()
    {
        return View(new XmlReportPageViewModel { Options = reports.AvailableReports });
    }

    [HttpPost("preview")]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Preview(XmlReportPageViewModel model, CancellationToken cancellationToken)
    {
        model.Options = reports.AvailableReports;
        try
        {
            model.Result = await reports.GenerateAsync(model.ReportKey, model.FromDate, model.ToDate, cancellationToken);
        }
        catch (Exception ex)
        {
            model.Error = ex.Message;
        }
        return View("Index", model);
    }

    [HttpGet("download-xml")]
    public async Task<IActionResult> DownloadXml(string reportKey, DateTime? fromDate, DateTime? toDate, CancellationToken cancellationToken)
    {
        try
        {
            var report = await reports.GenerateAsync(reportKey, fromDate, toDate, cancellationToken);
            var bytes = new UTF8Encoding(true).GetBytes(report.Xml.ToString());
            var fileName = $"{report.Key}-report-{DateTime.Now:yyyyMMdd-HHmmss}.xml";
            return File(bytes, "application/xml; charset=utf-8", fileName);
        }
        catch (Exception ex)
        {
            TempData["Error"] = ex.Message;
            return RedirectToAction(nameof(Index));
        }
    }

    [HttpGet("download-html")]
    public async Task<IActionResult> DownloadHtml(string reportKey, DateTime? fromDate, DateTime? toDate, CancellationToken cancellationToken)
    {
        try
        {
            var report = await reports.GenerateAsync(reportKey, fromDate, toDate, cancellationToken);
            var bytes = Encoding.UTF8.GetBytes(report.Html);
            var fileName = $"{report.Key}-report-{DateTime.Now:yyyyMMdd-HHmmss}.html";
            return File(bytes, "text/html; charset=utf-8", fileName);
        }
        catch (Exception ex)
        {
            TempData["Error"] = ex.Message;
            return RedirectToAction(nameof(Index));
        }
    }
}
