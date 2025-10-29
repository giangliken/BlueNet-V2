class MonHoc {
  final String maMonHoc;
  final String tenMonHoc;
  final int soTinChi;
  final int lopHocPhanId;
  final String maLopHocPhan;

  MonHoc({
    required this.maMonHoc,
    required this.tenMonHoc,
    required this.soTinChi,
    required this.lopHocPhanId,
    required this.maLopHocPhan,
  });

  factory MonHoc.fromJson(Map<String, dynamic> json) {
    return MonHoc(
      maMonHoc: json['maMonHoc'],
      tenMonHoc: json['tenMonHoc'],
      soTinChi: json['soTinChi'],
      lopHocPhanId: json['lopHocPhanId'],
      maLopHocPhan: json['maLopHocPhan'],
    );
  }
}

class HocKy {
  final int hocKyId;
  final String tenHocKy;
  final DateTime ngayBatDau;
  final List<MonHoc> danhSachMon;

  HocKy({
    required this.hocKyId,
    required this.tenHocKy,
    required this.ngayBatDau,
    required this.danhSachMon,
  });

  factory HocKy.fromJson(Map<String, dynamic> json) {
    return HocKy(
      hocKyId: json['hocKyId'],
      tenHocKy: json['tenHocKy'],
      ngayBatDau: DateTime.parse(json['ngayBatDau']),
      danhSachMon: (json['danhSachMon'] as List<dynamic>)
          .map((e) => MonHoc.fromJson(e))
          .toList(),
    );
  }
}

class LopHocPhanResponse {
  final bool result;
  final int code;
  final String message;
  final int soluongHocKy;
  final List<HocKy> data;

  LopHocPhanResponse({
    required this.result,
    required this.code,
    required this.message,
    required this.soluongHocKy,
    required this.data,
  });

  factory LopHocPhanResponse.fromJson(Map<String, dynamic> json) {
    return LopHocPhanResponse(
      result: json['result'],
      code: json['code'],
      message: json['message'],
      soluongHocKy: json['soluongHocKy'],
      data: (json['data'] as List<dynamic>)
          .map((e) => HocKy.fromJson(e))
          .toList(),
    );
  }
}


