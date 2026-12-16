using System.Data;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Options;
using QuanLySanBong.Models;

namespace QuanLySanBong.Services;

public sealed class SqlServerDataService(IOptions<DatabaseOptions> options)
{
    private readonly string _connectionString = options.Value.SqlServer;

    private static readonly Dictionary<string, string> Tables = new(StringComparer.OrdinalIgnoreCase)
    {
        ["pitches"] = "SanBong",
        ["bookings"] = "DatSan",
        ["customers"] = "KhachHang",
        ["invoices"] = "HoaDon",
        ["products"] = "SanPham",
        ["staff"] = "NhanVien",
        ["prices"] = "BangGia",
        ["roles"] = "VaiTro",
        ["services"] = "DonDichVu",
        ["inventory"] = "BienDongKho"
    };

    public IReadOnlyDictionary<string, string> AvailableTables => Tables;

    public async Task<int> CountAsync(string table)
    {
        if (!Tables.Values.Contains(table, StringComparer.OrdinalIgnoreCase))
            throw new ArgumentException("Bảng không được hỗ trợ.");
        await using var connection = new SqlConnection(_connectionString);
        await connection.OpenAsync();
        await using var command = new SqlCommand($"SELECT COUNT_BIG(1) FROM dbo.[{table}]", connection);
        return Convert.ToInt32(await command.ExecuteScalarAsync());
    }

    public async Task<TableExplorerViewModel> ReadTableAsync(string key)
    {
        if (!Tables.TryGetValue(key, out var table))
            throw new ArgumentException("Danh mục không tồn tại.");
        var model = new TableExplorerViewModel { TableName = table, Title = GetTitle(key) };
        await using var connection = new SqlConnection(_connectionString);
        await connection.OpenAsync();
        await using var command = new SqlCommand($"SELECT TOP (100) * FROM dbo.[{table}]", connection);
        await using var reader = await command.ExecuteReaderAsync();
        for (var i = 0; i < reader.FieldCount; i++) model.Columns.Add(reader.GetName(i));
        while (await reader.ReadAsync())
        {
            var row = new List<string>();
            for (var i = 0; i < reader.FieldCount; i++)
                row.Add(reader.IsDBNull(i) ? "—" : Convert.ToString(reader.GetValue(i)) ?? "—");
            model.Rows.Add(row);
        }
        model.TotalRows = model.Rows.Count;
        return model;
    }

    public async Task<List<string>> GetTableNamesAsync()
    {
        await using var connection = new SqlConnection(_connectionString);
        await connection.OpenAsync();
        await using var command = new SqlCommand(
            "SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA='dbo' AND TABLE_TYPE='BASE TABLE' ORDER BY TABLE_NAME", connection);
        await using var reader = await command.ExecuteReaderAsync();
        var names = new List<string>();
        while (await reader.ReadAsync()) names.Add(reader.GetString(0));
        return names;
    }

    private static string GetTitle(string key) => key switch
    {
        "pitches" => "Quản lý sân bóng",
        "bookings" => "Đặt sân",
        "customers" => "Khách hàng",
        "invoices" => "Hóa đơn",
        "products" => "Sản phẩm",
        "staff" => "Nhân viên",
        "prices" => "Bảng giá",
        "roles" => "Vai trò",
        "services" => "Đơn dịch vụ",
        "inventory" => "Biến động kho",
        _ => "Dữ liệu"
    };
}
