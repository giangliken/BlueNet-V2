class ThoiKhoaBieuViewModel {
  final String maLopHocPhan;
  final String tenLopHocPhan;
  final String maMonHoc;
  final String tenMonHoc;
  final String tenGiangVien;
  final String maPhongHoc;
  final DateTime ngayHoc;
  final String gioBatDau;
  final String gioKetThuc;
  final int tietBatDau;
  final int soTiet;
  final DateTime ngayBatDau;
  final DateTime ngayKetThuc;

  String get thuStr {
    if (ngayHoc.weekday == DateTime.sunday) {
      return "Chủ nhật";
    } else {
      return "Thứ ${ngayHoc.weekday + 1}";
    }
  }


  ThoiKhoaBieuViewModel({
    required this.maLopHocPhan,
    required this.tenLopHocPhan,
    required this.maMonHoc,
    required this.tenMonHoc,
    required this.tenGiangVien,
    required this.maPhongHoc,
    required this.ngayHoc,
    required this.gioBatDau,
    required this.gioKetThuc,
    required this.tietBatDau,
    required this.soTiet,
    required this.ngayBatDau,
    required this.ngayKetThuc,
  });

  factory ThoiKhoaBieuViewModel.fromJson(Map<String, dynamic> json) {
    return ThoiKhoaBieuViewModel(
      maLopHocPhan: json['maLopHocPhan'],
      tenLopHocPhan: json['tenLopHocPhan'],
      maMonHoc: json['maMonHoc'],
      tenMonHoc: json['tenMonHoc'],
      tenGiangVien: json['tenGiangVien'],
      maPhongHoc: json['maPhongHoc'],
      ngayHoc: DateTime.parse(json['ngayHoc']),
      gioBatDau: json['gioBatDau'],
      gioKetThuc: json['gioKetThuc'],
      tietBatDau: json['tietBatDau'],
      soTiet: json['soTiet'],
      ngayBatDau: DateTime.parse(json['ngayBatDau']),
      ngayKetThuc: DateTime.parse(json['ngayKetThuc']),
    );
  }
  int get thu {
    return ngayHoc.weekday == DateTime.sunday ? 8 : ngayHoc.weekday + 1;
  }
}


class ThoiKhoaBieuResponse {
  final bool result;
  final int code;
  final String message;
  final int soluong;
  final List<ThoiKhoaBieuViewModel> data;

  ThoiKhoaBieuResponse({
    required this.result,
    required this.code,
    required this.message,
    required this.soluong,
    required this.data,
  });

  factory ThoiKhoaBieuResponse.fromJson(Map<String, dynamic> json) {
    return ThoiKhoaBieuResponse(
      result: json['result'],
      code: json['code'],
      message: json['message'],
      soluong: json['soluong'],
      data: (json['data'] as List)
          .map((e) => ThoiKhoaBieuViewModel.fromJson(e))
          .toList(),
    );
  }
}

