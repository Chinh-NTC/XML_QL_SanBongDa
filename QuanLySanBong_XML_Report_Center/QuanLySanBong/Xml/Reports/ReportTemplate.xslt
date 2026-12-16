<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html" encoding="UTF-8" omit-xml-declaration="yes"/>
  <xsl:template match="/Report">
    <html lang="vi">
      <head>
        <meta charset="UTF-8"/>
        <style>
          *{box-sizing:border-box}body{margin:0;padding:30px;background:#f5f8f5;color:#26382e;font:13px Arial,sans-serif}
          .sheet{max-width:1100px;margin:auto;background:#fff;border:1px solid #e3ebe4;border-radius:12px;padding:34px}
          .top{display:flex;justify-content:space-between;align-items:flex-start;border-bottom:2px solid #244d37;padding-bottom:20px}
          .brand{font-size:11px;letter-spacing:2px;color:#39704d;font-weight:bold}.title{font-size:25px;margin:10px 0 5px;color:#20392b}
          .sub{color:#7b897f;font-size:11px}.stamp{font-size:10px;color:#68766d;text-align:right}
          .summary{display:flex;gap:12px;margin:22px 0}.metric{flex:1;background:#f3f7f3;border:1px solid #e7eee7;border-radius:8px;padding:13px}
          .metric small{display:block;color:#829087;font-size:10px;margin-bottom:6px}.metric strong{font-size:14px;color:#284b35}
          table{width:100%;border-collapse:collapse;font-size:11px}thead{background:#edf4ee;color:#45614d}
          th{text-align:left;padding:11px 10px;border-bottom:1px solid #dce8de}td{padding:10px;border-bottom:1px solid #edf1ed;vertical-align:top;overflow-wrap:anywhere}
          tbody tr:nth-child(even){background:#fafcfa}.empty{text-align:center;padding:35px;color:#829087}
          .foot{margin-top:22px;padding-top:12px;border-top:1px solid #e7eee7;color:#87938a;font-size:10px;display:flex;justify-content:space-between}
          @media print{body{padding:0;background:#fff}.sheet{border:0;border-radius:0;padding:10px;max-width:none}}
        </style>
      </head>
      <body>
        <main class="sheet">
          <header class="top">
            <div><div class="brand">FIELDPRO · FOOTBALL FIELD MANAGEMENT</div><h1 class="title"><xsl:value-of select="ReportInfo/Title"/></h1><div class="sub">Nguồn dữ liệu: <xsl:value-of select="ReportInfo/SourceDatabase"/> / <xsl:value-of select="ReportInfo/SourceTable"/></div></div>
            <div class="stamp">Ngày tạo<br/><strong><xsl:value-of select="@generatedAt"/></strong></div>
          </header>
          <section class="summary">
            <div class="metric"><small>TỔNG SỐ BẢN GHI</small><strong><xsl:value-of select="ReportInfo/RecordCount"/></strong></div>
            <div class="metric"><small>TỪ NGÀY</small><strong><xsl:choose><xsl:when test="ReportInfo/FromDate!=''"><xsl:value-of select="ReportInfo/FromDate"/></xsl:when><xsl:otherwise>Tất cả</xsl:otherwise></xsl:choose></strong></div>
            <div class="metric"><small>ĐẾN NGÀY</small><strong><xsl:choose><xsl:when test="ReportInfo/ToDate!=''"><xsl:value-of select="ReportInfo/ToDate"/></xsl:when><xsl:otherwise>Hiện tại</xsl:otherwise></xsl:choose></strong></div>
          </section>
          <table>
            <thead><tr><th>STT</th><xsl:for-each select="Records/Record[1]/Field"><th><xsl:value-of select="@name"/></th></xsl:for-each></tr></thead>
            <tbody>
              <xsl:choose>
                <xsl:when test="Records/Record">
                  <xsl:for-each select="Records/Record"><tr><td><xsl:value-of select="@number"/></td><xsl:for-each select="Field"><td><xsl:value-of select="Value"/></td></xsl:for-each></tr></xsl:for-each>
                </xsl:when>
                <xsl:otherwise><tr><td class="empty" colspan="20">Không có dữ liệu phù hợp với điều kiện báo cáo.</td></tr></xsl:otherwise>
              </xsl:choose>
            </tbody>
          </table>
          <footer class="foot"><span>Báo cáo được tạo tự động từ FieldPro.</span><span>Giới hạn tối đa 500 bản ghi / lần xuất</span></footer>
        </main>
      </body>
    </html>
  </xsl:template>
</xsl:stylesheet>
