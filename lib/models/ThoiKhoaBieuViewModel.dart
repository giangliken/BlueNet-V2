class ThoiKhoaBieuViewModel {
  final String mssv;
  final String maLopHocPhan;
  final String tenLopHocPhan;
  final String maMonHoc;
  final String tenMonHoc;
  final String tenGiangVien;
  final String maPhongHoc;
  final int thu;
  final String gioBatDau;
  final String gioKetThuc;
  final DateTime ngayBatDau;
  final DateTime ngayKetThuc;

  ThoiKhoaBieuViewModel({
    required this.mssv,
    required this.maLopHocPhan,
    required this.tenLopHocPhan,
    required this.maMonHoc,
    required this.tenMonHoc,
    required this.tenGiangVien,
    required this.maPhongHoc,
    required this.thu,
    required this.gioBatDau,
    required this.gioKetThuc,
    required this.ngayBatDau,
    required this.ngayKetThuc,
  });

  factory ThoiKhoaBieuViewModel.fromJson(Map<String, dynamic> json) {
    return ThoiKhoaBieuViewModel(
      mssv: json['mssv'],
      maLopHocPhan: json['maLopHocPhan'],
      tenLopHocPhan: json['tenLopHocPhan'],
      maMonHoc: json['maMonHoc'],
      tenMonHoc: json['tenMonHoc'],
      tenGiangVien: json['tenGiangVien'],
      maPhongHoc: json['maPhongHoc'],
      thu: json['thu'],
      gioBatDau: json['gioBatDau'],
      gioKetThuc: json['gioKetThuc'],
      ngayBatDau: DateTime.parse(json['ngayBatDau']),
      ngayKetThuc: DateTime.parse(json['ngayKetThuc']),
    );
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
