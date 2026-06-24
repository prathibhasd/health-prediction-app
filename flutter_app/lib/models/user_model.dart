/// Models for the User Management module.

// ── RoleModel ─────────────────────────────────────────────────────────────────
class RoleModel {
  final int    id;
  final String name;

  const RoleModel({required this.id, required this.name});

  factory RoleModel.fromJson(Map<String, dynamic> j) => RoleModel(
        id:   (j['id'] as num).toInt(),
        name: j['name']?.toString() ?? '',
      );

  @override
  String toString() => name;
}

// ── CountryModel ──────────────────────────────────────────────────────────────
class CountryModel {
  final int     id;
  final String  name;
  final String? code;

  const CountryModel({required this.id, required this.name, this.code});

  factory CountryModel.fromJson(Map<String, dynamic> j) => CountryModel(
        id:   (j['id'] as num).toInt(),
        name: j['name']?.toString() ?? '',
        code: j['code']?.toString(),
      );

  @override
  String toString() => name;
}

// ── UserModel ─────────────────────────────────────────────────────────────────
class UserModel {
  final int     id;
  final String  name;
  final String? email;
  final String? username;
  final int?    entityId;
  final String? entityName;
  final int?    roleId;
  final String? roleName;
  final String? gender;
  final String? mobile;
  final DateTime? dateOfBirth;
  final String? panId;
  final String? aadharId;
  final int     accountStatus;
  final int?    countryId;
  final String? countryName;
  final int?    stateId;
  final String? stateName;
  final int?    cityId;
  final String? cityName;
  final String? pinCode;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? profilePic;
  final DateTime? createdAt;

  const UserModel({
    required this.id,
    required this.name,
    this.email,
    this.username,
    this.entityId,
    this.entityName,
    this.roleId,
    this.roleName,
    this.gender,
    this.mobile,
    this.dateOfBirth,
    this.panId,
    this.aadharId,
    this.accountStatus = 1,
    this.countryId,
    this.countryName,
    this.stateId,
    this.stateName,
    this.cityId,
    this.cityName,
    this.pinCode,
    this.address,
    this.latitude,
    this.longitude,
    this.profilePic,
    this.createdAt,
  });

  bool get isActive => accountStatus == 1;

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id:           (j['id'] as num).toInt(),
        name:         j['name']?.toString() ?? '',
        email:        j['email']?.toString(),
        username:     j['username']?.toString(),
        entityId:     (j['entity_id'] as num?)?.toInt(),
        entityName:   j['entity_name']?.toString(),
        roleId:       (j['role_id'] as num?)?.toInt(),
        roleName:     j['role_name']?.toString(),
        gender:       j['gender']?.toString(),
        mobile:       j['mobile']?.toString(),
        dateOfBirth:  j['date_of_birth'] != null
            ? DateTime.tryParse(j['date_of_birth'].toString())
            : null,
        panId:        j['pan_id']?.toString(),
        aadharId:     j['aadhar_id']?.toString(),
        accountStatus: (j['account_status'] as num?)?.toInt() ?? 1,
        countryId:    (j['country_id'] as num?)?.toInt(),
        countryName:  j['country_name']?.toString(),
        stateId:      (j['state_id'] as num?)?.toInt(),
        stateName:    j['state_name']?.toString(),
        cityId:       (j['city_id'] as num?)?.toInt(),
        cityName:     j['city_name']?.toString(),
        pinCode:      j['pin_code']?.toString(),
        address:      j['address']?.toString(),
        latitude:     j['latitude']  != null
            ? double.tryParse(j['latitude'].toString())  : null,
        longitude:    j['longitude'] != null
            ? double.tryParse(j['longitude'].toString()) : null,
        profilePic:   j['profile_pic']?.toString(),
        createdAt:    j['created_at'] != null
            ? DateTime.tryParse(j['created_at'].toString())
            : null,
      );
}
