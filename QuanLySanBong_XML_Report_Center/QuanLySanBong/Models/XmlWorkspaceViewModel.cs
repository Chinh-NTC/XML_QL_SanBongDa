namespace QuanLySanBong.Models;

public sealed class XmlWorkspaceViewModel
{
    public string? FileName { get; set; }
    public string? XmlContent { get; set; }
    public string? HtmlPreview { get; set; }
    public List<string> Errors { get; set; } = [];
    public bool? IsValid { get; set; }
}
