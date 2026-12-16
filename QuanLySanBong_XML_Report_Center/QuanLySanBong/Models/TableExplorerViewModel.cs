namespace QuanLySanBong.Models;

public sealed class TableExplorerViewModel
{
    public string Title { get; set; } = "";
    public string TableName { get; set; } = "";
    public string? Error { get; set; }
    public List<string> Columns { get; set; } = [];
    public List<List<string>> Rows { get; set; } = [];
    public int TotalRows { get; set; }
}
