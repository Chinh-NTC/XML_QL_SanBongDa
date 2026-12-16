using System.Data;
using MySqlConnector;
using Microsoft.Extensions.Options;

namespace QuanLySanBong.Services;

public sealed class MySqlDataService(IOptions<DatabaseOptions> options)
{
    private readonly string _connectionString = options.Value.MySql;

    private static readonly string[] Tables =
    [
        "source_customer", "source_pitch", "source_booking",
        "source_booking_line", "source_sync_outbox"
    ];

    public async Task<int> CountAsync(string table)
    {
        if (!Tables.Contains(table, StringComparer.OrdinalIgnoreCase))
            throw new ArgumentException("Bảng không được hỗ trợ.");
        await using var connection = new MySqlConnection(_connectionString);
        await connection.OpenAsync();
        await using var command = new MySqlCommand($"SELECT COUNT(*) FROM `{table}`", connection);
        return Convert.ToInt32(await command.ExecuteScalarAsync());
    }

    public async Task<DataTable> ReadTableAsync(string table, int limit = 100)
    {
        if (!Tables.Contains(table, StringComparer.OrdinalIgnoreCase))
            throw new ArgumentException("Bảng không được hỗ trợ.");
        await using var connection = new MySqlConnection(_connectionString);
        await connection.OpenAsync();
        await using var command = new MySqlCommand($"SELECT * FROM `{table}` LIMIT @limit", connection);
        command.Parameters.AddWithValue("@limit", limit);
        await using var reader = await command.ExecuteReaderAsync();
        var result = new DataTable(table);
        result.Load(reader);
        return result;
    }
}
