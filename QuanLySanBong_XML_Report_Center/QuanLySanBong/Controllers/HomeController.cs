using Microsoft.AspNetCore.Mvc;
using QuanLySanBong.Models;
using QuanLySanBong.Services;

namespace QuanLySanBong.Controllers;

public class HomeController(
    DatabaseHealthService health,
    SqlServerDataService sql,
    MySqlDataService mysql) : Controller
{
    public async Task<IActionResult> Index()
    {
        var model = new DashboardViewModel();
        var sqlTask = health.CheckSqlServerAsync();
        var mysqlTask = health.CheckMySqlAsync();
        var checks = await Task.WhenAll(sqlTask, mysqlTask);
        model.SqlConnected = checks[0].Connected;
        model.SqlMessage = checks[0].Message;
        model.MySqlConnected = checks[1].Connected;
        model.MySqlMessage = checks[1].Message;

        if (model.SqlConnected)
        {
            model.PitchCount = await SafeCount(() => sql.CountAsync("SanBong"));
            model.BookingCount = await SafeCount(() => sql.CountAsync("DatSan"));
        }
        if (model.MySqlConnected)
        {
            model.CustomerCount = await SafeCount(() => mysql.CountAsync("source_customer"));
            model.ProductCount = await SafeCount(() => mysql.CountAsync("source_pitch"));
        }
        return View(model);
    }

    public IActionResult Privacy() => View();
    public IActionResult Error() => View();

    private static async Task<int> SafeCount(Func<Task<int>> action)
    {
        try { return await action(); }
        catch { return 0; }
    }
}
