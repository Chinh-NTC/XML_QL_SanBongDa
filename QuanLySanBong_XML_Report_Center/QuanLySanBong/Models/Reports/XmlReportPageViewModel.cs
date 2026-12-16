namespace QuanLySanBong.Models.Reports;

public sealed class XmlReportPageViewModel
{
    public string ReportKey { get; set; } = "bookings";
    public DateTime? FromDate { get; set; }
    public DateTime? ToDate { get; set; }
    public IReadOnlyList<ReportOption> Options { get; set; } = [];
    public GeneratedXmlReport? Result { get; set; }
    public string? Error { get; set; }
}
