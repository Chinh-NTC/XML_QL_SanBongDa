using System.Xml;
using System.Xml.Linq;
using System.Xml.Schema;
using System.Xml.Xsl;

namespace QuanLySanBong.Services;

public sealed class XmlWorkspaceService(IWebHostEnvironment environment)
{
    private readonly string _schemaPath = Path.Combine(environment.ContentRootPath, "Xml", "FootballFieldSync.xsd");
    private readonly string _xsltPath = Path.Combine(environment.ContentRootPath, "Xml", "FootballFieldSync.xslt");

    public async Task<(XDocument? Document, List<string> Errors)> ValidateAsync(Stream stream)
    {
        var errors = new List<string>();
        var schemas = new XmlSchemaSet();
        schemas.Add(null, _schemaPath);
        var document = await XDocument.LoadAsync(stream, LoadOptions.SetLineInfo, CancellationToken.None);
        document.Validate(schemas, (_, e) => errors.Add(e.Message), true);
        return (document, errors);
    }

    public string Transform(XDocument document)
    {
        var transformer = new XslCompiledTransform();
        transformer.Load(_xsltPath);
        using var input = document.CreateReader();
        using var output = new StringWriter();
        transformer.Transform(input, null, output);
        return output.ToString();
    }

    public static string ToXml(XDocument document) =>
        document.ToString(SaveOptions.DisableFormatting);
}
