class LichThiResponse {
  final bool result;
  final int code;
  final String message;
  final int soluong;
  final List<LichThiHocKy> data;

  LichThiResponse({
    required this.result,
    required this.code,
    required this.message,
    required this.soluong,
    required this.data,
  });

  factory LichThiResponse.fromJson(Map<String, dynamic> json) => LichThiResponse(
    result: json['result'] ?? false,
    code: json['code'] ?? 0,
    message: json['message'] ?? '',
    soluong: json['soluong'] ?? 0,
    data: (json['data'] as List?)
        ?.map((e) => LichThiHocKy.fromJson(e))
        .toList() ?? [],
  );
}

class LichThiHocKy {
  final int hocKyId;
  final String tenHocKy;
  final String ngayBatDau;
  final List<LichThiItem> lichThis;

  LichThiHocKy({
    required this.hocKyId,
    required this.tenHocKy,
    required this.ngayBatDau,
    required this.lichThis,
  });

  factory LichThiHocKy.fromJson(Map<String, dynamic> json) => LichThiHocKy(
    hocKyId: json['hocKyId'] ?? 0,
    tenHocKy: json['tenHocKy'] ?? "",
    ngayBatDau: json['ngayBatDau'] ?? "",
    lichThis: (json['lichThis'] as List?)
        ?.map((e) => LichThiItem.fromJson(e))
        .toList() ?? [],
  );
}

class LichThiItem {
  final String mssv;
  final int hocKyId;
  final String tenHocKy;
  final String ngayBatDau;
  final String maMonHoc;
  final String tenMonHoc;
  final String maLopHocPhan;
  final String tenLopHocPhan;
  final String ngayThi;
  final String gioBatDauThi;
  final String gioKetThucThi;
  final String maPhongHoc;
  final String hinhThucThi;
  final String tinhTrangLichThi;

  LichThiItem({
    required this.mssv,
    required this.hocKyId,
    required this.tenHocKy,
    required this.ngayBatDau,
    required this.maMonHoc,
    required this.tenMonHoc,
    required this.maLopHocPhan,
    required this.tenLopHocPhan,
    required this.ngayThi,
    required this.gioBatDauThi,
    required this.gioKetThucThi,
    required this.maPhongHoc,
    required this.hinhThucThi,
    required this.tinhTrangLichThi,
  });

  factory LichThiItem.fromJson(Map<String, dynamic> json) => LichThiItem(
    mssv: json['mssv'] ?? "",
    hocKyId: json['hocKyId'] ?? 0,
    tenHocKy: json['tenHocKy'] ?? "",
    ngayBatDau: json['ngayBatDau'] ?? "",
    maMonHoc: json['maMonHoc'] ?? "",
    tenMonHoc: json['tenMonHoc'] ?? "",
    maLopHocPhan: json['maLopHocPhan'] ?? "",
    tenLopHocPhan: json['tenLopHocPhan'] ?? "",
    ngayThi: json['ngayThi'] ?? "",
    gioBatDauThi: json['gioBatDauThi'] ?? "",
    gioKetThucThi: json['gioKetThucThi'] ?? "",
    maPhongHoc: json['maPhongHoc'] ?? "",
    hinhThucThi: json['hinhThucThi'] ?? "",
    tinhTrangLichThi: json['tinhTrangLichThi'] ?? "",
  );
}
