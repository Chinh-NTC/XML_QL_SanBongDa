/*
============================================================
FOOTBALL FIELD MANAGEMENT SYSTEM
SQL SERVER DATABASE: FootballFieldManagementDB
SQL Server 2022
============================================================
FILE CONTENT:
1. Create database
2. Create tables, constraints, relationships and indexes
3. Insert initial sample/master data

IMPORTANT:
- Run this file once on a NEW/EMPTY SQL Server instance.
- This is an initial-install script, not an upgrade/migration script.
- Re-running after tables exist will produce "object already exists" errors.
============================================================
*/

/* FootballFieldManagementDB - SQL Server 2022
   Run in SSMS as a database administrator. Fresh-install script.
*/
IF DB_ID(N'FootballFieldManagementDB') IS NULL
    CREATE DATABASE FootballFieldManagementDB;
GO
USE FootballFieldManagementDB;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* M01 - Security and staff */
CREATE TABLE dbo.NhanVien(
 NhanVienId BIGINT IDENTITY(1,1) PRIMARY KEY,
 MaNhanVien NVARCHAR(30) NOT NULL UNIQUE,
 HoTen NVARCHAR(150) NOT NULL,
 SoDienThoai NVARCHAR(20) NULL,
 Email NVARCHAR(254) NULL,
 TrangThai VARCHAR(20) NOT NULL CONSTRAINT CK_NhanVien_TrangThai CHECK(TrangThai IN ('Active','Inactive')),
 NgayTao DATETIME2(3) NOT NULL CONSTRAINT DF_NhanVien_NgayTao DEFAULT SYSUTCDATETIME()
);
CREATE TABLE dbo.TaiKhoan(
 TaiKhoanId BIGINT IDENTITY(1,1) PRIMARY KEY,
 NhanVienId BIGINT NOT NULL UNIQUE REFERENCES dbo.NhanVien(NhanVienId),
 TenDangNhap NVARCHAR(100) NOT NULL UNIQUE,
 MatKhauHash VARCHAR(255) NOT NULL,
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Active','Locked','Disabled')),
 NgayTao DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE dbo.VaiTro(VaiTroId BIGINT IDENTITY PRIMARY KEY, MaVaiTro VARCHAR(30) NOT NULL UNIQUE, TenVaiTro NVARCHAR(100) NOT NULL);
CREATE TABLE dbo.Quyen(QuyenId BIGINT IDENTITY PRIMARY KEY, MaQuyen VARCHAR(60) NOT NULL UNIQUE, TenQuyen NVARCHAR(150) NOT NULL);
CREATE TABLE dbo.TaiKhoanVaiTro(
 TaiKhoanId BIGINT NOT NULL REFERENCES dbo.TaiKhoan(TaiKhoanId),
 VaiTroId BIGINT NOT NULL REFERENCES dbo.VaiTro(VaiTroId),
 PRIMARY KEY(TaiKhoanId,VaiTroId)
);
CREATE TABLE dbo.VaiTroQuyen(
 VaiTroId BIGINT NOT NULL REFERENCES dbo.VaiTro(VaiTroId),
 QuyenId BIGINT NOT NULL REFERENCES dbo.Quyen(QuyenId),
 PRIMARY KEY(VaiTroId,QuyenId)
);
CREATE TABLE dbo.NhatKyHeThong(
 NhatKyHeThongId BIGINT IDENTITY PRIMARY KEY,
 TaiKhoanId BIGINT NULL REFERENCES dbo.TaiKhoan(TaiKhoanId),
 HanhDong VARCHAR(60) NOT NULL, DoiTuong VARCHAR(80) NOT NULL,
 DoiTuongId BIGINT NULL, DuLieuCu NVARCHAR(MAX) NULL, DuLieuMoi NVARCHAR(MAX) NULL,
 ThoiDiem DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME(), KetQua VARCHAR(20) NOT NULL
);

/* M02 - Pitches and operating calendar */
CREATE TABLE dbo.LoaiSan(
 LoaiSanId BIGINT IDENTITY PRIMARY KEY,
 MaLoaiSan VARCHAR(20) NOT NULL UNIQUE,
 TenLoaiSan NVARCHAR(80) NOT NULL,
 SoNguoi INT NOT NULL CHECK(SoNguoi IN (5,7))
);
CREATE TABLE dbo.SanBong(
 SanBongId BIGINT IDENTITY PRIMARY KEY,
 MaSan VARCHAR(30) NOT NULL UNIQUE, TenSan NVARCHAR(120) NOT NULL,
 LoaiSanId BIGINT NOT NULL REFERENCES dbo.LoaiSan(LoaiSanId),
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Active','Inactive','Maintenance')),
 LaSanNguon BIT NOT NULL DEFAULT 0
);
CREATE TABLE dbo.GioHoatDongKhu(
 GioHoatDongKhuId BIGINT IDENTITY PRIMARY KEY, ThuTrongTuan TINYINT NOT NULL CHECK(ThuTrongTuan BETWEEN 1 AND 7),
 GioMo TIME(0) NOT NULL, GioDong TIME(0) NOT NULL, QuaDem BIT NOT NULL DEFAULT 0,
 CONSTRAINT CK_GioKhu CHECK(GioMo<>GioDong), CONSTRAINT UQ_GioKhu UNIQUE(ThuTrongTuan)
);
CREATE TABLE dbo.GioHoatDongSan(
 GioHoatDongSanId BIGINT IDENTITY PRIMARY KEY, SanBongId BIGINT NOT NULL REFERENCES dbo.SanBong(SanBongId),
 ThuTrongTuan TINYINT NOT NULL CHECK(ThuTrongTuan BETWEEN 1 AND 7), GioMo TIME(0) NOT NULL, GioDong TIME(0) NOT NULL,
 CONSTRAINT UQ_GioSan UNIQUE(SanBongId,ThuTrongTuan), CONSTRAINT CK_GioSan CHECK(GioMo<>GioDong)
);
CREATE TABLE dbo.LichChanSan(
 LichChanSanId BIGINT IDENTITY PRIMARY KEY, SanBongId BIGINT NOT NULL REFERENCES dbo.SanBong(SanBongId),
 BatDau DATETIMEOFFSET(0) NOT NULL, KetThuc DATETIMEOFFSET(0) NOT NULL,
 LyDo NVARCHAR(250) NOT NULL, TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Active','Cancelled')),
 CHECK(KetThuc>BatDau)
);

/* M03 - Pricing and policies */
CREATE TABLE dbo.BangGia(
 BangGiaId BIGINT IDENTITY PRIMARY KEY, TenBangGia NVARCHAR(120) NOT NULL,
 HieuLucTu DATE NOT NULL, HieuLucDen DATE NULL, TrangThai VARCHAR(20) NOT NULL,
 CHECK(HieuLucDen IS NULL OR HieuLucDen>=HieuLucTu)
);
CREATE TABLE dbo.ChiTietBangGia(
 ChiTietBangGiaId BIGINT IDENTITY PRIMARY KEY, BangGiaId BIGINT NOT NULL REFERENCES dbo.BangGia(BangGiaId),
 LoaiSanId BIGINT NOT NULL REFERENCES dbo.LoaiSan(LoaiSanId),
 GioTu TIME(0) NOT NULL, GioDen TIME(0) NOT NULL, DonGia DECIMAL(18,2) NOT NULL CHECK(DonGia>=0),
 NgayTrongTuan TINYINT NULL CHECK(NgayTrongTuan BETWEEN 1 AND 7),
 CHECK(GioTu<>GioDen)
);
CREATE TABLE dbo.ChinhSachDatCoc(
 ChinhSachDatCocId BIGINT IDENTITY PRIMARY KEY, TyLeDatCoc DECIMAL(5,2) NOT NULL CHECK(TyLeDatCoc BETWEEN 0 AND 100),
 SoPhutThanhToan INT NOT NULL CHECK(SoPhutThanhToan>0),
 SoGioHuyHoanCoc INT NOT NULL CHECK(SoGioHuyHoanCoc>=0), HieuLucTu DATE NOT NULL, HieuLucDen DATE NULL
);

/* M04 - Customer and booking */
CREATE TABLE dbo.KhachHang(
 KhachHangId BIGINT IDENTITY PRIMARY KEY, MaKhachHang VARCHAR(30) NOT NULL UNIQUE,
 HoTen NVARCHAR(150) NOT NULL, SoDienThoai NVARCHAR(20) NULL, Email NVARCHAR(254) NULL,
 NgayTao DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE dbo.DatSan(
 DatSanId BIGINT IDENTITY PRIMARY KEY, MaDatSan VARCHAR(40) NOT NULL UNIQUE,
 KhachHangId BIGINT NOT NULL REFERENCES dbo.KhachHang(KhachHangId),
 SanBongId BIGINT NOT NULL REFERENCES dbo.SanBong(SanBongId),
 BatDau DATETIMEOFFSET(0) NOT NULL, KetThuc DATETIMEOFFSET(0) NOT NULL,
 TrangThai VARCHAR(25) NOT NULL CHECK(TrangThai IN ('PendingDeposit','Confirmed','InProgress','Completed','Cancelled','NoShow','PendingReview')),
 NguonDat VARCHAR(20) NOT NULL CHECK(NguonDat IN ('Internal','External')),
 TienThueSnapshot DECIMAL(18,2) NOT NULL CHECK(TienThueSnapshot>=0),
 TyLeDatCocSnapshot DECIMAL(5,2) NOT NULL CHECK(TyLeDatCocSnapshot BETWEEN 0 AND 100),
 ChinhSachHuySnapshot NVARCHAR(500) NULL,
 NgayTao DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME(),
 CHECK(KetThuc>BatDau)
);
CREATE INDEX IX_DatSan_San_ThoiGian ON dbo.DatSan(SanBongId,BatDau,KetThuc);
CREATE INDEX IX_DatSan_KhachHang ON dbo.DatSan(KhachHangId,NgayTao DESC);
CREATE TABLE dbo.DatCoc(
 DatCocId BIGINT IDENTITY PRIMARY KEY, DatSanId BIGINT NOT NULL UNIQUE REFERENCES dbo.DatSan(DatSanId),
 SoTienPhaiThu DECIMAL(18,2) NOT NULL CHECK(SoTienPhaiThu>=0),
 HanThanhToan DATETIMEOFFSET(0) NOT NULL, TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Unpaid','PendingReconciliation','Paid','Expired','Refunded','Forfeited'))
);
CREATE TABLE dbo.GiaoDichThanhToan(
 GiaoDichThanhToanId BIGINT IDENTITY PRIMARY KEY, MaGiaoDich VARCHAR(50) NOT NULL UNIQUE,
 SoTien DECIMAL(18,2) NOT NULL CHECK(SoTien>0), PhuongThuc VARCHAR(30) NOT NULL,
 TrangThai VARCHAR(25) NOT NULL CHECK(TrangThai IN ('Pending','PendingReconciliation','Succeeded','Failed','Reversed')),
 ThoiDiem DATETIMEOFFSET(0) NOT NULL, MaThamChieuNganHang NVARCHAR(100) NULL
);
CREATE TABLE dbo.ThanhToanDatCoc(
 GiaoDichThanhToanId BIGINT PRIMARY KEY REFERENCES dbo.GiaoDichThanhToan(GiaoDichThanhToanId),
 DatCocId BIGINT NOT NULL REFERENCES dbo.DatCoc(DatCocId)
);
CREATE TABLE dbo.LichSuDatSan(
 LichSuDatSanId BIGINT IDENTITY PRIMARY KEY, DatSanId BIGINT NOT NULL REFERENCES dbo.DatSan(DatSanId),
 TrangThaiCu VARCHAR(25) NULL, TrangThaiMoi VARCHAR(25) NOT NULL, LyDo NVARCHAR(300) NULL,
 TaiKhoanId BIGINT NULL REFERENCES dbo.TaiKhoan(TaiKhoanId), ThoiDiem DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE dbo.GiaHanSan(
 GiaHanSanId BIGINT IDENTITY PRIMARY KEY, DatSanId BIGINT NOT NULL REFERENCES dbo.DatSan(DatSanId),
 BatDau DATETIMEOFFSET(0) NOT NULL, KetThuc DATETIMEOFFSET(0) NOT NULL,
 DonGiaSnapshot DECIMAL(18,2) NOT NULL CHECK(DonGiaSnapshot>=0), ThanhTien DECIMAL(18,2) NOT NULL CHECK(ThanhTien>=0),
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Requested','Approved','Rejected','Completed')),
 CHECK(KetThuc>BatDau)
);

/* M05 - Packages and make-up credits */
CREATE TABLE dbo.GoiSan(
 GoiSanId BIGINT IDENTITY PRIMARY KEY, MaGoiSan VARCHAR(40) NOT NULL UNIQUE,
 KhachHangId BIGINT NOT NULL REFERENCES dbo.KhachHang(KhachHangId),
 LoaiSanId BIGINT NOT NULL REFERENCES dbo.LoaiSan(LoaiSanId),
 NgayBatDau DATE NOT NULL, NgayKetThuc DATE NOT NULL,
 TongTienSnapshot DECIMAL(18,2) NOT NULL CHECK(TongTienSnapshot>=0),
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('PendingPayment','Active','Completed','Terminated')),
 CHECK(NgayKetThuc>=NgayBatDau)
);
CREATE TABLE dbo.BuoiGoiSan(
 BuoiGoiSanId BIGINT IDENTITY PRIMARY KEY, GoiSanId BIGINT NOT NULL REFERENCES dbo.GoiSan(GoiSanId),
 SanBongId BIGINT NOT NULL REFERENCES dbo.SanBong(SanBongId),
 BatDau DATETIMEOFFSET(0) NOT NULL, KetThuc DATETIMEOFFSET(0) NOT NULL,
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Scheduled','Cancelled','Completed','NoShow')),
 CHECK(KetThuc>BatDau)
);
CREATE TABLE dbo.LuotBu(
 LuotBuId BIGINT IDENTITY PRIMARY KEY, GoiSanId BIGINT NOT NULL REFERENCES dbo.GoiSan(GoiSanId),
 BuoiNguonId BIGINT NOT NULL REFERENCES dbo.BuoiGoiSan(BuoiGoiSanId),
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Available','Reserved','Used'))
);
CREATE TABLE dbo.BuoiBu(
 BuoiBuId BIGINT IDENTITY PRIMARY KEY, LuotBuId BIGINT NOT NULL UNIQUE REFERENCES dbo.LuotBu(LuotBuId),
 SanBongId BIGINT NOT NULL REFERENCES dbo.SanBong(SanBongId),
 BatDau DATETIMEOFFSET(0) NOT NULL, KetThuc DATETIMEOFFSET(0) NOT NULL,
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Scheduled','Completed','Cancelled')),
 CHECK(KetThuc>BatDau)
);

/* M06 - Sessions, products and service orders */
CREATE TABLE dbo.PhienSuDung(
 PhienSuDungId BIGINT IDENTITY PRIMARY KEY, SanBongId BIGINT NOT NULL REFERENCES dbo.SanBong(SanBongId),
 DatSanId BIGINT NULL REFERENCES dbo.DatSan(DatSanId),
 BuoiGoiSanId BIGINT NULL REFERENCES dbo.BuoiGoiSan(BuoiGoiSanId),
 BuoiBuId BIGINT NULL REFERENCES dbo.BuoiBu(BuoiBuId),
 BatDauThucTe DATETIMEOFFSET(0) NOT NULL, KetThucThucTe DATETIMEOFFSET(0) NULL,
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('InProgress','Completed','Cancelled')),
 CONSTRAINT CK_Phien_DungMotNguon CHECK(
  (CASE WHEN DatSanId IS NULL THEN 0 ELSE 1 END)+
  (CASE WHEN BuoiGoiSanId IS NULL THEN 0 ELSE 1 END)+
  (CASE WHEN BuoiBuId IS NULL THEN 0 ELSE 1 END)=1),
 CHECK(KetThucThucTe IS NULL OR KetThucThucTe>=BatDauThucTe)
);
CREATE TABLE dbo.NhomSanPham(NhomSanPhamId BIGINT IDENTITY PRIMARY KEY, TenNhom NVARCHAR(100) NOT NULL UNIQUE);
CREATE TABLE dbo.SanPham(
 SanPhamId BIGINT IDENTITY PRIMARY KEY, MaSanPham VARCHAR(40) NOT NULL UNIQUE,
 NhomSanPhamId BIGINT NOT NULL REFERENCES dbo.NhomSanPham(NhomSanPhamId),
 TenSanPham NVARCHAR(150) NOT NULL, DonViTinh NVARCHAR(30) NOT NULL,
 GiaBan DECIMAL(18,2) NOT NULL CHECK(GiaBan>=0), DangKinhDoanh BIT NOT NULL DEFAULT 1
);
CREATE TABLE dbo.DonDichVu(
 DonDichVuId BIGINT IDENTITY PRIMARY KEY, PhienSuDungId BIGINT NOT NULL REFERENCES dbo.PhienSuDung(PhienSuDungId),
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Draft','Confirmed','PartiallyDelivered','Delivered','Cancelled')),
 NgayTao DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE dbo.ChiTietDonDichVu(
 ChiTietDonDichVuId BIGINT IDENTITY PRIMARY KEY, DonDichVuId BIGINT NOT NULL REFERENCES dbo.DonDichVu(DonDichVuId),
 SanPhamId BIGINT NOT NULL REFERENCES dbo.SanPham(SanPhamId),
 SoLuongDat DECIMAL(18,3) NOT NULL CHECK(SoLuongDat>0),
 SoLuongGiao DECIMAL(18,3) NOT NULL DEFAULT 0 CHECK(SoLuongGiao>=0),
 DonGiaSnapshot DECIMAL(18,2) NOT NULL CHECK(DonGiaSnapshot>=0),
 CHECK(SoLuongGiao<=SoLuongDat)
);

/* M07 - Suppliers and inventory */
CREATE TABLE dbo.NhaCungCap(
 NhaCungCapId BIGINT IDENTITY PRIMARY KEY, MaNhaCungCap VARCHAR(30) NOT NULL UNIQUE,
 TenNhaCungCap NVARCHAR(150) NOT NULL, SoDienThoai NVARCHAR(20) NULL
);
CREATE TABLE dbo.TonKho(
 SanPhamId BIGINT PRIMARY KEY REFERENCES dbo.SanPham(SanPhamId),
 SoLuongTon DECIMAL(18,3) NOT NULL DEFAULT 0 CHECK(SoLuongTon>=0),
 GiaVonBinhQuan DECIMAL(18,4) NOT NULL DEFAULT 0 CHECK(GiaVonBinhQuan>=0),
 CapNhatLuc DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE dbo.BienDongKho(
 BienDongKhoId BIGINT IDENTITY PRIMARY KEY, SanPhamId BIGINT NOT NULL REFERENCES dbo.SanPham(SanPhamId),
 LoaiBienDong VARCHAR(25) NOT NULL CHECK(LoaiBienDong IN ('Import','Sale','Return','Adjust','Waste')),
 SoLuong DECIMAL(18,3) NOT NULL, DonGiaVon DECIMAL(18,4) NOT NULL CHECK(DonGiaVon>=0),
 ThamChieu NVARCHAR(80) NOT NULL, ThoiDiem DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE dbo.PhieuNhapKho(
 PhieuNhapKhoId BIGINT IDENTITY PRIMARY KEY, MaPhieuNhap VARCHAR(40) NOT NULL UNIQUE,
 NhaCungCapId BIGINT NOT NULL REFERENCES dbo.NhaCungCap(NhaCungCapId),
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Draft','Confirmed','Cancelled')),
 NgayNhap DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE dbo.ChiTietPhieuNhapKho(
 ChiTietPhieuNhapKhoId BIGINT IDENTITY PRIMARY KEY, PhieuNhapKhoId BIGINT NOT NULL REFERENCES dbo.PhieuNhapKho(PhieuNhapKhoId),
 SanPhamId BIGINT NOT NULL REFERENCES dbo.SanPham(SanPhamId),
 SoLuong DECIMAL(18,3) NOT NULL CHECK(SoLuong>0), DonGiaNhap DECIMAL(18,4) NOT NULL CHECK(DonGiaNhap>=0)
);

/* M08 - Shifts */
CREATE TABLE dbo.CaLamViec(
 CaLamViecId BIGINT IDENTITY PRIMARY KEY, MaCa VARCHAR(30) NOT NULL UNIQUE, TenCa NVARCHAR(100) NOT NULL,
 GioBatDau TIME(0) NOT NULL, GioKetThuc TIME(0) NOT NULL
);
CREATE TABLE dbo.PhienCa(
 PhienCaId BIGINT IDENTITY PRIMARY KEY, CaLamViecId BIGINT NOT NULL REFERENCES dbo.CaLamViec(CaLamViecId),
 BatDau DATETIMEOFFSET(0) NOT NULL, KetThuc DATETIMEOFFSET(0) NULL,
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Open','HandingOver','Closed','Exception'))
);
CREATE TABLE dbo.BanGiaoCa(
 BanGiaoCaId BIGINT IDENTITY PRIMARY KEY, PhienCaId BIGINT NOT NULL REFERENCES dbo.PhienCa(PhienCaId),
 NhanVienGiaoId BIGINT NOT NULL REFERENCES dbo.NhanVien(NhanVienId),
 NhanVienNhanId BIGINT NOT NULL REFERENCES dbo.NhanVien(NhanVienId),
 XacNhanNguoiGiao BIT NOT NULL DEFAULT 0, XacNhanNguoiNhan BIT NOT NULL DEFAULT 0,
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Pending','Confirmed','RequiresAdminApproval'))
);

/* M09 - Invoices, payments, expenses and assets */
CREATE TABLE dbo.HoaDon(
 HoaDonId BIGINT IDENTITY PRIMARY KEY, MaHoaDon VARCHAR(40) NOT NULL UNIQUE,
 PhienSuDungId BIGINT NOT NULL UNIQUE REFERENCES dbo.PhienSuDung(PhienSuDungId),
 TongTien DECIMAL(18,2) NOT NULL CHECK(TongTien>=0),
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Draft','Issued','PartiallyPaid','Paid','Cancelled')),
 NgayLap DATETIMEOFFSET(0) NOT NULL
);
CREATE TABLE dbo.ChiTietHoaDon(
 ChiTietHoaDonId BIGINT IDENTITY PRIMARY KEY, HoaDonId BIGINT NOT NULL REFERENCES dbo.HoaDon(HoaDonId),
 LoaiDong VARCHAR(30) NOT NULL, MoTa NVARCHAR(250) NOT NULL,
 SoLuong DECIMAL(18,3) NOT NULL CHECK(SoLuong>0), DonGia DECIMAL(18,2) NOT NULL CHECK(DonGia>=0),
 ThanhTien AS (CONVERT(DECIMAL(18,2),SoLuong*DonGia)) PERSISTED
);
CREATE TABLE dbo.ThanhToanHoaDon(
 GiaoDichThanhToanId BIGINT PRIMARY KEY REFERENCES dbo.GiaoDichThanhToan(GiaoDichThanhToanId),
 HoaDonId BIGINT NOT NULL REFERENCES dbo.HoaDon(HoaDonId)
);
CREATE TABLE dbo.GiaoDichHoanTien(
 GiaoDichHoanTienId BIGINT IDENTITY PRIMARY KEY, GiaoDichThanhToanId BIGINT NOT NULL REFERENCES dbo.GiaoDichThanhToan(GiaoDichThanhToanId),
 SoTien DECIMAL(18,2) NOT NULL CHECK(SoTien>0), TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Requested','Approved','Succeeded','Rejected')),
 ThoiDiem DATETIMEOFFSET(0) NOT NULL
);
CREATE TABLE dbo.LoaiChiPhi(LoaiChiPhiId BIGINT IDENTITY PRIMARY KEY, MaLoaiChiPhi VARCHAR(30) NOT NULL UNIQUE, TenLoaiChiPhi NVARCHAR(100) NOT NULL);
CREATE TABLE dbo.PhieuChi(
 PhieuChiId BIGINT IDENTITY PRIMARY KEY, MaPhieuChi VARCHAR(40) NOT NULL UNIQUE,
 LoaiChiPhiId BIGINT NOT NULL REFERENCES dbo.LoaiChiPhi(LoaiChiPhiId),
 SoTien DECIMAL(18,2) NOT NULL CHECK(SoTien>0), NoiDung NVARCHAR(300) NOT NULL,
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Draft','Approved','Paid','Cancelled')),
 NgayChi DATETIME2(3) NULL
);
CREATE TABLE dbo.TaiSan(
 TaiSanId BIGINT IDENTITY PRIMARY KEY, MaTaiSan VARCHAR(40) NOT NULL UNIQUE,
 TenTaiSan NVARCHAR(150) NOT NULL, SanBongId BIGINT NULL REFERENCES dbo.SanBong(SanBongId),
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Active','Maintenance','Retired'))
);
CREATE TABLE dbo.HoSoBaoTriTaiSan(
 HoSoBaoTriTaiSanId BIGINT IDENTITY PRIMARY KEY, TaiSanId BIGINT NOT NULL REFERENCES dbo.TaiSan(TaiSanId),
 MoTa NVARCHAR(300) NOT NULL, ChiPhi DECIMAL(18,2) NOT NULL DEFAULT 0 CHECK(ChiPhi>=0),
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Open','InProgress','Completed','Cancelled')),
 NgayTao DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
);

/* M10 - Incidents and integration control */
CREATE TABLE dbo.SuCo(
 SuCoId BIGINT IDENTITY PRIMARY KEY, MaSuCo VARCHAR(40) NOT NULL UNIQUE,
 SanBongId BIGINT NULL REFERENCES dbo.SanBong(SanBongId),
 PhienSuDungId BIGINT NULL REFERENCES dbo.PhienSuDung(PhienSuDungId),
 MoTa NVARCHAR(500) NOT NULL, MucDo VARCHAR(20) NOT NULL,
 TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Open','Investigating','Resolved','Closed')),
 NgayTao DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE dbo.IntegrationSourceSystem(
 IntegrationSourceSystemId BIGINT IDENTITY PRIMARY KEY, SourceSystemCode VARCHAR(40) NOT NULL UNIQUE,
 TenHeThong NVARCHAR(120) NOT NULL, DangHoatDong BIT NOT NULL DEFAULT 1
);
CREATE TABLE dbo.IntegrationBatch(
 IntegrationBatchId BIGINT IDENTITY PRIMARY KEY, BatchId VARCHAR(60) NOT NULL UNIQUE,
 IntegrationSourceSystemId BIGINT NOT NULL REFERENCES dbo.IntegrationSourceSystem(IntegrationSourceSystemId),
 SchemaVersion VARCHAR(20) NOT NULL, TrangThai VARCHAR(20) NOT NULL CHECK(TrangThai IN ('Received','Validated','Processing','Completed','CompletedWithErrors','Failed')),
 BatDau DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME(), KetThuc DATETIME2(3) NULL,
 TongBanGhi INT NOT NULL DEFAULT 0, ThanhCong INT NOT NULL DEFAULT 0, TuChoi INT NOT NULL DEFAULT 0
);
CREATE TABLE dbo.IntegrationEntityMap(
 IntegrationEntityMapId BIGINT IDENTITY PRIMARY KEY,
 IntegrationSourceSystemId BIGINT NOT NULL REFERENCES dbo.IntegrationSourceSystem(IntegrationSourceSystemId),
 EntityType VARCHAR(40) NOT NULL, ExternalId VARCHAR(80) NOT NULL, InternalId BIGINT NOT NULL,
 UNIQUE(IntegrationSourceSystemId,EntityType,ExternalId)
);
CREATE TABLE dbo.IntegrationRecordLog(
 IntegrationRecordLogId BIGINT IDENTITY PRIMARY KEY, IntegrationBatchId BIGINT NOT NULL REFERENCES dbo.IntegrationBatch(IntegrationBatchId),
 EntityType VARCHAR(40) NOT NULL, ExternalId VARCHAR(80) NOT NULL,
 KetQua VARCHAR(20) NOT NULL CHECK(KetQua IN ('Inserted','Updated','Skipped','Rejected')),
 ThongDiep NVARCHAR(1000) NULL, ThoiDiem DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE dbo.IntegrationError(
 IntegrationErrorId BIGINT IDENTITY PRIMARY KEY, IntegrationBatchId BIGINT NOT NULL REFERENCES dbo.IntegrationBatch(IntegrationBatchId),
 ExternalId VARCHAR(80) NULL, MaLoi VARCHAR(50) NOT NULL, ThongDiep NVARCHAR(2000) NOT NULL,
 ThoiDiem DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE dbo.StagingCustomer(
 StagingCustomerId BIGINT IDENTITY PRIMARY KEY, IntegrationBatchId BIGINT NOT NULL REFERENCES dbo.IntegrationBatch(IntegrationBatchId),
 ExternalId VARCHAR(80) NOT NULL, HoTen NVARCHAR(150) NOT NULL, SoDienThoai NVARCHAR(20) NULL, Email NVARCHAR(254) NULL,
 UNIQUE(IntegrationBatchId,ExternalId)
);
CREATE TABLE dbo.StagingPitch(
 StagingPitchId BIGINT IDENTITY PRIMARY KEY, IntegrationBatchId BIGINT NOT NULL REFERENCES dbo.IntegrationBatch(IntegrationBatchId),
 ExternalId VARCHAR(80) NOT NULL, MaSan VARCHAR(30) NOT NULL, TenSan NVARCHAR(120) NOT NULL, MaLoaiSan VARCHAR(20) NOT NULL, DangHoatDong BIT NOT NULL,
 UNIQUE(IntegrationBatchId,ExternalId)
);
CREATE TABLE dbo.StagingBooking(
 StagingBookingId BIGINT IDENTITY PRIMARY KEY, IntegrationBatchId BIGINT NOT NULL REFERENCES dbo.IntegrationBatch(IntegrationBatchId),
 ExternalId VARCHAR(80) NOT NULL, CustomerExternalId VARCHAR(80) NOT NULL, PitchExternalId VARCHAR(80) NOT NULL,
 BatDau DATETIMEOFFSET(0) NOT NULL, KetThuc DATETIMEOFFSET(0) NOT NULL, SourceStatus VARCHAR(30) NOT NULL,
 TrangThaiXuLy VARCHAR(20) NOT NULL DEFAULT 'Pending' CHECK(TrangThaiXuLy IN ('Pending','Imported','PendingReview','Rejected')),
 UNIQUE(IntegrationBatchId,ExternalId), CHECK(KetThuc>BatDau)
);
GO

/* Supporting indexes */
CREATE INDEX IX_PhienSuDung_San_TrangThai ON dbo.PhienSuDung(SanBongId,TrangThai);
CREATE INDEX IX_BuoiGoiSan_San_BatDau ON dbo.BuoiGoiSan(SanBongId,BatDau);
CREATE INDEX IX_BienDongKho_SanPham_ThoiDiem ON dbo.BienDongKho(SanPhamId,ThoiDiem);
CREATE INDEX IX_GiaoDich_TrangThai_ThoiDiem ON dbo.GiaoDichThanhToan(TrangThai,ThoiDiem);
CREATE INDEX IX_IntegrationRecordLog_Batch ON dbo.IntegrationRecordLog(IntegrationBatchId,KetQua);
GO

/* =========================================================
   INITIAL SEED DATA
   ========================================================= */

USE FootballFieldManagementDB;
GO
IF NOT EXISTS(SELECT 1 FROM dbo.LoaiSan WHERE MaLoaiSan='FIVE')
 INSERT dbo.LoaiSan(MaLoaiSan,TenLoaiSan,SoNguoi) VALUES('FIVE',N'Sân 5',5);
IF NOT EXISTS(SELECT 1 FROM dbo.LoaiSan WHERE MaLoaiSan='SEVEN')
 INSERT dbo.LoaiSan(MaLoaiSan,TenLoaiSan,SoNguoi) VALUES('SEVEN',N'Sân 7',7);
IF NOT EXISTS(SELECT 1 FROM dbo.SanBong WHERE MaSan='S05-01')
 INSERT dbo.SanBong(MaSan,TenSan,LoaiSanId,TrangThai) SELECT 'S05-01',N'Sân 5 số 01',LoaiSanId,'Active' FROM dbo.LoaiSan WHERE MaLoaiSan='FIVE';
IF NOT EXISTS(SELECT 1 FROM dbo.SanBong WHERE MaSan='S07-01')
 INSERT dbo.SanBong(MaSan,TenSan,LoaiSanId,TrangThai) SELECT 'S07-01',N'Sân 7 số 01',LoaiSanId,'Active' FROM dbo.LoaiSan WHERE MaLoaiSan='SEVEN';
IF NOT EXISTS(SELECT 1 FROM dbo.VaiTro WHERE MaVaiTro='ADMIN')
 INSERT dbo.VaiTro(MaVaiTro,TenVaiTro) VALUES('ADMIN',N'Quản trị viên');
IF NOT EXISTS(SELECT 1 FROM dbo.VaiTro WHERE MaVaiTro='STAFF')
 INSERT dbo.VaiTro(MaVaiTro,TenVaiTro) VALUES('STAFF',N'Nhân viên');
IF NOT EXISTS(SELECT 1 FROM dbo.VaiTro WHERE MaVaiTro='OWNER')
 INSERT dbo.VaiTro(MaVaiTro,TenVaiTro) VALUES('OWNER',N'Chủ sân');
IF NOT EXISTS(SELECT 1 FROM dbo.NhomSanPham WHERE TenNhom=N'Đồ uống')
 INSERT dbo.NhomSanPham(TenNhom) VALUES(N'Đồ uống');
IF NOT EXISTS(SELECT 1 FROM dbo.SanPham WHERE MaSanPham='WATER-500')
 INSERT dbo.SanPham(MaSanPham,NhomSanPhamId,TenSanPham,DonViTinh,GiaBan)
 SELECT 'WATER-500',NhomSanPhamId,N'Nước suối chai 500ml',N'Chai',8000 FROM dbo.NhomSanPham WHERE TenNhom=N'Đồ uống';
IF NOT EXISTS(SELECT 1 FROM dbo.IntegrationSourceSystem WHERE SourceSystemCode='MYSQL_BOOKING')
 INSERT dbo.IntegrationSourceSystem(SourceSystemCode,TenHeThong) VALUES('MYSQL_BOOKING',N'MySQL Booking Source');
GO

/* ============================================================
   DEMO DATA - FOOTBALL FIELD MANAGEMENT SYSTEM
   Dữ liệu phục vụ kiểm thử giao diện và báo cáo XML.
   Mã dữ liệu mẫu sử dụng tiền tố DEMO để dễ nhận diện.
   Có thể chạy lại phần dữ liệu mẫu mà không tạo trùng mã.
   ============================================================ */

USE FootballFieldManagementDB;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @Today DATE = CONVERT(DATE, SYSDATETIME());
    DECLARE @Offset VARCHAR(6) = '+07:00';
    DECLARE @NowLocal DATETIMEOFFSET(0) =
        TODATETIMEOFFSET(CONVERT(DATETIME2(0), SYSDATETIME()), @Offset);

    /* 1. Khách hàng */
    INSERT INTO dbo.KhachHang(MaKhachHang, HoTen, SoDienThoai, Email)
    SELECT v.Ma, v.HoTen, v.SoDienThoai, v.Email
    FROM (VALUES
        ('DEMO-KH-001', N'Nguyễn Văn An',     '0901000001', 'an.demo@example.com'),
        ('DEMO-KH-002', N'Trần Minh Bình',    '0901000002', 'binh.demo@example.com'),
        ('DEMO-KH-003', N'Lê Hoàng Cường',    '0901000003', 'cuong.demo@example.com'),
        ('DEMO-KH-004', N'Phạm Quốc Dũng',    '0901000004', 'dung.demo@example.com'),
        ('DEMO-KH-005', N'Hoàng Minh Đức',    '0901000005', 'duc.demo@example.com'),
        ('DEMO-KH-006', N'Võ Thành Long',     '0901000006', 'long.demo@example.com'),
        ('DEMO-KH-007', N'Đặng Gia Huy',      '0901000007', 'huy.demo@example.com'),
        ('DEMO-KH-008', N'Bùi Tuấn Kiệt',     '0901000008', 'kiet.demo@example.com')
    ) v(Ma, HoTen, SoDienThoai, Email)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.KhachHang x WHERE x.MaKhachHang = v.Ma);

    /* 2. Nhân viên */
    INSERT INTO dbo.NhanVien(MaNhanVien, HoTen, SoDienThoai, Email, TrangThai)
    SELECT v.Ma, v.HoTen, v.SoDienThoai, v.Email, 'Active'
    FROM (VALUES
        ('DEMO-NV-001', N'Nguyễn Văn Nam', '0911000001', 'nam.demo@football.local'),
        ('DEMO-NV-002', N'Trần Văn Phúc',  '0911000002', 'phuc.demo@football.local'),
        ('DEMO-NV-003', N'Lê Thị Mai',     '0911000003', 'mai.demo@football.local')
    ) v(Ma, HoTen, SoDienThoai, Email)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.NhanVien x WHERE x.MaNhanVien = v.Ma);

    /* 3. Danh mục giá và chính sách */
    IF NOT EXISTS (SELECT 1 FROM dbo.BangGia WHERE TenBangGia = N'Bảng giá mẫu DEMO')
    BEGIN
        INSERT INTO dbo.BangGia(TenBangGia, HieuLucTu, HieuLucDen, TrangThai)
        VALUES (N'Bảng giá mẫu DEMO', DATEADD(DAY, -30, @Today), NULL, 'Active');
    END;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.ChiTietBangGia ct
        INNER JOIN dbo.BangGia bg ON bg.BangGiaId = ct.BangGiaId
        WHERE bg.TenBangGia = N'Bảng giá mẫu DEMO'
    )
    BEGIN
        INSERT INTO dbo.ChiTietBangGia(BangGiaId, LoaiSanId, GioTu, GioDen, DonGia, NgayTrongTuan)
        SELECT bg.BangGiaId, ls.LoaiSanId, v.GioTu, v.GioDen, v.DonGia, NULL
        FROM dbo.BangGia bg
        CROSS JOIN (VALUES
            ('FIVE', CAST('06:00' AS TIME), CAST('17:00' AS TIME), CAST(150000 AS DECIMAL(18,2))),
            ('FIVE', CAST('17:00' AS TIME), CAST('23:00' AS TIME), CAST(200000 AS DECIMAL(18,2))),
            ('SEVEN', CAST('06:00' AS TIME), CAST('17:00' AS TIME), CAST(250000 AS DECIMAL(18,2))),
            ('SEVEN', CAST('17:00' AS TIME), CAST('23:00' AS TIME), CAST(300000 AS DECIMAL(18,2)))
        ) v(MaLoaiSan, GioTu, GioDen, DonGia)
        INNER JOIN dbo.LoaiSan ls ON ls.MaLoaiSan = v.MaLoaiSan
        WHERE bg.TenBangGia = N'Bảng giá mẫu DEMO';
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.ChinhSachDatCoc WHERE HieuLucTu = DATEADD(DAY, -30, @Today) AND SoPhutThanhToan = 15)
    BEGIN
        INSERT INTO dbo.ChinhSachDatCoc(TyLeDatCoc, SoPhutThanhToan, SoGioHuyHoanCoc, HieuLucTu, HieuLucDen)
        VALUES (30, 15, 24, DATEADD(DAY, -30, @Today), NULL);
    END;

    /* 4. Ca làm việc */
    INSERT INTO dbo.CaLamViec(MaCa, TenCa, GioBatDau, GioKetThuc)
    SELECT v.Ma, v.Ten, v.GioBatDau, v.GioKetThuc
    FROM (VALUES
        ('DEMO-CA-SANG', N'Ca sáng', CAST('06:00' AS TIME), CAST('12:00' AS TIME)),
        ('DEMO-CA-CHIEU', N'Ca chiều', CAST('12:00' AS TIME), CAST('18:00' AS TIME)),
        ('DEMO-CA-TOI', N'Ca tối', CAST('18:00' AS TIME), CAST('23:00' AS TIME))
    ) v(Ma, Ten, GioBatDau, GioKetThuc)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CaLamViec x WHERE x.MaCa = v.Ma);

    /* 5. Đặt sân - ngày được tính tương đối với ngày chạy script.
          Các booking hoàn thành nằm trong quá khứ để lên báo cáo doanh thu. */
    INSERT INTO dbo.DatSan
    (
        MaDatSan, KhachHangId, SanBongId, BatDau, KetThuc,
        TrangThai, NguonDat, TienThueSnapshot, TyLeDatCocSnapshot,
        ChinhSachHuySnapshot, NgayTao
    )
    SELECT
        v.MaDatSan,
        kh.KhachHangId,
        sb.SanBongId,
        TODATETIMEOFFSET(DATEADD(HOUR, v.GioBatDau,
            CONVERT(DATETIME2(0), DATEADD(DAY, v.NgayLech, @Today))), @Offset),
        TODATETIMEOFFSET(DATEADD(HOUR, v.GioBatDau + 1,
            CONVERT(DATETIME2(0), DATEADD(DAY, v.NgayLech, @Today))), @Offset),
        v.TrangThai,
        'Internal',
        v.TienThue,
        30,
        N'Đặt cọc 30%; thanh toán cọc trong 15 phút; hủy trước 24 giờ được hoàn cọc.',
        DATEADD(DAY, v.NgayLech, CONVERT(DATETIME2(0), @Today))
    FROM (VALUES
        ('DEMO-DS-001', 'DEMO-KH-001', 'S05-01', -7, 18, 'Completed',     CAST(200000 AS DECIMAL(18,2))),
        ('DEMO-DS-002', 'DEMO-KH-002', 'S07-01', -6, 19, 'Completed',     CAST(300000 AS DECIMAL(18,2))),
        ('DEMO-DS-003', 'DEMO-KH-003', 'S05-01', -5, 20, 'Completed',     CAST(200000 AS DECIMAL(18,2))),
        ('DEMO-DS-004', 'DEMO-KH-004', 'S07-01', -4, 18, 'Completed',     CAST(300000 AS DECIMAL(18,2))),
        ('DEMO-DS-005', 'DEMO-KH-005', 'S05-01',  2, 18, 'Confirmed',     CAST(200000 AS DECIMAL(18,2))),
        ('DEMO-DS-006', 'DEMO-KH-006', 'S07-01',  3, 19, 'PendingDeposit',CAST(300000 AS DECIMAL(18,2))),
        ('DEMO-DS-007', 'DEMO-KH-007', 'S05-01', -3, 17, 'Cancelled',     CAST(150000 AS DECIMAL(18,2))),
        ('DEMO-DS-008', 'DEMO-KH-008', 'S07-01', -2, 20, 'NoShow',        CAST(300000 AS DECIMAL(18,2)))
    ) v(MaDatSan, MaKH, MaSan, NgayLech, GioBatDau, TrangThai, TienThue)
    INNER JOIN dbo.KhachHang kh ON kh.MaKhachHang = v.MaKH
    INNER JOIN dbo.SanBong sb ON sb.MaSan = v.MaSan
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DatSan x WHERE x.MaDatSan = v.MaDatSan);

    /* 6. Đặt cọc */
    INSERT INTO dbo.DatCoc(DatSanId, SoTienPhaiThu, HanThanhToan, TrangThai)
    SELECT
        ds.DatSanId,
        ds.TienThueSnapshot * ds.TyLeDatCocSnapshot / 100.0,
        DATEADD(MINUTE, 15, TODATETIMEOFFSET(ds.NgayTao, @Offset)),
        CASE ds.TrangThai
            WHEN 'Completed' THEN 'Paid'
            WHEN 'Confirmed' THEN 'Paid'
            WHEN 'PendingDeposit' THEN 'Unpaid'
            WHEN 'Cancelled' THEN 'Refunded'
            WHEN 'NoShow' THEN 'Forfeited'
        END
    FROM dbo.DatSan ds
    WHERE ds.MaDatSan LIKE 'DEMO-DS-%'
      AND NOT EXISTS (SELECT 1 FROM dbo.DatCoc x WHERE x.DatSanId = ds.DatSanId);

    /* 7. Thanh toán cọc - có một giao dịch chờ đối soát để kiểm thử trạng thái. */
    INSERT INTO dbo.GiaoDichThanhToan
        (MaGiaoDich, SoTien, PhuongThuc, TrangThai, ThoiDiem, MaThamChieuNganHang)
    SELECT
        'DEMO-GD-COC-' + RIGHT(ds.MaDatSan, 3),
        dc.SoTienPhaiThu,
        'BankTransfer',
        CASE WHEN ds.MaDatSan = 'DEMO-DS-004' THEN 'PendingReconciliation' ELSE 'Succeeded' END,
        ds.BatDau,
        'DEMO-BANK-COC-' + RIGHT(ds.MaDatSan, 3)
    FROM dbo.DatSan ds
    INNER JOIN dbo.DatCoc dc ON dc.DatSanId = ds.DatSanId
    WHERE ds.MaDatSan LIKE 'DEMO-DS-%'
      AND ds.TrangThai IN ('Completed', 'Confirmed')
      AND NOT EXISTS (
          SELECT 1 FROM dbo.GiaoDichThanhToan x
          WHERE x.MaGiaoDich = 'DEMO-GD-COC-' + RIGHT(ds.MaDatSan, 3)
      );

    INSERT INTO dbo.ThanhToanDatCoc(GiaoDichThanhToanId, DatCocId)
    SELECT gd.GiaoDichThanhToanId, dc.DatCocId
    FROM dbo.DatSan ds
    INNER JOIN dbo.DatCoc dc ON dc.DatSanId = ds.DatSanId
    INNER JOIN dbo.GiaoDichThanhToan gd
        ON gd.MaGiaoDich = 'DEMO-GD-COC-' + RIGHT(ds.MaDatSan, 3)
    WHERE ds.MaDatSan LIKE 'DEMO-DS-%'
      AND NOT EXISTS (
          SELECT 1 FROM dbo.ThanhToanDatCoc x
          WHERE x.GiaoDichThanhToanId = gd.GiaoDichThanhToanId
      );

    /* 8. Phiên sử dụng cho booking hoàn thành */
    INSERT INTO dbo.PhienSuDung
    (
        SanBongId, DatSanId, BuoiGoiSanId, BuoiBuId,
        BatDauThucTe, KetThucThucTe, TrangThai
    )
    SELECT
        ds.SanBongId, ds.DatSanId, NULL, NULL,
        ds.BatDau, ds.KetThuc, 'Completed'
    FROM dbo.DatSan ds
    WHERE ds.MaDatSan LIKE 'DEMO-DS-%'
      AND ds.TrangThai = 'Completed'
      AND NOT EXISTS (SELECT 1 FROM dbo.PhienSuDung x WHERE x.DatSanId = ds.DatSanId);

    /* 9. Hóa đơn */
    INSERT INTO dbo.HoaDon(MaHoaDon, PhienSuDungId, TongTien, TrangThai, NgayLap)
    SELECT
        'DEMO-HD-' + RIGHT(ds.MaDatSan, 3),
        ps.PhienSuDungId,
        v.TongTien,
        'Paid',
        ds.KetThuc
    FROM dbo.DatSan ds
    INNER JOIN dbo.PhienSuDung ps ON ps.DatSanId = ds.DatSanId
    INNER JOIN (VALUES
        ('DEMO-DS-001', CAST(240000 AS DECIMAL(18,2))),
        ('DEMO-DS-002', CAST(340000 AS DECIMAL(18,2))),
        ('DEMO-DS-003', CAST(280000 AS DECIMAL(18,2))),
        ('DEMO-DS-004', CAST(380000 AS DECIMAL(18,2)))
    ) v(MaDatSan, TongTien) ON v.MaDatSan = ds.MaDatSan
    WHERE NOT EXISTS (SELECT 1 FROM dbo.HoaDon x WHERE x.MaHoaDon = 'DEMO-HD-' + RIGHT(ds.MaDatSan, 3));

    /* 10. Chi tiết hóa đơn */
    INSERT INTO dbo.ChiTietHoaDon(HoaDonId, LoaiDong, MoTa, SoLuong, DonGia)
    SELECT h.HoaDonId, 'PitchRental', N'Tiền thuê sân bóng', 1, ds.TienThueSnapshot
    FROM dbo.HoaDon h
    INNER JOIN dbo.PhienSuDung ps ON ps.PhienSuDungId = h.PhienSuDungId
    INNER JOIN dbo.DatSan ds ON ds.DatSanId = ps.DatSanId
    WHERE h.MaHoaDon LIKE 'DEMO-HD-%'
      AND NOT EXISTS (
          SELECT 1 FROM dbo.ChiTietHoaDon x
          WHERE x.HoaDonId = h.HoaDonId AND x.LoaiDong = 'PitchRental'
      );

    INSERT INTO dbo.ChiTietHoaDon(HoaDonId, LoaiDong, MoTa, SoLuong, DonGia)
    SELECT h.HoaDonId, 'Service', N'Nước suối chai 500ml', v.SoLuong, 8000
    FROM dbo.HoaDon h
    INNER JOIN (VALUES
        ('DEMO-HD-001', CAST(5 AS DECIMAL(18,3))),
        ('DEMO-HD-002', CAST(5 AS DECIMAL(18,3))),
        ('DEMO-HD-003', CAST(10 AS DECIMAL(18,3))),
        ('DEMO-HD-004', CAST(10 AS DECIMAL(18,3)))
    ) v(MaHoaDon, SoLuong) ON v.MaHoaDon = h.MaHoaDon
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.ChiTietHoaDon x
        WHERE x.HoaDonId = h.HoaDonId AND x.LoaiDong = 'Service'
    );

    /* 11. Thanh toán hóa đơn */
    INSERT INTO dbo.GiaoDichThanhToan
        (MaGiaoDich, SoTien, PhuongThuc, TrangThai, ThoiDiem, MaThamChieuNganHang)
    SELECT
        'DEMO-GD-HD-' + RIGHT(h.MaHoaDon, 3),
        h.TongTien,
        'BankTransfer',
        'Succeeded',
        h.NgayLap,
        'DEMO-BANK-HD-' + RIGHT(h.MaHoaDon, 3)
    FROM dbo.HoaDon h
    WHERE h.MaHoaDon LIKE 'DEMO-HD-%'
      AND NOT EXISTS (
          SELECT 1 FROM dbo.GiaoDichThanhToan x
          WHERE x.MaGiaoDich = 'DEMO-GD-HD-' + RIGHT(h.MaHoaDon, 3)
      );

    INSERT INTO dbo.ThanhToanHoaDon(GiaoDichThanhToanId, HoaDonId)
    SELECT gd.GiaoDichThanhToanId, h.HoaDonId
    FROM dbo.HoaDon h
    INNER JOIN dbo.GiaoDichThanhToan gd
        ON gd.MaGiaoDich = 'DEMO-GD-HD-' + RIGHT(h.MaHoaDon, 3)
    WHERE h.MaHoaDon LIKE 'DEMO-HD-%'
      AND NOT EXISTS (
          SELECT 1 FROM dbo.ThanhToanHoaDon x
          WHERE x.GiaoDichThanhToanId = gd.GiaoDichThanhToanId
      );

    /* 12. Dịch vụ và tồn kho mẫu */
    IF EXISTS (SELECT 1 FROM dbo.SanPham WHERE MaSanPham = 'WATER-500')
    BEGIN
        DECLARE @WaterId BIGINT =
            (SELECT SanPhamId FROM dbo.SanPham WHERE MaSanPham = 'WATER-500');

        IF NOT EXISTS (SELECT 1 FROM dbo.TonKho WHERE SanPhamId = @WaterId)
        BEGIN
            INSERT INTO dbo.TonKho(SanPhamId, SoLuongTon, GiaVonBinhQuan)
            VALUES (@WaterId, 133, 5060);
        END;

        IF NOT EXISTS (SELECT 1 FROM dbo.BienDongKho WHERE ThamChieu = N'DEMO-KHO-NHAP-001')
            INSERT INTO dbo.BienDongKho(SanPhamId, LoaiBienDong, SoLuong, DonGiaVon, ThamChieu, ThoiDiem)
            VALUES (@WaterId, 'Import', 100, 5000, N'DEMO-KHO-NHAP-001', DATEADD(DAY, -7, @NowLocal));

        IF NOT EXISTS (SELECT 1 FROM dbo.BienDongKho WHERE ThamChieu = N'DEMO-KHO-BAN-001')
            INSERT INTO dbo.BienDongKho(SanPhamId, LoaiBienDong, SoLuong, DonGiaVon, ThamChieu, ThoiDiem)
            VALUES (@WaterId, 'Sale', -15, 5000, N'DEMO-KHO-BAN-001', DATEADD(DAY, -5, @NowLocal));

        IF NOT EXISTS (SELECT 1 FROM dbo.BienDongKho WHERE ThamChieu = N'DEMO-KHO-NHAP-002')
            INSERT INTO dbo.BienDongKho(SanPhamId, LoaiBienDong, SoLuong, DonGiaVon, ThamChieu, ThoiDiem)
            VALUES (@WaterId, 'Import', 50, 5200, N'DEMO-KHO-NHAP-002', DATEADD(DAY, -3, @NowLocal));

        IF NOT EXISTS (SELECT 1 FROM dbo.BienDongKho WHERE ThamChieu = N'DEMO-KHO-HUY-001')
            INSERT INTO dbo.BienDongKho(SanPhamId, LoaiBienDong, SoLuong, DonGiaVon, ThamChieu, ThoiDiem)
            VALUES (@WaterId, 'Waste', -2, 5200, N'DEMO-KHO-HUY-001', DATEADD(DAY, -1, @NowLocal));
    END;

    /* 13. Phiên ca mẫu */
    INSERT INTO dbo.PhienCa(CaLamViecId, BatDau, KetThuc, TrangThai)
    SELECT
        c.CaLamViecId,
        TODATETIMEOFFSET(DATEADD(HOUR, DATEDIFF(HOUR, CAST('00:00' AS TIME), c.GioBatDau),
            CONVERT(DATETIME2(0), DATEADD(DAY, -v.NgayLech, @Today))), @Offset),
        CASE WHEN v.TrangThai = 'Closed'
             THEN TODATETIMEOFFSET(DATEADD(HOUR, DATEDIFF(HOUR, CAST('00:00' AS TIME), c.GioKetThuc),
                 CONVERT(DATETIME2(0), DATEADD(DAY, -v.NgayLech, @Today))), @Offset)
             ELSE NULL END,
        v.TrangThai
    FROM (VALUES
        ('DEMO-CA-SANG', 3, 'Closed'),
        ('DEMO-CA-CHIEU', 2, 'Closed'),
        ('DEMO-CA-TOI', 1, 'Closed'),
        ('DEMO-CA-SANG', 0, 'Open')
    ) v(MaCa, NgayLech, TrangThai)
    INNER JOIN dbo.CaLamViec c ON c.MaCa = v.MaCa
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.PhienCa p
        WHERE p.CaLamViecId = c.CaLamViecId
          AND CONVERT(DATE, p.BatDau) = DATEADD(DAY, -v.NgayLech, @Today)
          AND p.TrangThai = v.TrangThai
    );

    COMMIT TRANSACTION;
    PRINT N'Đã tạo cấu trúc database và bổ sung dữ liệu DEMO thành công.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

