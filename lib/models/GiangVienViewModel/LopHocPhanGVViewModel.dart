DateTime _gvParseDate(dynamic v) {
  if (v == null) return DateTime.fromMillisecondsSinceEpoch(0);
  if (v is DateTime) return v;
  if (v is int) {
    if (v < 100000000000) return DateTime.fromMillisecondsSinceEpoch(v * 1000);
    return DateTime.fromMillisecondsSinceEpoch(v);
  }
  if (v is String) {
    final s = v.trim();
    if (s.isEmpty) return DateTime.fromMillisecondsSinceEpoch(0);
    final m = RegExp(r'\/Date\((\-?\d+)\)\/').firstMatch(s);
    if (m != null) {
      final ms = int.tryParse(m.group(1)!);
      if (ms != null) return DateTime.fromMillisecondsSinceEpoch(ms);
    }
    final iso = DateTime.tryParse(s);
    if (iso != null) return iso;
    final dm = RegExp(
      r'^(\d{1,2})[\/\-](\d{1,2})[\/\-](\d{4})(?:\s+(\d{1,2}):(\d{2})(?::(\d{2}))?)?$',
    ).firstMatch(s);
    if (dm != null) {
      final d = int.parse(dm.group(1)!);
      final mo = int.parse(dm.group(2)!);
      final y = int.parse(dm.group(3)!);
      final hh = dm.group(4) != null ? int.parse(dm.group(4)!) : 0;
      final mm = dm.group(5) != null ? int.parse(dm.group(5)!) : 0;
      final ss = dm.group(6) != null ? int.parse(dm.group(6)!) : 0;
      return DateTime(y, mo, d, hh, mm, ss);
    }
  }
  return DateTime.fromMillisecondsSinceEpoch(0);
}

class GVLopHocPhanListResponse {
  final bool result;
  final int code;
  final String message;
  final int? soLuong;
  final List<GVHocKyGroup> data;

  GVLopHocPhanListResponse({
    required this.result,
    required this.code,
    required this.message,
    required this.soLuong,
    required this.data,
  });

