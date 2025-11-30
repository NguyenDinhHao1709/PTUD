-- Script cập nhật cơ sở dữ liệu cho các chức năng mới

-- 1. Bảng Học Phí
CREATE TABLE IF NOT EXISTS HocPhi (
    MaHocPhi INT AUTO_INCREMENT PRIMARY KEY,
    MaHS VARCHAR(20) NOT NULL,
    SoTien DECIMAL(15, 0) NOT NULL,
    TrangThai VARCHAR(50) DEFAULT 'Chưa đóng', -- 'Chưa đóng', 'Đã đóng'
    NamHoc VARCHAR(20),
    HocKy INT,
    HanDong DATE,
    NgayDong DATETIME,
    FOREIGN KEY (MaHS) REFERENCES HocSinh(MaHocSinh)
);

-- 2. Bảng Đơn Xin Phép
CREATE TABLE IF NOT EXISTS DonXinPhep (
    MaDon INT AUTO_INCREMENT PRIMARY KEY,
    MaHS VARCHAR(20) NOT NULL,
    TuNgay DATE NOT NULL,
    DenNgay DATE NOT NULL,
    LyDo TEXT,
    TrangThai VARCHAR(50) DEFAULT 'Chờ duyệt', -- 'Chờ duyệt', 'Đã duyệt', 'Từ chối'
    NgayTao DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (MaHS) REFERENCES HocSinh(MaHocSinh)
);

-- 3. Bảng Kết Quả Học Tập (Tổng kết)
CREATE TABLE IF NOT EXISTS KetQuaHocTap (
    MaKQ INT AUTO_INCREMENT PRIMARY KEY,
    MaHS VARCHAR(20) NOT NULL,
    NamHoc VARCHAR(20),
    HocKy INT,
    HanhKiem VARCHAR(50),
    HocLuc VARCHAR(50),
    DTB_HocKy FLOAT,
    FOREIGN KEY (MaHS) REFERENCES HocSinh(MaHocSinh)
);

-- 4. Cập nhật bảng HocSinh
-- Chạy lệnh này nếu cột chưa tồn tại:
-- ALTER TABLE HocSinh ADD COLUMN TrangThaiNhapHoc VARCHAR(50) DEFAULT 'Chưa xác nhận';
-- ALTER TABLE HocSinh ADD COLUMN Khoi VARCHAR(50);

-- 5. Dữ liệu mẫu (Optional)
-- INSERT INTO HocPhi (MaHS, SoTien, TrangThai, NamHoc, HocKy, HanDong) VALUES ('HS001', 2000000, 'Chưa đóng', '2023-2024', 1, '2023-12-31');
-- INSERT INTO KetQuaHocTap (MaHS, NamHoc, HocKy, HanhKiem, HocLuc, DTB_HocKy) VALUES ('HS001', '2023-2024', 1, 'Tốt', 'Giỏi', 8.5);
