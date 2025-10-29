class DiemMonHocViewModel {
  final String maMonHoc;
  final String tenMonHoc;
  final int soTinChi;
  final double diemChuyenCan;
  final double diemCuoiKy;
  final double diemTongKet;
  final String diemChu;
  final double diemHe4;

  DiemMonHocViewModel({
    required this.maMonHoc,
    required this.tenMonHoc,
    required this.soTinChi,
    required this.diemChuyenCan,
    required this.diemCuoiKy,
    required this.diemTongKet,
    required this.diemChu,
    required this.diemHe4,
  });

  factory DiemMonHocViewModel.fromJson(Map<String, dynamic> json) {
    return DiemMonHocViewModel(
      maMonHoc: json['maMonHoc'],
      tenMonHoc: json['tenMonHoc'],
      soTinChi: json['soTinChi'],
      diemChuyenCan: (json['diemChuyenCan'] ?? 0).toDouble(),
      diemCuoiKy: (json['diemCuoiKy'] ?? 0).toDouble(),
      diemTongKet: (json['diemTongKet'] ?? 0).toDouble(),
      diemChu: json['diemChu'] ?? '',
      diemHe4: (json['diemHe4'] ?? 0).toDouble(),
    );
  }
}

class DiemHocKyViewModel {
  final int hocKyId;
  final String tenHocKy;
  final String ngayBatDau;
  final List<DiemMonHocViewModel> diems;

  // Thêm các trường tổng kết nếu cần (optional)

  DiemHocKyViewModel({
    required this.hocKyId,
    required this.tenHocKy,
    required this.ngayBatDau,
    required this.diems,
  });

  factory DiemHocKyViewModel.fromJson(Map<String, dynamic> json) {
    var diemsList = json['diems'] as List? ?? [];
    return DiemHocKyViewModel(
      hocKyId: json['hocKyId'],
      tenHocKy: json['tenHocKy'],
      ngayBatDau: json['ngayBatDau'],
      diems: diemsList.map((e) => DiemMonHocViewModel.fromJson(e)).toList(),
    );
  }
}

class TichLuyHocKyViewModel {
  final String tenHocKy;
  final double diemTBHocKy;
  final double diemTBTichLuy;
  final int tinChiDat;
  final int tongTinChiTichLuy;

  TichLuyHocKyViewModel({
    required this.tenHocKy,
    required this.diemTBHocKy,
    required this.diemTBTichLuy,
    required this.tinChiDat,
    required this.tongTinChiTichLuy,
  });

  factory TichLuyHocKyViewModel.fromJson(Map<String, dynamic> json) {
    return TichLuyHocKyViewModel(
      tenHocKy: json['tenHocKy'],
      diemTBHocKy: (json['diemTBHocKy'] ?? 0).toDouble(),
      diemTBTichLuy: (json['diemTBTichLuy'] ?? 0).toDouble(),
      tinChiDat: json['tinChiDat'],
      tongTinChiTichLuy: json['tongTinChiTichLuy'],
    );
  }
}

class DiemSinhVienResponse {
  final bool result;
  final int code;
  final String message;
  final int soLuong;
  final List<DiemHocKyViewModel> data;
  final int tongTinChiTichLuy;
  final int tongTinChiDat;
  final String diemTBTichLuy;
  final List<TichLuyHocKyViewModel> tichLuyList;

  DiemSinhVienResponse({
    required this.result,
    required this.code,
    required this.message,
    required this.soLuong,
    required this.data,
    required this.tongTinChiTichLuy,
    required this.tongTinChiDat,
    required this.diemTBTichLuy,
    required this.tichLuyList,
  });

  factory DiemSinhVienResponse.fromJson(Map<String, dynamic> json) {
    var dataList = json['data'] as List? ?? [];
    var tichLuyList = json['tichLuyList'] as List? ?? [];
    return DiemSinhVienResponse(
      result: json['result'],
      code: json['code'],
      message: json['message'],
      soLuong: json['soLuong'],
      data: dataList.map((e) => DiemHocKyViewModel.fromJson(e)).toList(),
      tongTinChiTichLuy: json['tongTinChiTichLuy'],
      tongTinChiDat: json['tongTinChiDat'],
      diemTBTichLuy: json['diemTBTichLuy'] ?? '',
      tichLuyList: tichLuyList.map((e) => TichLuyHocKyViewModel.fromJson(e)).toList(),
    );
  }
}
