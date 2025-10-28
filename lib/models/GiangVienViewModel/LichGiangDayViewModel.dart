class LichGiangDayViewModel {
  final String maLopHocPhan;
  final String maMonHoc;
  final String tenMonHoc;
  final String maPhongHoc;
  final DateTime? ngay;
  final String gioBatDau;
  final String gioKetThuc;
  final DateTime? ngayBatDau;
  final DateTime? ngayKetThuc;
  final int tietBatDau;
  final int soTiet;
  final int soLuongSinhVien;

  LichGiangDayViewModel({
    required this.maLopHocPhan,
    required this.maMonHoc,
    required this.tenMonHoc,
    required this.maPhongHoc,
    required this.ngay,
    required this.gioBatDau,
    required this.gioKetThuc,
    required this.ngayBatDau,
    required this.ngayKetThuc,
    required this.tietBatDau,
    required this.soTiet,
    required this.soLuongSinhVien,
  });

  factory LichGiangDayViewModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(String? value) {
      if (value == null || value.isEmpty) return null;
      try {
        return DateTime.parse(value);
      } catch (_) {
        return null;
      }
    }

    return LichGiangDayViewModel(
      maLopHocPhan: json['maLopHocPhan'] ?? '',
      maMonHoc: json['maMonHoc'] ?? '',
      tenMonHoc: json['tenMonHoc'] ?? '',
      maPhongHoc: json['maPhongHoc'] ?? '',
      ngay: parseDate(json['ngay']),
      gioBatDau: json['gioBatDau'] ?? '',
      gioKetThuc: json['gioKetThuc'] ?? '',
      ngayBatDau: parseDate(json['ngayBatDau']),
      ngayKetThuc: parseDate(json['ngayKetThuc']),
      tietBatDau: (json['tietBatDau'] is int)
          ? json['tietBatDau']
          : int.tryParse(json['tietBatDau']?.toString() ?? '0') ?? 0,
      soTiet: (json['soTiet'] is int)
          ? json['soTiet']
          : int.tryParse(json['soTiet']?.toString() ?? '0') ?? 0,
      soLuongSinhVien: (json['soLuongSinhVien'] is int)
          ? json['soLuongSinhVien']
          : int.tryParse(json['soLuongSinhVien']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'maLopHocPhan': maLopHocPhan,
    'maMonHoc': maMonHoc,
    'tenMonHoc': tenMonHoc,
    'maPhongHoc': maPhongHoc,
    'ngay': ngay?.toIso8601String(),
    'gioBatDau': gioBatDau,
    'gioKetThuc': gioKetThuc,
    'ngayBatDau': ngayBatDau?.toIso8601String(),
    'ngayKetThuc': ngayKetThuc?.toIso8601String(),
    'tietBatDau': tietBatDau,
    'soTiet': soTiet,
    'soLuongSinhVien': soLuongSinhVien,
  };
}
class LichGiangDayResponse {
  final bool status;
  final String message;
  final List<LichGiangDayViewModel> data;

  LichGiangDayResponse({
    required this.status,
    required this.message,
    required this.data,
  });

  factory LichGiangDayResponse.fromJson(Map<String, dynamic> json) {
    return LichGiangDayResponse(
      status: json['status'] ?? false,
      message: json['message'] ?? '',
      data: (json['data'] as List<dynamic>?)
          ?.map((e) => LichGiangDayViewModel.fromJson(e))
          .toList() ??
          [],
    );
  }
}
