using System.Data;
using System.Globalization;
using System.Xml;
using System.Xml.Linq;
using System.Xml.Xsl;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Options;
using QuanLySanBong.Models.Reports;

namespace QuanLySanBong.Services;

public sealed class XmlReportService(IOptions<DatabaseOptions> options, IWebHostEnvironment environment)
{
    private readonly string _connectionString = options.Value.SqlServer;
    private readonly string _xsltPath = Path.Combine(environment.ContentRootPath, "Xml", "Reports", "ReportTemplate.xslt");
    private readonly string _schemaPath = Path.Combine(environment.ContentRootPath, "Xml", "Reports", "Report.xsd");
    private const int MaxRows = 500;

    private static readonly IReadOnlyDictionary<string, ReportDefinition> Reports =
        new Dictionary<string, ReportDefinition>(StringComparer.OrdinalIgnoreCase)
        {
            ["bookings"] = new("bookings", "Báo cáo đặt sân", "DatSan",
                ["BatDau", "NgayDat", "ThoiGianBatDau", "GioBatDau", "StartAt", "CreatedAt", "NgayTao"]),
            ["revenue"] = new("revenue", "Báo cáo doanh thu", "HoaDon",
                ["NgayLap", "NgayTao", "CreatedAt", "NgayThanhToan", "ThoiGianThanhToan"]),
            ["inventory"] = new("inventory", "Báo cáo kho", "BienDongKho",
                ["NgayPhatSinh", "NgayTao", "CreatedAt", "ThoiGian", "NgayNhap"]),
            ["shifts"] = new("shifts", "Báo cáo ca làm việc", "PhienCa",
                ["BatDau", "NgayBatDau", "ThoiGianBatDau", "GioBatDau", "CreatedAt", "NgayTao"])
        };

    public IReadOnlyList<ReportOption> AvailableReports => Reports.Values
        .Select(x => new ReportOption(x.Key, x.Title, x.Table))
        .ToList();

    public async Task<GeneratedXmlReport> GenerateAsync(string reportKey, DateTime? from, DateTime? to, CancellationToken cancellationToken = default)
    {
        if (!Reports.TryGetValue(reportKey, out var definition))
            throw new ArgumentException("Loại báo cáo không được hỗ trợ.");

        if (from.HasValue && to.HasValue && from.Value.Date > to.Value.Date)
            throw new ArgumentException("Ngày bắt đầu không được lớn hơn ngày kết thúc.");

        await using var connection = new SqlConnection(_connectionString);
        await connection.OpenAsync(cancellationToken);

        var columns = new List<(string Name, string DataType)>();
        await using (var schemaCommand = new SqlCommand(
            "SELECT COLUMN_NAME, DATA_TYPE FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA='dbo' AND TABLE_NAME=@table ORDER BY ORDINAL_POSITION", connection))
        {
            schemaCommand.Parameters.AddWithValue("@table", definition.Table);
            await using var schemaReader = await schemaCommand.ExecuteReaderAsync(cancellationToken);
            while (await schemaReader.ReadAsync(cancellationToken))
                columns.Add((schemaReader.GetString(0), schemaReader.GetString(1)));
        }

        if (columns.Count == 0)
            throw new InvalidOperationException($"Không tìm thấy bảng dbo.{definition.Table} trong database hiện tại.");

        var dateColumn = definition.DateCandidates
            .Select(candidate => columns.FirstOrDefault(c => c.Name.Equals(candidate, StringComparison.OrdinalIgnoreCase)))
            .FirstOrDefault(c => !string.IsNullOrWhiteSpace(c.Name));

        var query = $"SELECT TOP ({MaxRows}) * FROM dbo.{QuoteIdentifier(definition.Table)}";
        if (!string.IsNullOrWhiteSpace(dateColumn.Name) && (from.HasValue || to.HasValue))
        {
            query += $" WHERE TRY_CONVERT(datetime2, {QuoteIdentifier(dateColumn.Name)}) >= @fromDate AND TRY_CONVERT(datetime2, {QuoteIdentifier(dateColumn.Name)}) < @toDate";
        }
        if (!string.IsNullOrWhiteSpace(dateColumn.Name))
            query += $" ORDER BY {QuoteIdentifier(dateColumn.Name)} DESC";

        var records = new List<Dictionary<string, string>>();
        await using (var command = new SqlCommand(query, connection))
        {
            if (!string.IsNullOrWhiteSpace(dateColumn.Name) && (from.HasValue || to.HasValue))
            {
                command.Parameters.Add("@fromDate", SqlDbType.DateTime2).Value = from?.Date ?? new DateTime(1900, 1, 1);
                command.Parameters.Add("@toDate", SqlDbType.DateTime2).Value = to?.Date.AddDays(1) ?? new DateTime(9999, 12, 31);
            }

            await using var reader = await command.ExecuteReaderAsync(cancellationToken);
            while (await reader.ReadAsync(cancellationToken))
            {
                var record = new Dictionary<string, string>();
                for (var i = 0; i < reader.FieldCount; i++)
                    record[reader.GetName(i)] = reader.IsDBNull(i)
                        ? string.Empty
                        : Convert.ToString(reader.GetValue(i), CultureInfo.InvariantCulture) ?? string.Empty;
                records.Add(record);
            }
        }

        var report = new GeneratedXmlReport
        {
            Key = reportKey,
            Title = definition.Title,
            TableName = definition.Table,
            FromDate = from?.Date,
            ToDate = to?.Date,
            GeneratedAt = DateTimeOffset.Now,
            Records = records,
            DateFilterApplied = !string.IsNullOrWhiteSpace(dateColumn.Name),
            DateColumn = dateColumn.Name,
            WasLimited = records.Count == MaxRows
        };
        report.Xml = BuildXml(report);
        ValidateXml(report.Xml);
        report.Html = Transform(report.Xml);
        return report;
    }

