# Kết quả rà soát dự án – XML Report Center

## Các lỗi đã phát hiện và sửa

1. **Sai khóa loại báo cáo** trong `Services/XmlReportService.cs`: Dictionary dùng `bookings`/`shifts` nhưng `ReportDefinition.Key` lại là `booking`/`shift`. `AvailableReports` lấy Key bên trong definition làm giá trị dropdown, khiến backend không tìm thấy key khi tạo báo cáo. Đã đồng bộ thành `bookings` và `shifts`.
2. **XSD báo cáo không hợp lệ** trong `Xml/Reports/Report.xsd`: hai thuộc tính `type` và `generatedAt` nằm ngoài `xs:complexType`. XML parser vẫn đọc được file, nhưng schema compiler không thể nạp schema; bước validate XML sẽ thất bại với mọi báo cáo. Đã chuyển hai thuộc tính vào bên trong `xs:complexType`.
3. Bổ sung `BatDau` vào danh sách cột ngày ưu tiên cho báo cáo đặt sân và ca làm việc để tương thích với tên cột đã được sử dụng trong dự án. Cần đối chiếu với schema SQL Server thực tế.

## Kiểm tra đã thực hiện

- Bốn file XSD/XSLT đều well-formed XML.
- `Report.xsd` được biên dịch thành công bằng XML Schema validator.
- Một tài liệu Report mẫu vượt qua kiểm tra XSD.
- `ReportTemplate.xslt` chuyển tài liệu mẫu thành HTML thành công.
- Đã kiểm tra tính nhất quán của bốn report key: `bookings`, `revenue`, `inventory`, `shifts`.

## Giới hạn kiểm thử

- Môi trường rà soát không có .NET SDK nên không thể chạy `dotnet build` hoặc kiểm tra Razor compilation.
- ZIP không chứa file SQL schema của SQL Server; do đó chưa thể xác nhận chắc chắn các bảng `dbo.DatSan`, `dbo.HoaDon`, `dbo.BienDongKho`, `dbo.PhienCa` và tên cột ngày có tồn tại đúng như cấu hình trên database máy chạy ứng dụng.
- Không có quyền kết nối tới SQL Server trên máy người dùng; chưa thể chạy thử truy vấn thật hoặc xác nhận xuất báo cáo trên dữ liệu thật.

## Việc cần làm sau khi giải nén

1. Mở `appsettings.json`, thay `YOUR_SQL_SERVER_PASSWORD` bằng mật khẩu SQL Server trên máy của bạn.
2. Kiểm tra tên bảng và cột ngày trong SQL Server. Đặc biệt đối chiếu `BatDau`, `NgayLap`, `NgayPhatSinh` và `BatDau` của các bảng tương ứng.
3. Mở project bằng Visual Studio có .NET 10 SDK, Restore NuGet, Build rồi chạy thử cả bốn loại báo cáo.

## Lưu ý bảo mật

Bản ZIP bàn giao đã thay mật khẩu SQL Server bằng placeholder. Không commit mật khẩu thật vào Git. Nếu mật khẩu từng được chia sẻ công khai, hãy đổi mật khẩu đó.