/* ============================================================
   KIỂM TRA NHANH DỮ LIỆU DEMO
   ============================================================ */

SELECT N'Khách hàng' AS NhomDuLieu, COUNT(*) AS SoLuong
FROM dbo.KhachHang WHERE MaKhachHang LIKE 'DEMO-KH-%'
UNION ALL
SELECT N'Nhân viên', COUNT(*)
FROM dbo.NhanVien WHERE MaNhanVien LIKE 'DEMO-NV-%'
UNION ALL
SELECT N'Đặt sân', COUNT(*)
FROM dbo.DatSan WHERE MaDatSan LIKE 'DEMO-DS-%'
UNION ALL
SELECT N'Đặt cọc', COUNT(*)
FROM dbo.DatCoc dc INNER JOIN dbo.DatSan ds ON ds.DatSanId = dc.DatSanId
WHERE ds.MaDatSan LIKE 'DEMO-DS-%'
UNION ALL
SELECT N'Phiên sử dụng', COUNT(*)
FROM dbo.PhienSuDung ps INNER JOIN dbo.DatSan ds ON ds.DatSanId = ps.DatSanId
WHERE ds.MaDatSan LIKE 'DEMO-DS-%'
UNION ALL
SELECT N'Hóa đơn', COUNT(*)
FROM dbo.HoaDon WHERE MaHoaDon LIKE 'DEMO-HD-%'
UNION ALL
SELECT N'Biến động kho', COUNT(*)
FROM dbo.BienDongKho WHERE ThamChieu LIKE N'DEMO-KHO-%'
UNION ALL
SELECT N'Phiên ca', COUNT(*)
FROM dbo.PhienCa p INNER JOIN dbo.CaLamViec c ON c.CaLamViecId = p.CaLamViecId
WHERE c.MaCa LIKE 'DEMO-CA-%';
GO
