using QuanLySanBong.Services;
using QuanLySanBong.Services.Sync;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddControllersWithViews();
builder.Services.Configure<DatabaseOptions>(builder.Configuration.GetSection("Database"));
builder.Services.AddSingleton<DatabaseHealthService>();
builder.Services.AddSingleton<SqlServerDataService>();
builder.Services.AddSingleton<MySqlDataService>();
builder.Services.AddSingleton<XmlWorkspaceService>();
builder.Services.AddSingleton<XmlReportService>();
builder.Services.AddSingleton<MySqlToSqlServerSyncService>();

var app = builder.Build();
if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Home/Error");
    app.UseHsts();
}
app.UseHttpsRedirection();
app.UseStaticFiles();
app.UseRouting();
app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");
app.Run();
