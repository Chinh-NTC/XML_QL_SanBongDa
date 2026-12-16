using System.Xml.Linq;

namespace QuanLySanBong.Models.Reports;

public sealed class GeneratedXmlReport
{
    public string Key { get; set; } = "";
    public string Title { get; set; } = "";
    public string TableName { get; set; } = "";
    public DateTime? FromDate { get; set; }
    public DateTime? ToDate { get; set; }
    public DateTimeOffset GeneratedAt { get; set; }
    public List<Dictionary<string, string>> Records { get; set; } = [];
    public bool DateFilterApplied { get; set; }
    public string? DateColumn { get; set; }
    public bool WasLimited { get; set; }
    public XDocument Xml { get; set; } = new();
    public string Html { get; set; } = "";
}
