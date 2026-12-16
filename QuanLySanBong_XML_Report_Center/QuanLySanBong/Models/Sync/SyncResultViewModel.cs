namespace QuanLySanBong.Models.Sync;

public sealed class SyncResultViewModel
{
    public string BatchId { get; set; } = "";
    public string Status { get; set; } = "";
    public string Message { get; set; } = "";
    public string? XmlFileName { get; set; }
    public string XmlPreview { get; set; } = "";
    public int CustomersRead { get; set; }
    public int PitchesRead { get; set; }
    public int BookingsRead { get; set; }
    public int Inserted { get; set; }
    public int Updated { get; set; }
    public int Skipped { get; set; }
    public int Rejected { get; set; }
    public List<string> Steps { get; set; } = [];
    public List<string> Errors { get; set; } = [];
}
