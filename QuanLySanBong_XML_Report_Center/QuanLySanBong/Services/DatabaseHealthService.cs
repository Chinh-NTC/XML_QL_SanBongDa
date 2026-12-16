using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Options;
using MySqlConnector;

namespace QuanLySanBong.Services;

public sealed class DatabaseHealthService(IOptions<DatabaseOptions> options)
{
    private readonly DatabaseOptions _options = options.Value;

    public async Task<(bool Connected, string Message)> CheckSqlServerAsync()
    {
        try
        {
            await using var connection = new SqlConnection(_options.SqlServer);
            await connection.OpenAsync();
            await using var command = new SqlCommand("SELECT DB_NAME()", connection);
            var name = Convert.ToString(await command.ExecuteScalarAsync());
            return (true, $"Đã kết nối · {name}");
        }
        catch (Exception ex)
        {
            return (false, ShortError(ex));
        }
    }

    public async Task<(bool Connected, string Message)> CheckMySqlAsync()
    {
        try
        {
            await using var connection = new MySqlConnection(_options.MySql);
            await connection.OpenAsync();
            await using var command = new MySqlCommand("SELECT DATABASE()", connection);
            var name = Convert.ToString(await command.ExecuteScalarAsync());
            return (true, $"Đã kết nối · {name}");
        }
        catch (Exception ex)
        {
            return (false, ShortError(ex));
        }
    }

    private static string ShortError(Exception ex) =>
        ex.Message.Length > 150 ? ex.Message[..150] + "…" : ex.Message;
}
