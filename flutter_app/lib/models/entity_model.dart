/// Models for the Entity Management module.

// ── EntityTypeModel ───────────────────────────────────────────────────────────
class EntityTypeModel {
  final int id;
  final String name;

  const EntityTypeModel({required this.id, required this.name});

  factory EntityTypeModel.fromJson(Map<String, dynamic> j) => EntityTypeModel(
        id:   (j['id'] as num).toInt(),
        name: j['name']?.toString() ?? '',
      );

  @override
  String toString() => name;
}

// ── ParentEntityModel ─────────────────────────────────────────────────────────
class ParentEntityModel {
  final int id;
  final String name;
  final String? entityTypeName;

  const ParentEntityModel({
    required this.id,
    required this.name,
    this.entityTypeName,
  });

  factory ParentEntityModel.fromJson(Map<String, dynamic> j) =>
      ParentEntityModel(
        id:             (j['id'] as num).toInt(),
        name:           j['name']?.toString() ?? '',
        entityTypeName: j['entity_type_name']?.toString(),
      );

  @override
  String toString() => name;
}

// ── EntityModel ───────────────────────────────────────────────────────────────

/// Blood Bank = type id 2, Warehouse = type id 3 → show parent entity field.
const _parentRequiredTypes = {2, 3};

class EntityModel {
  final int id;
  final String name;
  final int? entityTypeId;
  final String? entityTypeName;
  final int? parentEntityId;
  final String? parentEntityName;
  final String? entityLicenseNumber;
  final String? panId;
  final int? countryId;
  final int? stateId;
  final String? stateName;
  final int? cityId;
  final String? cityName;
  final String? address;
  final String? pincode;
  final String? faxNumber;
  final String? email;
  final String mobileNo;
  final String? bankAccountNumber;
  final String? ifscCode;
  final String? entityCustomerCareNo;
  final String? gstin;
  final String? billingAddress;
  final DateTime? licenseValidity;
  final double? latitude;
  final double? longitude;
  final int accountStatus;
  final String? manufacturerMarketing;
  final String? username;
  final String? logoUrl;
  final DateTime? createdAt;

  const EntityModel({
    required this.id,
    required this.name,
    this.entityTypeId,
    this.entityTypeName,
    this.parentEntityId,
    this.parentEntityName,
    this.entityLicenseNumber,
    this.panId,
    this.countryId,
    this.stateId,
    this.stateName,
    this.cityId,
    this.cityName,
    this.address,
    this.pincode,
    this.faxNumber,
    this.email,
    required this.mobileNo,
    this.bankAccountNumber,
    this.ifscCode,
    this.entityCustomerCareNo,
    this.gstin,
    this.billingAddress,
    this.licenseValidity,
    this.latitude,
    this.longitude,
    this.accountStatus = 1,
    this.manufacturerMarketing,
    this.username,
    this.logoUrl,
    this.createdAt,
  });

  bool get isActive => accountStatus == 1;

  /// True when entity type requires a parent (Blood Bank or Warehouse).
  bool get requiresParent =>
      entityTypeId != null && _parentRequiredTypes.contains(entityTypeId);

  factory EntityModel.fromJson(Map<String, dynamic> j) => EntityModel(
        id:                   (j['id'] as num).toInt(),
        name:                 j['name']?.toString() ?? '',
        entityTypeId:         (j['entity_type_id'] as num?)?.toInt(),
        entityTypeName:       j['entity_type_name']?.toString(),
        parentEntityId:       (j['parent_entity_id'] as num?)?.toInt(),
        parentEntityName:     j['parent_entity_name']?.toString(),
        entityLicenseNumber:  j['entity_license_number']?.toString(),
        panId:                j['pan_id']?.toString(),
        countryId:            (j['country_id'] as num?)?.toInt(),
        stateId:              (j['state_id'] as num?)?.toInt(),
        stateName:            j['state_name']?.toString(),
        cityId:               (j['city_id'] as num?)?.toInt(),
        cityName:             j['city_name']?.toString(),
        address:              j['address']?.toString(),
        pincode:              j['pincode']?.toString(),
        faxNumber:            j['fax_number']?.toString(),
        email:                j['email']?.toString(),
        mobileNo:             j['mobile_no']?.toString() ?? '',
        bankAccountNumber:    j['bank_account_number']?.toString(),
        ifscCode:             j['ifsc_code']?.toString(),
        entityCustomerCareNo: j['entity_customer_care_no']?.toString(),
        gstin:                j['gstin']?.toString(),
        billingAddress:       j['billing_address']?.toString(),
        licenseValidity: j['license_validity'] != null
            ? DateTime.tryParse(j['license_validity'].toString())
            : null,
        latitude:  j['latitude']  != null ? double.tryParse(j['latitude'].toString())  : null,
        longitude: j['longitude'] != null ? double.tryParse(j['longitude'].toString()) : null,
        accountStatus:           (j['account_status'] as num?)?.toInt() ?? 1,
        manufacturerMarketing:   j['manufacturer_marketing']?.toString(),
        username:                j['username']?.toString(),
        logoUrl:                 j['logo_url']?.toString(),
        createdAt: j['created_at'] != null
            ? DateTime.tryParse(j['created_at'].toString())
            : null,
      );
}