  factory GVLopHocPhanListResponse.fromJson(Map<String, dynamic> json) {
    final groups = (json['data'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map((e) => GVHocKyGroup.fromJson(e))
        .toList();

    return GVLopHocPhanListResponse(
      result: (json['result'] as bool?) ?? false,
      code: (json['code'] as num?)?.toInt() ?? 0,
      message: (json['message'] as String?) ?? '',
      soLuong: (json['soluong'] as num?)?.toInt(),
      data: groups,
    );
  }

  Map<String, dynamic> toJson() => {
    'result': result,
    'code': code,
    'message': message,
    'soluong': soLuong,
    'data': data.map((e) => e.toJson()).toList(),
  };

  int? latestHocKyId() {
    if (data.isEmpty) return null;
    final sorted = [...data]..sort((a, b) => b.ngayBatDau.compareTo(a.ngayBatDau));
    return sorted.first.hocKyId;
  }
}

class GVHocKyGroup {
  final int hocKyId;
  final String tenHocKy;
  final DateTime ngayBatDau;
  final List<GVLopHocPhanVM> lopHocPhans;

  const GVHocKyGroup({
    required this.hocKyId,
    required this.tenHocKy,
    required this.ngayBatDau,
    required this.lopHocPhans,
  });

  factory GVHocKyGroup.fromJson(Map<String, dynamic> json) => GVHocKyGroup(
    hocKyId: (json['hocKyId'] as num?)?.toInt() ?? 0,
    tenHocKy: (json['tenHocKy'] as String?) ?? '',
    ngayBatDau: _gvParseDate(json['ngayBatDau']),
    lopHocPhans: ((json['lopHocPhans'] as List?) ?? [])
        .whereType<Map<String, dynamic>>()
        .map((e) => GVLopHocPhanVM.fromJson(e))
        .toList(),
  );

  Map<String, dynamic> toJson() => {
    'hocKyId': hocKyId,
    'tenHocKy': tenHocKy,
    'ngayBatDau': ngayBatDau.toIso8601String(),
    'lopHocPhans': lopHocPhans.map((e) => e.toJson()).toList(),
  };
}

class GVTrangThaiVM {
  final int id;
  final String tenTrangThai;
  final String? moTa;
  final String? loaiTrangThai;

  const GVTrangThaiVM({
    required this.id,
    required this.tenTrangThai,
    this.moTa,
    this.loaiTrangThai,
  });

  factory GVTrangThaiVM.fromJson(Map<String, dynamic> json) => GVTrangThaiVM(
    id: (json['id'] as num?)?.toInt() ?? 0,
    tenTrangThai: (json['tenTrangThai'] as String?) ?? '',
    moTa: json['moTa'] as String?,
    loaiTrangThai: json['loaiTrangThai'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'tenTrangThai': tenTrangThai,
    'moTa': moTa,
    'loaiTrangThai': loaiTrangThai,
  };

  String get normalized => tenTrangThai.trim().toLowerCase();
  bool get isOpen => normalized == 'đang mở' || normalized == 'đang diễn ra';
}

class GVLopHocPhanVM {
  final int id;
  final String maLopHocPhan;
  final String? tenLopHocPhan;
  final String maMonHoc;
  final String tenMonHoc;
  final DateTime ngayBatDauLop;
  final DateTime ngayKetThucLop;
  final int? siSoThucTe;
  final GVTrangThaiVM? trangThai;
  final int? hocKyId;
  final String? tenHocKy;
  final DateTime? ngayBatDau;

  const GVLopHocPhanVM({
    required this.id,
    required this.maLopHocPhan,
    this.tenLopHocPhan,
    required this.maMonHoc,
    required this.tenMonHoc,
    required this.ngayBatDauLop,
    required this.ngayKetThucLop,
    this.siSoThucTe,
    this.trangThai,
    this.hocKyId,
    this.tenHocKy,
    this.ngayBatDau,
  });

  factory GVLopHocPhanVM.fromJson(Map<String, dynamic> json) => GVLopHocPhanVM(
    id: (json['id'] as num?)?.toInt() ?? 0,
    maLopHocPhan: (json['maLopHocPhan'] as String?) ?? '',
    tenLopHocPhan: json['tenLopHocPhan'] as String?,
    maMonHoc: (json['maMonHoc'] as String?) ?? '',
    tenMonHoc: (json['tenMonHoc'] as String?) ?? '',
    ngayBatDauLop: _gvParseDate(json['ngayBatDauLop']),
    ngayKetThucLop: _gvParseDate(json['ngayKetThucLop']),
    siSoThucTe: (json['siSoThucTe'] as num?)?.toInt(),
    trangThai: json['trangThai'] is Map<String, dynamic>
        ? GVTrangThaiVM.fromJson(json['trangThai'] as Map<String, dynamic>)
        : null,
    hocKyId: (json['hocKyId'] as num?)?.toInt(),
    tenHocKy: json['tenHocKy'] as String?,
    ngayBatDau:
    json['ngayBatDau'] != null ? _gvParseDate(json['ngayBatDau']) : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'maLopHocPhan': maLopHocPhan,
    'tenLopHocPhan': tenLopHocPhan,
    'maMonHoc': maMonHoc,
    'tenMonHoc': tenMonHoc,
    'ngayBatDauLop': ngayBatDauLop.toIso8601String(),
    'ngayKetThucLop': ngayKetThucLop.toIso8601String(),
    'siSoThucTe': siSoThucTe,
    'trangThai': trangThai?.toJson(),
    'hocKyId': hocKyId,
    'tenHocKy': tenHocKy,
    'ngayBatDau': ngayBatDau?.toIso8601String(),
  };
}

// ================= Buổi điểm danh (GV) =================
class GVBuoiDiemDanhVM {
  final int id;
  final DateTime ngay;
  final String? code;
  final DateTime? createdAt;
  final DateTime? expireAt;
  final String? ghiChu;
  final int? trangThaiId;

  GVBuoiDiemDanhVM({
    required this.id,
    required this.ngay,
    this.code,
    this.createdAt,
    this.expireAt,
    this.ghiChu,
    this.trangThaiId,
  });

  factory GVBuoiDiemDanhVM.fromJson(Map<String, dynamic> json) => GVBuoiDiemDanhVM(
    id: (json['id'] as num?)?.toInt() ?? 0,
    ngay: _gvParseDate(json['ngay']),
    code: json['code'] as String?,
    createdAt: json['createdAt'] != null ? _gvParseDate(json['createdAt']) : null,
    expireAt: json['expireAt'] != null ? _gvParseDate(json['expireAt']) : null,
    ghiChu: json['ghiChu'] as String?,
    trangThaiId: (json['trangThaiId'] as num?)?.toInt(),
  );
}

class GVBuoiDiemDanhListResponse {
  final bool result;
  final int code;
  final String message;
  final int? soluong;
  final List<GVBuoiDiemDanhVM> data;

  GVBuoiDiemDanhListResponse({
    required this.result,
    required this.code,
    required this.message,
    required this.soluong,
    required this.data,
  });

  factory GVBuoiDiemDanhListResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['data'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map((e) => GVBuoiDiemDanhVM.fromJson(e))
        .toList();
    return GVBuoiDiemDanhListResponse(
      result: (json['result'] as bool?) ?? false,
      code: (json['code'] as num?)?.toInt() ?? 0,
      message: (json['message'] as String?) ?? '',
      soluong: (json['soluong'] as num?)?.toInt(),
      data: list,
    );
  }
}
