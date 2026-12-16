using System.Data;
using System.Globalization;
using System.Xml;
using System.Xml.Linq;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Options;
using MySqlConnector;
using QuanLySanBong.Models.Sync;

namespace QuanLySanBong.Services.Sync;

/// <summary>Đồng bộ một chiều MySQL → XML → SQL Server theo hợp đồng FootballFieldSync.</summary>
public sealed class MySqlToSqlServerSyncService(
    IOptions<DatabaseOptions> options,
    IWebHostEnvironment environment,
    ILogger<MySqlToSqlServerSyncService> logger)
{
    private const string SourceCode = "MYSQL_BOOKING";
    private const string SchemaVersion = "1.0";
    private readonly string _mysqlConnection = options.Value.MySql;
    private readonly string _sqlConnection = options.Value.SqlServer;
    private readonly string _xsdPath = Path.Combine(environment.ContentRootPath, "Xml", "FootballFieldSync.xsd");
    private readonly string _outputDirectory = Path.Combine(environment.ContentRootPath, "App_Data", "Sync");

    public string? GetXmlPath(string fileName)
    {
        if (string.IsNullOrWhiteSpace(fileName) || Path.GetFileName(fileName) != fileName) return null;
        var path = Path.Combine(_outputDirectory, fileName);
        return File.Exists(path) ? path : null;
    }

    public async Task<SyncResultViewModel> SynchronizeAsync(CancellationToken cancellationToken = default)
    {
        var result = new SyncResultViewModel { BatchId = $"MYSQL-{DateTime.UtcNow:yyyyMMddHHmmss}-{Guid.NewGuid():N}"[..38] };
        Directory.CreateDirectory(_outputDirectory);

        try
        {
            // 1. Extract: đọc dữ liệu nguồn MySQL.
            var source = await ExtractAsync(cancellationToken);
            result.CustomersRead = source.Customers.Count;
            result.PitchesRead = source.Pitches.Count;
            result.BookingsRead = source.Bookings.Count;
            result.Steps.Add($"1. Extract: đọc {source.Customers.Count} khách hàng, {source.Pitches.Count} sân và {source.Bookings.Count} lượt đặt từ MySQL.");

            // 2. Transform: ánh xạ dữ liệu sang hợp đồng XML trung gian.
            var document = Transform(source, result.BatchId);
            var xmlPath = Path.Combine(_outputDirectory, $"{result.BatchId}.xml");
            await File.WriteAllTextAsync(xmlPath, document.ToString(), new System.Text.UTF8Encoding(true), cancellationToken);
            result.XmlFileName = Path.GetFileName(xmlPath);
            result.XmlPreview = document.ToString();
            result.Steps.Add("2. Transform: ánh xạ dữ liệu nguồn sang cấu trúc SyncBatch XML.");

            // 3. Validate: kiểm tra well-formed và XSD.
            ValidateXml(document);
            result.Steps.Add("3. Validate: XML hợp lệ và đáp ứng FootballFieldSync.xsd.");

            // 4–8. Stage, business validation, upsert, log và đối soát tại SQL Server.
            await LoadIntoSqlServerAsync(document, result, cancellationToken);
            result.Status = result.Rejected == 0 ? "Completed" : "CompletedWithErrors";
            result.Message = result.Rejected == 0
                ? "Đồng bộ hoàn tất. Dữ liệu đã được nạp và đối soát tại SQL Server."
                : "Đồng bộ hoàn tất một phần. Một số bản ghi bị từ chối; xem chi tiết lỗi bên dưới.";
            result.Steps.Add($"8. Reconcile: tổng {result.CustomersRead + result.PitchesRead + result.BookingsRead} bản ghi nguồn; Inserted {result.Inserted}, Updated {result.Updated}, Skipped {result.Skipped}, Rejected {result.Rejected}.");
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "MySQL to SQL Server synchronization failed. Batch {BatchId}", result.BatchId);
            result.Status = "Failed";
            result.Message = "Đồng bộ thất bại. Không xác nhận dữ liệu đã được ghi thành công.";
            result.Errors.Add(ex.Message);
            result.Inserted = 0; result.Updated = 0; result.Skipped = 0; result.Rejected = 0;
        }

        return result;
    }

    private async Task<SourceData> ExtractAsync(CancellationToken cancellationToken)
    {
        await using var connection = new MySqlConnection(_mysqlConnection);
        await connection.OpenAsync(cancellationToken);
        var data = new SourceData();

        const string customerSql = "SELECT external_id, full_name, phone, email FROM source_customer ORDER BY customer_id";
        await using (var command = new MySqlCommand(customerSql, connection))
        await using (var reader = await command.ExecuteReaderAsync(cancellationToken))
        {
            while (await reader.ReadAsync(cancellationToken))
                data.Customers.Add(new CustomerRow(reader.GetString(reader.GetOrdinal("external_id")), reader.GetString(reader.GetOrdinal("full_name")), NullableString(reader, "phone"), NullableString(reader, "email")));
        }

        const string pitchSql = "SELECT external_id, pitch_code, pitch_name, pitch_type, active FROM source_pitch ORDER BY pitch_id";
        await using (var command = new MySqlCommand(pitchSql, connection))
        await using (var reader = await command.ExecuteReaderAsync(cancellationToken))
        {
            while (await reader.ReadAsync(cancellationToken))
                data.Pitches.Add(new PitchRow(reader.GetString(reader.GetOrdinal("external_id")), reader.GetString(reader.GetOrdinal("pitch_code")), reader.GetString(reader.GetOrdinal("pitch_name")), reader.GetString(reader.GetOrdinal("pitch_type")), reader.GetBoolean(reader.GetOrdinal("active"))));
        }

        const string bookingSql = """
            SELECT b.external_id, c.external_id AS customer_external_id, p.external_id AS pitch_external_id,
                   b.start_at, b.end_at, b.status
            FROM source_booking b
            INNER JOIN source_customer c ON c.customer_id=b.customer_id
            INNER JOIN source_pitch p ON p.pitch_id=b.pitch_id
            ORDER BY b.booking_id
            """;
        await using (var command = new MySqlCommand(bookingSql, connection))
        await using (var reader = await command.ExecuteReaderAsync(cancellationToken))
        {
            while (await reader.ReadAsync(cancellationToken))
                data.Bookings.Add(new BookingRow(reader.GetString(reader.GetOrdinal("external_id")), reader.GetString(reader.GetOrdinal("customer_external_id")), reader.GetString(reader.GetOrdinal("pitch_external_id")), reader.GetDateTime(reader.GetOrdinal("start_at")), reader.GetDateTime(reader.GetOrdinal("end_at")), reader.GetString(reader.GetOrdinal("status"))));
        }
        return data;
    }

    private static string? NullableString(MySqlDataReader reader, string name) => reader.IsDBNull(reader.GetOrdinal(name)) ? null : reader.GetString(reader.GetOrdinal(name));

    private static XDocument Transform(SourceData data, string batchId) => new(
        new XDeclaration("1.0", "utf-8", "yes"),
        new XElement("SyncBatch",
            new XAttribute("batchId", batchId),
            new XAttribute("sourceSystem", "FootballFieldSourceDB"),
            new XAttribute("createdAt", DateTimeOffset.UtcNow.ToString("O", CultureInfo.InvariantCulture)),
            new XElement("Customers", data.Customers.Select(x =>
                new XElement("Customer", new XAttribute("externalId", x.ExternalId),
                    new XElement("FullName", x.FullName),
                    x.Phone is null ? null : new XElement("Phone", x.Phone),
                    x.Email is null ? null : new XElement("Email", x.Email)))),
            new XElement("Pitches", data.Pitches.Select(x =>
                new XElement("Pitch", new XAttribute("externalId", x.ExternalId),
                    new XElement("Code", x.Code), new XElement("Name", x.Name),
                    new XElement("Type", x.Type), new XElement("Active", x.Active)))),
            new XElement("Bookings", data.Bookings.Select(x =>
                new XElement("Booking", new XAttribute("externalId", x.ExternalId),
                    new XAttribute("customerExternalId", x.CustomerExternalId),
                    new XAttribute("pitchExternalId", x.PitchExternalId),
                    new XElement("StartAt", x.StartAt.ToString("yyyy-MM-ddTHH:mm:ss.fff", CultureInfo.InvariantCulture)),
                    new XElement("EndAt", x.EndAt.ToString("yyyy-MM-ddTHH:mm:ss.fff", CultureInfo.InvariantCulture)),
                    new XElement("Status", x.Status))))));

    private void ValidateXml(XDocument document)
    {
        var schemas = new System.Xml.Schema.XmlSchemaSet();
        schemas.Add(null, _xsdPath);
        var errors = new List<string>();
        var settings = new XmlReaderSettings { ValidationType = ValidationType.Schema, Schemas = schemas, DtdProcessing = DtdProcessing.Prohibit };
        settings.ValidationEventHandler += (_, e) => errors.Add(e.Message);
        using var source = document.CreateReader();
        using var validating = XmlReader.Create(source, settings);
        while (validating.Read()) { }
        if (errors.Count > 0) throw new InvalidOperationException("XML không hợp lệ theo XSD: " + string.Join("; ", errors));
    }

    private async Task LoadIntoSqlServerAsync(XDocument xml, SyncResultViewModel result, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_sqlConnection);
        await connection.OpenAsync(cancellationToken);
        await using var transaction = (SqlTransaction)await connection.BeginTransactionAsync(IsolationLevel.ReadCommitted, cancellationToken);
        try
        {
            var sourceId = await EnsureSourceSystemAsync(connection, transaction, cancellationToken);
            var batchPk = await CreateBatchAsync(connection, transaction, sourceId, result.BatchId, cancellationToken);
            var customers = xml.Root!.Element("Customers")!.Elements("Customer").ToList();
            var pitches = xml.Root.Element("Pitches")!.Elements("Pitch").ToList();
            var bookings = xml.Root.Element("Bookings")!.Elements("Booking").ToList();

            // 4. Stage: nạp XML vào các bảng staging.
            foreach (var item in customers)
                await ExecuteAsync(connection, transaction, "INSERT dbo.StagingCustomer(IntegrationBatchId,ExternalId,HoTen,SoDienThoai,Email) VALUES(@batch,@id,@name,@phone,@email)", cancellationToken,
                    ("@batch", batchPk), ("@id", Attr(item, "externalId")), ("@name", Value(item, "FullName")), ("@phone", (object?)OptionalValue(item, "Phone") ?? DBNull.Value), ("@email", (object?)OptionalValue(item, "Email") ?? DBNull.Value));
            foreach (var item in pitches)
                await ExecuteAsync(connection, transaction, "INSERT dbo.StagingPitch(IntegrationBatchId,ExternalId,MaSan,TenSan,MaLoaiSan,DangHoatDong) VALUES(@batch,@id,@code,@name,@type,@active)", cancellationToken,
                    ("@batch", batchPk), ("@id", Attr(item, "externalId")), ("@code", Value(item, "Code")), ("@name", Value(item, "Name")), ("@type", MapPitchType(Value(item, "Type"))), ("@active", Value(item, "Active").Equals("true", StringComparison.OrdinalIgnoreCase)));
            foreach (var item in bookings)
                await ExecuteAsync(connection, transaction, "INSERT dbo.StagingBooking(IntegrationBatchId,ExternalId,CustomerExternalId,PitchExternalId,BatDau,KetThuc,SourceStatus) VALUES(@batch,@id,@customer,@pitch,@start,@end,@status)", cancellationToken,
                    ("@batch", batchPk), ("@id", Attr(item, "externalId")), ("@customer", Attr(item, "customerExternalId")), ("@pitch", Attr(item, "pitchExternalId")), ("@start", ToDateTimeOffset(Value(item, "StartAt"))), ("@end", ToDateTimeOffset(Value(item, "EndAt"))), ("@status", Value(item, "Status")));
            await ExecuteAsync(connection, transaction, "UPDATE dbo.IntegrationBatch SET TrangThai='Validated', TongBanGhi=@total WHERE IntegrationBatchId=@id", cancellationToken,
                ("@total", customers.Count + pitches.Count + bookings.Count), ("@id", batchPk));
            result.Steps.Add($"4. Stage: nạp {customers.Count + pitches.Count + bookings.Count} bản ghi vào các bảng staging SQL Server.");

            // 5. Business validation + 6. Upsert theo thứ tự phụ thuộc Customer → Pitch → Booking.
            await ExecuteAsync(connection, transaction, "UPDATE dbo.IntegrationBatch SET TrangThai='Processing' WHERE IntegrationBatchId=@id", cancellationToken, ("@id", batchPk));
            foreach (var item in customers)
                await ProcessCustomerAsync(connection, transaction, sourceId, batchPk, item, result, cancellationToken);
            foreach (var item in pitches)
                await ProcessPitchAsync(connection, transaction, sourceId, batchPk, item, result, cancellationToken);
            foreach (var item in bookings)
                await ProcessBookingAsync(connection, transaction, sourceId, batchPk, item, result, cancellationToken);

            // 7. Commit & log + cập nhật trạng thái batch.
            var finalStatus = result.Rejected == 0 ? "Completed" : "CompletedWithErrors";
            await ExecuteAsync(connection, transaction, "UPDATE dbo.IntegrationBatch SET TrangThai=@status, KetThuc=SYSUTCDATETIME(), ThanhCong=@success, TuChoi=@rejected WHERE IntegrationBatchId=@id", cancellationToken,
                ("@status", finalStatus), ("@success", result.Inserted + result.Updated + result.Skipped), ("@rejected", result.Rejected), ("@id", batchPk));
            await transaction.CommitAsync(cancellationToken);
            result.Steps.Add("5. Business validation: kiểm tra định danh, tham chiếu khách hàng/sân và dữ liệu nghiệp vụ.");
            result.Steps.Add("6. Upsert: thêm mới hoặc cập nhật theo IntegrationEntityMap, tránh nhập trùng.");
            result.Steps.Add("7. Commit & Log: ghi IntegrationBatch, IntegrationRecordLog và trạng thái xử lý.");

            // Đánh dấu các event outbox đã được xuất sau khi SQL Server commit thành công.
            try
            {
                await MarkOutboxExportedAsync(cancellationToken);
            }
            catch (Exception outboxException)
            {
                logger.LogWarning(outboxException, "SQL Server committed but MySQL outbox could not be marked exported. Batch {BatchId}", result.BatchId);
                result.Errors.Add("Dữ liệu SQL Server đã commit, nhưng không cập nhật được trạng thái exported_at trong MySQL: " + outboxException.Message);
            }
        }
        catch
        {
            await transaction.RollbackAsync(cancellationToken);
            throw;
        }
    }

    private static async Task<long> EnsureSourceSystemAsync(SqlConnection c, SqlTransaction t, CancellationToken ct)
    {
        await ExecuteAsync(c, t, "IF NOT EXISTS(SELECT 1 FROM dbo.IntegrationSourceSystem WHERE SourceSystemCode=@code) INSERT dbo.IntegrationSourceSystem(SourceSystemCode,TenHeThong) VALUES(@code,@name)", ct,
            ("@code", SourceCode), ("@name", "FootballFieldSourceDB"));
        return await ScalarLongAsync(c, t, "SELECT IntegrationSourceSystemId FROM dbo.IntegrationSourceSystem WHERE SourceSystemCode=@code", ct, ("@code", SourceCode));
    }

    private static async Task<long> CreateBatchAsync(SqlConnection c, SqlTransaction t, long sourceId, string batchId, CancellationToken ct)
    {
        await ExecuteAsync(c, t, "INSERT dbo.IntegrationBatch(BatchId,IntegrationSourceSystemId,SchemaVersion,TrangThai) VALUES(@batch,@source,@version,'Received')", ct,
            ("@batch", batchId), ("@source", sourceId), ("@version", SchemaVersion));
        return await ScalarLongAsync(c, t, "SELECT IntegrationBatchId FROM dbo.IntegrationBatch WHERE BatchId=@batch", ct, ("@batch", batchId));
    }

    private static async Task ProcessCustomerAsync(SqlConnection c, SqlTransaction t, long sourceId, long batchId, XElement item, SyncResultViewModel result, CancellationToken ct)
    {
        var externalId = Attr(item, "externalId");
        var name = Value(item, "FullName");
        var phone = OptionalValue(item, "Phone");
        var email = OptionalValue(item, "Email");
        if (string.IsNullOrWhiteSpace(externalId) || externalId.Length > 30 || string.IsNullOrWhiteSpace(name) || name.Length > 150 || (phone?.Length ?? 0) > 20 || (email?.Length ?? 0) > 254)
        { await LogAsync(c, t, batchId, "Customer", externalId, "Rejected", "Mã khách hàng (tối đa 30), họ tên (150), số điện thoại (20) hoặc email (254) không hợp lệ.", result, ct); return; }

        var mapped = await FindMapAsync(c, t, sourceId, "Customer", externalId, ct);
        long id;
        string outcome;
        if (mapped.HasValue)
        {
            id = mapped.Value;
            await ExecuteAsync(c, t, "UPDATE dbo.KhachHang SET HoTen=@name,SoDienThoai=@phone,Email=@email WHERE KhachHangId=@id", ct,
                ("@name", name), ("@phone", (object?)OptionalValue(item, "Phone") ?? DBNull.Value), ("@email", (object?)OptionalValue(item, "Email") ?? DBNull.Value), ("@id", id));
            outcome = "Updated";
        }
        else
        {
            id = await ScalarLongAsync(c, t, "SELECT KhachHangId FROM dbo.KhachHang WHERE MaKhachHang=@code", ct, ("@code", externalId));
            if (id > 0)
            {
                await AddMapAsync(c, t, sourceId, "Customer", externalId, id, ct);
                outcome = "Skipped";
            }
            else
            {
                id = await InsertIdentityAsync(c, t, "INSERT dbo.KhachHang(MaKhachHang,HoTen,SoDienThoai,Email) VALUES(@code,@name,@phone,@email); SELECT CAST(SCOPE_IDENTITY() AS BIGINT);", ct,
                    ("@code", externalId), ("@name", name), ("@phone", (object?)OptionalValue(item, "Phone") ?? DBNull.Value), ("@email", (object?)OptionalValue(item, "Email") ?? DBNull.Value));
                await AddMapAsync(c, t, sourceId, "Customer", externalId, id, ct);
                outcome = "Inserted";
            }
        }
        await LogAsync(c, t, batchId, "Customer", externalId, outcome, null, result, ct);
    }

    private static async Task ProcessPitchAsync(SqlConnection c, SqlTransaction t, long sourceId, long batchId, XElement item, SyncResultViewModel result, CancellationToken ct)
    {
        var externalId = Attr(item, "externalId");
        var code = Value(item, "Code");
        var name = Value(item, "Name");
        var type = MapPitchType(Value(item, "Type"));
        if (string.IsNullOrWhiteSpace(externalId) || externalId.Length > 80 || string.IsNullOrWhiteSpace(code) || code.Length > 30 || string.IsNullOrWhiteSpace(name) || name.Length > 120 || type is not ("FIVE" or "SEVEN"))
        { await LogAsync(c, t, batchId, "Pitch", externalId, "Rejected", "Mã sân, tên sân hoặc loại sân không hợp lệ.", result, ct); return; }

        var typeId = await ScalarLongAsync(c, t, "SELECT LoaiSanId FROM dbo.LoaiSan WHERE MaLoaiSan=@type", ct, ("@type", type));
        if (typeId == 0)
        { await LogAsync(c, t, batchId, "Pitch", externalId, "Rejected", $"Chưa cấu hình loại sân {type} trong dbo.LoaiSan.", result, ct); return; }

        var mapped = await FindMapAsync(c, t, sourceId, "Pitch", externalId, ct);
        long id;
        string outcome;
        var active = Value(item, "Active").Equals("true", StringComparison.OrdinalIgnoreCase);
        if (mapped.HasValue)
        {
            id = mapped.Value;
            await ExecuteAsync(c, t, "UPDATE dbo.SanBong SET MaSan=@code,TenSan=@name,LoaiSanId=@type,TrangThai=@status,LaSanNguon=1 WHERE SanBongId=@id", ct,
                ("@code", code), ("@name", name), ("@type", typeId), ("@status", active ? "Active" : "Inactive"), ("@id", id));
            outcome = "Updated";
        }
        else
        {
            id = await ScalarLongAsync(c, t, "SELECT SanBongId FROM dbo.SanBong WHERE MaSan=@code", ct, ("@code", code));
            if (id > 0)
            {
                await AddMapAsync(c, t, sourceId, "Pitch", externalId, id, ct);
                outcome = "Skipped";
            }
            else
            {
                id = await InsertIdentityAsync(c, t, "INSERT dbo.SanBong(MaSan,TenSan,LoaiSanId,TrangThai,LaSanNguon) VALUES(@code,@name,@type,@status,1); SELECT CAST(SCOPE_IDENTITY() AS BIGINT);", ct,
                    ("@code", code), ("@name", name), ("@type", typeId), ("@status", active ? "Active" : "Inactive"));
                await AddMapAsync(c, t, sourceId, "Pitch", externalId, id, ct);
                outcome = "Inserted";
            }
        }
        await LogAsync(c, t, batchId, "Pitch", externalId, outcome, null, result, ct);
    }

    private static async Task ProcessBookingAsync(SqlConnection c, SqlTransaction t, long sourceId, long batchId, XElement item, SyncResultViewModel result, CancellationToken ct)
    {
        var externalId = Attr(item, "externalId");
        if (string.IsNullOrWhiteSpace(externalId) || externalId.Length > 40)
        { await RejectBookingAsync(c, t, batchId, externalId, "Mã đặt sân không hợp lệ hoặc vượt quá 40 ký tự.", result, ct); return; }

        var customerId = await FindMapAsync(c, t, sourceId, "Customer", Attr(item, "customerExternalId"), ct);
        var pitchId = await FindMapAsync(c, t, sourceId, "Pitch", Attr(item, "pitchExternalId"), ct);
        if (!customerId.HasValue || !pitchId.HasValue)
        { await RejectBookingAsync(c, t, batchId, externalId, "Không tìm thấy khách hàng hoặc sân tương ứng trong IntegrationEntityMap.", result, ct); return; }

        var start = ToDateTimeOffset(Value(item, "StartAt"));
        var end = ToDateTimeOffset(Value(item, "EndAt"));
        if (end <= start)
        { await RejectBookingAsync(c, t, batchId, externalId, "Thời điểm kết thúc phải sau thời điểm bắt đầu.", result, ct); return; }

        var status = MapBookingStatus(Value(item, "Status"));
        var conflictCount = await ScalarLongAsync(c, t, """
            SELECT COUNT_BIG(1) FROM dbo.DatSan
            WHERE SanBongId=@pitch AND BatDau<@end AND KetThuc>@start
              AND TrangThai NOT IN ('Cancelled','NoShow')
              AND MaDatSan<>@code
            """, ct, ("@pitch", pitchId.Value), ("@start", start), ("@end", end), ("@code", externalId));
        if (conflictCount > 0 && (status is "PendingDeposit" or "Confirmed" or "InProgress"))
        { await RejectBookingAsync(c, t, batchId, externalId, "Lịch đặt bị trùng với một lượt đặt sân đang có hiệu lực.", result, ct); return; }

        var mapped = await FindMapAsync(c, t, sourceId, "Booking", externalId, ct);
        long id;
        string outcome;
        if (mapped.HasValue)
        {
            id = mapped.Value;
            await ExecuteAsync(c, t, "UPDATE dbo.DatSan SET KhachHangId=@customer,SanBongId=@pitch,BatDau=@start,KetThuc=@end,TrangThai=@status,NguonDat='External' WHERE DatSanId=@id", ct,
                ("@customer", customerId.Value), ("@pitch", pitchId.Value), ("@start", start), ("@end", end), ("@status", status), ("@id", id));
            outcome = "Updated";
        }
        else
        {
            id = await ScalarLongAsync(c, t, "SELECT DatSanId FROM dbo.DatSan WHERE MaDatSan=@code", ct, ("@code", externalId));
            if (id > 0)
            {
                await AddMapAsync(c, t, sourceId, "Booking", externalId, id, ct);
                outcome = "Skipped";
            }
            else
            {
                id = await InsertIdentityAsync(c, t, "INSERT dbo.DatSan(MaDatSan,KhachHangId,SanBongId,BatDau,KetThuc,TrangThai,NguonDat,TienThueSnapshot,TyLeDatCocSnapshot) VALUES(@code,@customer,@pitch,@start,@end,@status,'External',0,30); SELECT CAST(SCOPE_IDENTITY() AS BIGINT);", ct,
                    ("@code", externalId), ("@customer", customerId.Value), ("@pitch", pitchId.Value), ("@start", start), ("@end", end), ("@status", status));
                await AddMapAsync(c, t, sourceId, "Booking", externalId, id, ct);
                outcome = "Inserted";
            }
        }
        await LogAsync(c, t, batchId, "Booking", externalId, outcome, null, result, ct);
        var stageStatus = outcome == "Rejected" ? "Rejected" : "Imported";
        await ExecuteAsync(c, t, "UPDATE dbo.StagingBooking SET TrangThaiXuLy=@status WHERE IntegrationBatchId=@batch AND ExternalId=@external", ct,
            ("@status", stageStatus), ("@batch", batchId), ("@external", externalId));
    }

    private static async Task RejectBookingAsync(SqlConnection c, SqlTransaction t, long batchId, string externalId, string message, SyncResultViewModel result, CancellationToken ct)
    {
        await LogAsync(c, t, batchId, "Booking", externalId, "Rejected", message, result, ct);
        await ExecuteAsync(c, t, "UPDATE dbo.StagingBooking SET TrangThaiXuLy='Rejected' WHERE IntegrationBatchId=@batch AND ExternalId=@external", ct,
            ("@batch", batchId), ("@external", externalId));
    }

    private static string MapPitchType(string sourceType) => sourceType.ToUpperInvariant() switch
    {
        "FIVE_A_SIDE" or "FIVE" => "FIVE",
        "SEVEN_A_SIDE" or "SEVEN" => "SEVEN",
        _ => "UNKNOWN"
    };

    private static string MapBookingStatus(string sourceStatus) => sourceStatus.ToUpperInvariant() switch
    {
        "REQUESTED" => "PendingDeposit",
        "CONFIRMED" => "Confirmed",
        "IN_PROGRESS" => "InProgress",
        "COMPLETED" => "Completed",
        "CANCELLED" => "Cancelled",
        "NO_SHOW" => "NoShow",
        _ => "PendingReview"
    };

    private static DateTimeOffset ToDateTimeOffset(string value)
    {
        var parsed = DateTime.Parse(value, CultureInfo.InvariantCulture, DateTimeStyles.RoundtripKind);
        if (parsed.Kind == DateTimeKind.Utc) return new DateTimeOffset(parsed);
        var local = DateTime.SpecifyKind(parsed, DateTimeKind.Unspecified);
        return new DateTimeOffset(local, TimeZoneInfo.Local.GetUtcOffset(local));
    }

    private static async Task<long?> FindMapAsync(SqlConnection c, SqlTransaction t, long sourceId, string entity, string externalId, CancellationToken ct)
    {
        var value = await ScalarLongAsync(c, t, "SELECT InternalId FROM dbo.IntegrationEntityMap WHERE IntegrationSourceSystemId=@source AND EntityType=@entity AND ExternalId=@external", ct,
            ("@source", sourceId), ("@entity", entity), ("@external", externalId));
        return value == 0 ? null : value;
    }

    private static Task AddMapAsync(SqlConnection c, SqlTransaction t, long sourceId, string entity, string externalId, long internalId, CancellationToken ct) =>
        ExecuteAsync(c, t, "INSERT INTO dbo.IntegrationEntityMap(IntegrationSourceSystemId,EntityType,ExternalId,InternalId) VALUES(@source,@entity,@external,@internal)", ct,
            ("@source", sourceId), ("@entity", entity), ("@external", externalId), ("@internal", internalId));

    private static async Task LogAsync(SqlConnection c, SqlTransaction t, long batchId, string entity, string externalId, string outcome, string? message, SyncResultViewModel result, CancellationToken ct)
    {
        await ExecuteAsync(c, t, "INSERT dbo.IntegrationRecordLog(IntegrationBatchId,EntityType,ExternalId,KetQua,ThongDiep) VALUES(@batch,@entity,@external,@outcome,@message)", ct,
            ("@batch", batchId), ("@entity", entity), ("@external", externalId), ("@outcome", outcome), ("@message", (object?)message ?? DBNull.Value));
        switch (outcome)
        {
            case "Inserted": result.Inserted++; break;
            case "Updated": result.Updated++; break;
            case "Skipped": result.Skipped++; break;
            case "Rejected": result.Rejected++; result.Errors.Add($"{entity} {externalId}: {message}");
                await ExecuteAsync(c, t, "INSERT dbo.IntegrationError(IntegrationBatchId,ExternalId,MaLoi,ThongDiep) VALUES(@batch,@external,'BUSINESS_VALIDATION',@message)", ct,
                    ("@batch", batchId), ("@external", externalId), ("@message", message ?? "Dữ liệu không hợp lệ."));
                break;
        }
    }

    private async Task MarkOutboxExportedAsync(CancellationToken ct)
    {
        await using var connection = new MySqlConnection(_mysqlConnection);
        await connection.OpenAsync(ct);
        await using var command = new MySqlCommand("UPDATE source_sync_outbox SET exported_at=CURRENT_TIMESTAMP(3) WHERE exported_at IS NULL AND UPPER(entity_type) IN ('CUSTOMER','PITCH','BOOKING')", connection);
        await command.ExecuteNonQueryAsync(ct);
    }

    private static string Attr(XElement element, string name) => (string?)element.Attribute(name) ?? "";
    private static string Value(XElement element, string name) => (string?)element.Element(name) ?? "";
    private static string? OptionalValue(XElement element, string name) => (string?)element.Element(name);

    private static async Task ExecuteAsync(SqlConnection c, SqlTransaction t, string sql, CancellationToken ct, params (string Name, object Value)[] parameters)
    {
        await using var command = new SqlCommand(sql, c, t);
        foreach (var (name, value) in parameters) command.Parameters.AddWithValue(name, value);
        await command.ExecuteNonQueryAsync(ct);
    }

    private static async Task<long> ScalarLongAsync(
    SqlConnection c,
    SqlTransaction t,
    string sql,
    CancellationToken ct,
    params (string Name, object Value)[] parameters)
    {
        await using var command = new SqlCommand(sql, c, t);

        foreach (var (name, parameterValue) in parameters)
            command.Parameters.AddWithValue(name, parameterValue);

        var scalarResult = await command.ExecuteScalarAsync(ct);

        return scalarResult is null or DBNull
            ? 0
            : Convert.ToInt64(scalarResult, CultureInfo.InvariantCulture);
    }
    private static async Task<long> InsertIdentityAsync(SqlConnection c, SqlTransaction t, string sql, CancellationToken ct, params (string Name, object Value)[] parameters)
    {
        await using var command = new SqlCommand(sql, c, t);
        foreach (var (name, value) in parameters) command.Parameters.AddWithValue(name, value);
        return Convert.ToInt64(await command.ExecuteScalarAsync(ct), CultureInfo.InvariantCulture);
    }

    private sealed class SourceData
    {
        public List<CustomerRow> Customers { get; } = [];
        public List<PitchRow> Pitches { get; } = [];
        public List<BookingRow> Bookings { get; } = [];
    }
    private sealed record CustomerRow(string ExternalId, string FullName, string? Phone, string? Email);
    private sealed record PitchRow(string ExternalId, string Code, string Name, string Type, bool Active);
    private sealed record BookingRow(string ExternalId, string CustomerExternalId, string PitchExternalId, DateTime StartAt, DateTime EndAt, string Status);
}
