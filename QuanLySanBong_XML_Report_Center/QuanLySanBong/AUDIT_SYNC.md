# Kiểm tra chức năng đồng bộ MySQL → XML → SQL Server

## Thành phần bổ sung
- `Services/Sync/MySqlToSqlServerSyncService.cs`: triển khai Extract, Transform, Validate, Stage, Business Validation, Upsert, Commit & Log, Reconcile.
- `Controllers/XmlSyncController.cs`: trang chạy đồng bộ và tải XML batch.
- `Models/Sync/SyncResultViewModel.cs`: kết quả từng batch.
- `Views/XmlSync/Index.cshtml`: giao diện chạy đồng bộ, hiển thị 8 bước, số liệu và lỗi.
- `Xml/FootballFieldSync.xsd`: bổ sung phần tử `Active` tùy chọn cho Pitch.

## Mapping hiện thực
| MySQL | SQL Server |
|---|---|
| `source_customer` | `dbo.KhachHang` |
| `source_pitch` | `dbo.SanBong` + `dbo.LoaiSan` |
| `source_booking` | `dbo.DatSan` |

- Loại sân: `FIVE_A_SIDE` → `FIVE`; `SEVEN_A_SIDE` → `SEVEN`.
- Trạng thái đặt: `REQUESTED` → `PendingDeposit`; `CONFIRMED` → `Confirmed`; `COMPLETED` → `Completed`; `CANCELLED` → `Cancelled`; `NO_SHOW` → `NoShow`; trạng thái khác → `PendingReview`.
- Booking được nhập với `NguonDat='External'`, `TienThueSnapshot=0`, `TyLeDatCocSnapshot=30` do schema MySQL hiện tại không có giá thuê/tỷ lệ snapshot. Cần bổ sung nghiệp vụ giá nếu muốn dữ liệu booking đầy đủ về tài chính.
- `source_booking_line` hiện chưa thuộc hợp đồng XML hiện tại nên chưa được đồng bộ.
- `source_sync_outbox` chỉ được đánh dấu exported sau khi SQL Server commit; việc cập nhật outbox lỗi không đảo ngược giao dịch đã commit.

## Điều kiện database đích
SQL Server phải được tạo từ schema có các bảng: `IntegrationSourceSystem`, `IntegrationBatch`, `IntegrationEntityMap`, `IntegrationRecordLog`, `IntegrationError`, `StagingCustomer`, `StagingPitch`, `StagingBooking`, `KhachHang`, `LoaiSan`, `SanBong`, `DatSan`.
Bảng `LoaiSan` phải có mã `FIVE` và `SEVEN`.

## Chống trùng và kiểm tra nghiệp vụ
- `IntegrationEntityMap` ánh xạ `externalId` từ nguồn sang ID nội bộ.
- Nếu chưa có mapping, service thử tìm theo mã nghiệp vụ hiện có trước khi insert.
- Booking cần có mapping khách hàng và sân; thời gian kết thúc phải sau thời gian bắt đầu.
- Booking đang hiệu lực bị từ chối nếu trùng khung giờ với lượt đặt hiện có trên cùng sân.
- Toàn bộ thao tác SQL Server của một batch nằm trong transaction. Dữ liệu MySQL không bị xóa.

## Kiểm thử đã thực hiện trong môi trường đóng gói
- Kiểm tra XML Schema `FootballFieldSync.xsd` bằng một batch mẫu có Customer, Pitch (kèm Active) và Booking: hợp lệ.
- Đã rà soát mapping với DDL SQL Server và MySQL có trong bộ dự án.
- Chưa thể build/chạy end-to-end vì môi trường đóng gói không có .NET SDK và không có kết nối tới SQL Server/MySQL của máy người dùng. Cần chạy Rebuild và kiểm thử thực tế trong Visual Studio trước khi nghiệm thu.
