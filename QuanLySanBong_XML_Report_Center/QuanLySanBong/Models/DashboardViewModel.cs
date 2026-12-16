namespace QuanLySanBong.Models;

public sealed class DashboardViewModel
{
    public bool SqlConnected { get; set; }
    public bool MySqlConnected { get; set; }
    public string SqlMessage { get; set; } = "Chưa kiểm tra";
    public string MySqlMessage { get; set; } = "Chưa kiểm tra";
    public int PitchCount { get; set; }
    public int CustomerCount { get; set; }
    public int BookingCount { get; set; }
    public int ProductCount { get; set; }
    public List<RecentBooking> RecentBookings { get; set; } = [];
    public string UpdatedAt { get; set; } = DateTime.Now.ToString("dd/MM/yyyy HH:mm");
}

public sealed class RecentBooking
{
    public string Code { get; set; } = "";
    public string Customer { get; set; } = "";
    public string Pitch { get; set; } = "";
    public string Time { get; set; } = "";
    public string Status { get; set; } = "";
}
