<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html" encoding="UTF-8" indent="yes"/>
  <xsl:template match="/">
    <html><head><meta charset="utf-8"/><title>Sync batch</title>
      <style>body{font-family:Arial;padding:24px;color:#18332b}h1{color:#147d52}table{border-collapse:collapse;width:100%;margin:12px 0 24px}td,th{border:1px solid #dce6df;padding:9px;text-align:left}th{background:#eef5ef}</style>
    </head><body>
      <h1>Báo cáo gói đồng bộ XML</h1>
      <p>Mã lô: <xsl:value-of select="SyncBatch/@batchId"/> · Nguồn: <xsl:value-of select="SyncBatch/@sourceSystem"/></p>
      <h2>Khách hàng</h2><table><tr><th>Mã ngoài</th><th>Họ tên</th><th>Điện thoại</th><th>Email</th></tr>
        <xsl:for-each select="SyncBatch/Customers/Customer"><tr><td><xsl:value-of select="@externalId"/></td><td><xsl:value-of select="FullName"/></td><td><xsl:value-of select="Phone"/></td><td><xsl:value-of select="Email"/></td></tr></xsl:for-each>
      </table>
      <h2>Sân bóng</h2><table><tr><th>Mã ngoài</th><th>Mã sân</th><th>Tên sân</th><th>Loại</th></tr>
        <xsl:for-each select="SyncBatch/Pitches/Pitch"><tr><td><xsl:value-of select="@externalId"/></td><td><xsl:value-of select="Code"/></td><td><xsl:value-of select="Name"/></td><td><xsl:value-of select="Type"/></td></tr></xsl:for-each>
      </table>
      <h2>Đặt sân</h2><table><tr><th>Mã đặt</th><th>Khách hàng</th><th>Sân</th><th>Bắt đầu</th><th>Kết thúc</th><th>Trạng thái</th></tr>
        <xsl:for-each select="SyncBatch/Bookings/Booking"><tr><td><xsl:value-of select="@externalId"/></td><td><xsl:value-of select="@customerExternalId"/></td><td><xsl:value-of select="@pitchExternalId"/></td><td><xsl:value-of select="StartAt"/></td><td><xsl:value-of select="EndAt"/></td><td><xsl:value-of select="Status"/></td></tr></xsl:for-each>
      </table>
    </body></html>
  </xsl:template>
</xsl:stylesheet>