    private static XDocument BuildXml(GeneratedXmlReport report)
    {
        var root = new XElement("Report",
            new XAttribute("type", report.Key),
            new XAttribute("generatedAt", report.GeneratedAt.ToString("O")),
            new XElement("ReportInfo",
                new XElement("Title", report.Title),
                new XElement("SourceDatabase", "FootballFieldManagementDB"),
                new XElement("SourceTable", $"dbo.{report.TableName}"),
                new XElement("FromDate", report.FromDate?.ToString("yyyy-MM-dd") ?? string.Empty),
                new XElement("ToDate", report.ToDate?.ToString("yyyy-MM-dd") ?? string.Empty),
                new XElement("RecordCount", report.Records.Count),
                new XElement("DateFilterApplied", report.DateFilterApplied),
                new XElement("DateColumn", report.DateColumn ?? string.Empty),
                new XElement("RowLimit", MaxRows),
                new XElement("WasLimited", report.WasLimited)),
            new XElement("Records",
                report.Records.Select((record, index) =>
                    new XElement("Record",
                        new XAttribute("number", index + 1),
                        record.Select(field => new XElement("Field",
                            new XAttribute("name", field.Key),
                            new XElement("Value", field.Value)))))));
        return new XDocument(new XDeclaration("1.0", "utf-8", "yes"), root);
    }


    private void ValidateXml(XDocument document)
    {
        var schemas = new System.Xml.Schema.XmlSchemaSet();
        schemas.Add(null, _schemaPath);

        var errors = new List<string>();

        var settings = new XmlReaderSettings
        {
            ValidationType = ValidationType.Schema,
            Schemas = schemas,
            DtdProcessing = DtdProcessing.Prohibit
        };

        settings.ValidationEventHandler += (_, args) =>
        {
            errors.Add(args.Message);
        };

        using var documentReader = document.CreateReader();
        using var validatingReader = XmlReader.Create(documentReader, settings);

        while (validatingReader.Read())
        {
        }

        if (errors.Count > 0)
        {
            throw new InvalidOperationException(
                "XML báo cáo không hợp lệ: " + string.Join("; ", errors)
            );
        }
    }


    private string Transform(XDocument document)
    {
        var transformer = new XslCompiledTransform();
        transformer.Load(_xsltPath);
        using var input = document.CreateReader();
        using var output = new StringWriter(CultureInfo.InvariantCulture);
        transformer.Transform(input, null, output);
        return output.ToString();
    }

    private static string QuoteIdentifier(string value) => "[" + value.Replace("]", "]]") + "]";

    private sealed record ReportDefinition(string Key, string Title, string Table, string[] DateCandidates);
}
