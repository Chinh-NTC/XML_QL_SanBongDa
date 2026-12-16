using Microsoft.AspNetCore.Mvc;
using QuanLySanBong.Services;

namespace QuanLySanBong.Controllers;

[Route("du-lieu")]
public class DataController(SqlServerDataService sql, MySqlDataService mysql) : Controller
{
    [HttpGet("{key}")]
    public async Task<IActionResult> Index(string key)
    {
        try { return View(await sql.ReadTableAsync(key)); }
        catch (Exception ex)
        {
            TempData["Error"] = ex.Message;
            return RedirectToAction("Index", "Home");
        }
    }

    [HttpGet("mysql/{table}")]
    public async Task<IActionResult> MySql(string table)
    {
        try
        {
            var data = await mysql.ReadTableAsync(table);
            return View("MySql", data);
        }
        catch (Exception ex)
        {
            TempData["Error"] = ex.Message;
            return RedirectToAction("Index", "Home");
        }
    }
}
