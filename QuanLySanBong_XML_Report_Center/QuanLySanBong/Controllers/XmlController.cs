using System.Xml.Linq;
using Microsoft.AspNetCore.Mvc;
using QuanLySanBong.Models;
using QuanLySanBong.Services;

namespace QuanLySanBong.Controllers;

[Route("xml")]
public class XmlController(XmlWorkspaceService xml) : Controller
{
    [HttpGet("")]
    public IActionResult Index() => View(new XmlWorkspaceViewModel());

    [HttpPost("validate")]
    [RequestSizeLimit(2_000_000)]
    public async Task<IActionResult> Validate(IFormFile? file)
    {
        var model = new XmlWorkspaceViewModel();
        if (file is null || file.Length == 0)
        {
            model.Errors.Add("Vui lòng chọn một tệp XML.");
            return View("Index", model);
        }

        try
        {
            await using var stream = file.OpenReadStream();
            var result = await xml.ValidateAsync(stream);
            model.FileName = file.FileName;
            model.XmlContent = result.Document?.ToString();
            model.Errors = result.Errors;
            model.IsValid = result.Errors.Count == 0;
            if (model.IsValid == true && result.Document is not null)
                model.HtmlPreview = xml.Transform(result.Document);
        }
        catch (Exception ex)
        {
            model.IsValid = false;
            model.Errors.Add($"Không thể đọc XML: {ex.Message}");
        }
        return View("Index", model);
    }

    [HttpGet("sample")]
    public IActionResult Sample()
    {
        var document = new XDocument(
            new XElement("SyncBatch",
                new XAttribute("batchId", Guid.NewGuid().ToString("N")),
                new XAttribute("sourceSystem", "FootballFieldSourceDB"),
                new XAttribute("createdAt", DateTime.UtcNow.ToString("O")),
                new XElement("Customers",
                    new XElement("Customer",
                        new XAttribute("externalId", "CUS-1001"),
                        new XElement("FullName", "Nguyen Van A"),
                        new XElement("Phone", "0900000001"),
                        new XElement("Email", "a@example.com"))),
                new XElement("Pitches",
                    new XElement("Pitch",
                        new XAttribute("externalId", "PITCH-05"),
                        new XElement("Code", "S05-01"),
                        new XElement("Name", "San 5 so 01"),
                        new XElement("Type", "FIVE_A_SIDE"))),
                new XElement("Bookings",
                    new XElement("Booking",
                        new XAttribute("externalId", "BOOK-9001"),
                        new XAttribute("customerExternalId", "CUS-1001"),
                        new XAttribute("pitchExternalId", "PITCH-05"),
                        new XElement("StartAt", "2027-01-10T10:00:00"),
                        new XElement("EndAt", "2027-01-10T11:00:00"),
                        new XElement("Status", "REQUESTED")))));
        return File(System.Text.Encoding.UTF8.GetBytes(document.ToString()), "application/xml", "sample-sync-batch.xml");
    }
}
