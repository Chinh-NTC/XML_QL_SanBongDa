# FieldPro – Quản lý cụm sân bóng

Ứng dụng ASP.NET Core MVC trên .NET 10, sử dụng SQL Server làm cơ sở dữ liệu nghiệp vụ chính, MySQL/MariaDB làm nguồn dữ liệu và XML làm định dạng trao đổi.

## 1. Công nghệ

- .NET 10 / ASP.NET Core MVC
- Microsoft.Data.SqlClient
- MySqlConnector
- SQL Server 2022
- MySQL 5.7+ / MariaDB tương thích
- XML, XSD, XSLT

## 2. Mở dự án

1. Cài .NET 10 SDK và Visual Studio 2022 phiên bản hỗ trợ .NET 10.
2. Giải nén ZIP.
3. Mở `QuanLySanBong.slnx` hoặc `QuanLySanBong/QuanLySanBong.csproj`.
4. Chờ NuGet restore hoàn tất.
5. Mở `appsettings.json` và chỉnh hai chuỗi kết nối theo máy cá nhân.
6. Chọn project `QuanLySanBong` làm Startup Project.
7. Chạy bằng HTTPS hoặc IIS Express.

## 3. Cấu hình database

Mặc định trong `QuanLySanBong/appsettings.json`:

```json
{
  "Database": {
    "SqlServer": "Server=localhost;Database=FootballFieldManagementDB;Trusted_Connection=True;TrustServerCertificate=True;MultipleActiveResultSets=True",
    "MySql": "Server=127.0.0.1;Port=3306;Database=FootballFieldSourceDB;User ID=root;Password=;CharSet=utf8mb4;Allow User Variables=True"
  }
}
```

### SQL Server

Nếu SQL Server của bạn dùng instance `SQLEXPRESS`, đổi `Server=localhost` thành `Server=localhost\\SQLEXPRESS`.

Nếu dùng SQL Server Authentication, thay `Trusted_Connection=True` bằng `User ID=...;Password=...`.

### MySQL trên XAMPP

Cấu hình mặc định giả định MySQL chạy cổng `3306`, tài khoản `root`, mật khẩu trống. Nếu bạn đã đặt mật khẩu cho root, cập nhật `Password`.

Tên database MySQL trong ảnh của bạn có thể hiển thị chữ thường `footballfieldsourcedb`; trên Windows MySQL/MariaDB thường không phân biệt hoa thường đối với tên database. Nếu môi trường có cấu hình phân biệt hoa thường, dùng đúng tên hiển thị trong phpMyAdmin.

Không đưa mật khẩu thật lên Git hoặc chia sẻ công khai. Có thể dùng User Secrets hoặc biến môi trường khi triển khai.

## 4. Chức năng hiện có

- Dashboard tổng quan, kiểm tra trạng thái kết nối SQL Server và MySQL.
- Đọc dữ liệu các bảng nghiệp vụ đã được cấu hình allowlist: sân bóng, đặt sân, khách hàng, hóa đơn, sản phẩm, nhân viên, bảng giá, vai trò, dịch vụ, biến động kho.
- Tra cứu năm bảng nguồn MySQL: khách hàng, sân, đặt sân, chi tiết đặt sân, hàng đợi đồng bộ.
- Trung tâm XML: tải XML mẫu, upload XML, validate theo XSD, chuyển đổi XSLT sang HTML preview.
- Giao diện responsive, sidebar điều hướng, màu xanh sân cỏ và bố cục quản trị.

## 5. Hợp đồng XML

- XSD: `QuanLySanBong/Xml/FootballFieldSync.xsd`
- XSLT: `QuanLySanBong/Xml/FootballFieldSync.xslt`
- XML mẫu có thể tải trong mục Trung tâm XML.

## 6. Giới hạn và công việc cần tiếp tục

Đây là bản nền ứng dụng có thể kết nối database, tra cứu dữ liệu và kiểm tra/chuyển đổi XML. Chưa được xem là bản production hoàn chỉnh:

- Các màn hình dữ liệu hiện ở chế độ đọc; chưa bật CRUD để tránh ghi sai vào schema hiện hữu khi chưa đối chiếu đầy đủ từng cột và quy tắc nghiệp vụ.
- Chưa triển khai đăng nhập, RBAC và nhật ký thao tác.
- Chưa triển khai quy trình đồng bộ hai chiều/đối soát thật. XML hiện được validate và transform; chưa ghi dữ liệu XML vào SQL Server.
- Chưa hoàn thiện toàn bộ nghiệp vụ đặt sân, đặt cọc, hoàn tiền, gói sân, kho, ca làm, tài chính và báo cáo.
- Cần chạy thử trên đúng SQL Server/MySQL của máy đích và kiểm tra các tên cột/schema thực tế.

## 7. Bảo mật

Bản hiện tại phù hợp chạy local trong môi trường học tập. Không triển khai ra Internet hoặc dùng dữ liệu thật trước khi bổ sung xác thực, phân quyền, CSRF policy phù hợp, audit log, quản lý secrets, backup và kiểm thử nghiệp vụ.


## Đồng bộ MySQL → XML → SQL Server

Mở menu **Đồng bộ MySQL → SQL** hoặc truy cập `/xml/sync`. Chức năng thực hiện quy trình 8 bước theo tài liệu thiết kế XML: Extract, Transform, Validate (XSD), Stage, Business Validation, Upsert, Commit & Log và Reconcile.

### Điều kiện trước khi chạy

1. MySQL `FootballFieldSourceDB` đã tạo các bảng `source_customer`, `source_pitch`, `source_booking`, `source_booking_line`, `source_sync_outbox`.
2. SQL Server `FootballFieldManagementDB` đã chạy script tạo schema có các bảng `IntegrationSourceSystem`, `IntegrationBatch`, `IntegrationEntityMap`, `IntegrationRecordLog`, `IntegrationError`, `StagingCustomer`, `StagingPitch`, `StagingBooking` cùng các bảng nghiệp vụ `KhachHang`, `LoaiSan`, `SanBong`, `DatSan`.
3. Cấu hình đúng hai connection string trong `appsettings.json` hoặc User Secrets / biến môi trường. Không đưa mật khẩu thật lên Git.
4. Kiểm tra `LoaiSan` có mã `FIVE` và `SEVEN`.

### Mapping dữ liệu

- `source_customer` → `dbo.KhachHang`
- `source_pitch` → `dbo.SanBong` (ánh xạ `FIVE_A_SIDE` → `FIVE`, `SEVEN_A_SIDE` → `SEVEN`)
- `source_booking` → `dbo.DatSan` (ánh xạ trạng thái nguồn sang trạng thái đích; đặt `NguonDat='External'`, `TienThueSnapshot=0` và `TyLeDatCocSnapshot=30` vì schema nguồn không cung cấp giá thuê / tỷ lệ snapshot).
- `source_booking_line` hiện chưa được đưa vào hợp đồng XML và chưa đồng bộ.

Mỗi lượt chạy tạo một XML batch trong `App_Data/Sync`, kiểm tra XSD trước khi ghi SQL Server và sử dụng `IntegrationEntityMap` để tránh nhập trùng khi chạy lại. Dữ liệu MySQL không bị xóa. Booking bị thiếu tham chiếu hoặc trùng lịch được ghi nhận là Rejected.

**Lưu ý kiểm thử:** Chức năng cần được chạy thử trên hai database thực tế. Hãy sao lưu SQL Server trước lần chạy đầu tiên; các giá trị giá thuê trong booking đồng bộ hiện là 0 do schema nguồn không có trường giá.
