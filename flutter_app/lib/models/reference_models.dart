// Reference / master-data models for migrations 014-017

// ─────────────────────────────────────────────────────────────────────────────
// StateModel
// ─────────────────────────────────────────────────────────────────────────────
class StateModel {
  final int    id;
  final String stateName;

  const StateModel({required this.id, required this.stateName});

  factory StateModel.fromJson(Map<String, dynamic> j) => StateModel(
    id:        (j['id'] as num).toInt(),
    stateName: j['state_name']?.toString() ?? '',
  );

  @override
  String toString() => stateName;
}

// ─────────────────────────────────────────────────────────────────────────────
// CityModel
// ─────────────────────────────────────────────────────────────────────────────
class CityModel {
  final int     id;
  final String  name;
  final int?    stateId;
  final String? stateName;
  final String? pinCode;
  final String? latitude;
  final String? longitude;
  final bool    isActive;
  /// 'metro' | 'non_metro' | null — populated when backend returns it
  final String? classification;

  const CityModel({
    required this.id,
    required this.name,
    this.stateId,
    this.stateName,
    this.pinCode,
    this.latitude,
    this.longitude,
    this.isActive = true,
    this.classification,
  });

  factory CityModel.fromJson(Map<String, dynamic> j) => CityModel(
    id:             (j['id'] as num).toInt(),
    name:           j['name']?.toString() ?? '',
    stateId:        j['state_id'] != null ? (j['state_id'] as num).toInt() : null,
    stateName:      j['state_name']?.toString(),
    pinCode:        j['pin_code']?.toString(),
    latitude:       j['latitude']?.toString(),
    longitude:      j['longitude']?.toString(),
    isActive:       j['is_active'] != false,
    classification: j['classification']?.toString(),
  );

  @override
  String toString() => stateName != null ? '$name, $stateName' : name;
}

// ─────────────────────────────────────────────────────────────────────────────
// CollectionWarehouseModel
// ─────────────────────────────────────────────────────────────────────────────
class CollectionWarehouseModel {
  final int     id;
  final String  name;
  final String? entityType;
  final String? mobileNo;
  final String? email;
  final String? country;
  final String? state;
  final String? city;
  final String? pincode;
  final String? logoUrl;
  final String? contactPerson;
  final String  accountStatus;

  const CollectionWarehouseModel({
    required this.id,
    required this.name,
    this.entityType,
    this.mobileNo,
    this.email,
    this.country,
    this.state,
    this.city,
    this.pincode,
    this.logoUrl,
    this.contactPerson,
    this.accountStatus = 'active',
  });

  factory CollectionWarehouseModel.fromJson(Map<String, dynamic> j) =>
    CollectionWarehouseModel(
      id:            (j['id'] as num).toInt(),
      name:          j['name']?.toString() ?? '',
      entityType:    j['entity_type']?.toString(),
      mobileNo:      j['mobile_no']?.toString(),
      email:         j['email']?.toString(),
      country:       j['country']?.toString(),
      state:         j['state']?.toString(),
      city:          j['city']?.toString(),
      pincode:       j['pincode']?.toString(),
      logoUrl:       j['logo_url']?.toString(),
      contactPerson: j['contact_person']?.toString(),
      accountStatus: j['account_status']?.toString() ?? 'active',
    );

  bool get isActive => accountStatus == 'active';

  @override
  String toString() => city != null ? '$name ($city)' : name;
}

// ─────────────────────────────────────────────────────────────────────────────
// TransportPartnerModel
// ─────────────────────────────────────────────────────────────────────────────
class TransportPartnerModel {
  final int     id;
  final String  name;
  final String? contactPerson;
  final String? contactNumber;
  final String? email;
  final String? city;
  final String? state;
  final bool    isActive;

  const TransportPartnerModel({
    required this.id,
    required this.name,
    this.contactPerson,
    this.contactNumber,
    this.email,
    this.city,
    this.state,
    this.isActive = true,
  });

  factory TransportPartnerModel.fromJson(Map<String, dynamic> j) =>
    TransportPartnerModel(
      id:            (j['id'] as num).toInt(),
      name:          j['name']?.toString() ?? '',
      contactPerson: j['contact_person']?.toString(),
      contactNumber: j['contact_number']?.toString(),
      email:         j['email']?.toString(),
      city:          j['city']?.toString(),
      state:         j['state']?.toString(),
      isActive:      j['is_active'] != false,
    );

  @override
  String toString() => name;
}

// ─────────────────────────────────────────────────────────────────────────────
// CoreSourcingBloodBankModel
// ─────────────────────────────────────────────────────────────────────────────
class CoreSourcingBloodBankModel {
  final int     id;
  final String  bloodBankName;
  final String? contactPerson;
  final String? mobileNumber;
  final String? email;
  final String? address;
  final String? ffpCompany;
  final double  plasmaPrice;
  final int     potentialPerMonth;
  final String? paymentTerms;
  final String? remarks;
  final double  slab1Price;
  final double  slab2Price;
  final double  slab3Price;
  final int?    cityId;
  final String? cityName;
  final bool    isActive;

  const CoreSourcingBloodBankModel({
    required this.id,
    required this.bloodBankName,
    this.contactPerson,
    this.mobileNumber,
    this.email,
    this.address,
    this.ffpCompany,
    this.plasmaPrice = 0,
    this.potentialPerMonth = 0,
    this.paymentTerms,
    this.remarks,
    this.slab1Price = 0,
    this.slab2Price = 0,
    this.slab3Price = 0,
    this.cityId,
    this.cityName,
    this.isActive = true,
  });

  factory CoreSourcingBloodBankModel.fromJson(Map<String, dynamic> j) =>
    CoreSourcingBloodBankModel(
      id:               (j['id'] as num).toInt(),
      bloodBankName:    j['sourcing_blood_bank_name']?.toString() ?? '',
      contactPerson:    j['sourcing_contact_person']?.toString(),
      mobileNumber:     j['sourcing_mobile_number']?.toString(),
      email:            j['sourcing_email']?.toString(),
      address:          j['sourcing_address']?.toString(),
      ffpCompany:       j['sourcing_ffp_company']?.toString(),
      plasmaPrice:      (j['sourcing_plasma_price'] as num?)?.toDouble() ?? 0,
      potentialPerMonth:(j['sourcing_potential_per_month'] as num?)?.toInt() ?? 0,
      paymentTerms:     j['sourcing_payment_terms']?.toString(),
      remarks:          j['sourcing_remarks']?.toString(),
      slab1Price:       (j['sourcing_slab1_price'] as num?)?.toDouble() ?? 0,
      slab2Price:       (j['sourcing_slab2_price'] as num?)?.toDouble() ?? 0,
      slab3Price:       (j['sourcing_slab3_price'] as num?)?.toDouble() ?? 0,
      cityId:           j['city_id'] != null ? (j['city_id'] as num).toInt() : null,
      cityName:         j['city_name']?.toString(),
      isActive:         j['is_active'] != false,
    );

  @override
  String toString() => bloodBankName;
}

// ─────────────────────────────────────────────────────────────────────────────
// PendingDocumentModel
// ─────────────────────────────────────────────────────────────────────────────
class PendingDocumentModel {
  final int    id;
  final String name;
  final String status;

  const PendingDocumentModel({
    required this.id,
    required this.name,
    this.status = 'active',
  });

  factory PendingDocumentModel.fromJson(Map<String, dynamic> j) =>
    PendingDocumentModel(
      id:     (j['id'] as num).toInt(),
      name:   j['name']?.toString() ?? '',
      status: j['status']?.toString() ?? 'active',
    );

  bool get isActive => status == 'active';

  @override
  String toString() => name;
}

// ─────────────────────────────────────────────────────────────────────────────
// TourPlanTransportModel
// ─────────────────────────────────────────────────────────────────────────────
class TourPlanTransportModel {
  final int     id;
  final int     tourPlanId;
  final String? vehicleNumber;
  final String? driverName;
  final String? contactNumber;
  final String? alternativeContactNumber;
  final String? email;
  final String? remarks;
  final int?    warehouseId;
  final String? warehouseName;
  final int?    transportPartnerId;
  final String? partnerName;

  const TourPlanTransportModel({
    required this.id,
    required this.tourPlanId,
    this.vehicleNumber,
    this.driverName,
    this.contactNumber,
    this.alternativeContactNumber,
    this.email,
    this.remarks,
    this.warehouseId,
    this.warehouseName,
    this.transportPartnerId,
    this.partnerName,
  });

  factory TourPlanTransportModel.fromJson(Map<String, dynamic> j) =>
    TourPlanTransportModel(
      id:                      (j['id'] as num).toInt(),
      tourPlanId:              (j['tour_plan_id'] as num).toInt(),
      vehicleNumber:           j['vehicle_number']?.toString(),
      driverName:              j['driver_name']?.toString(),
      contactNumber:           j['contact_number']?.toString(),
      alternativeContactNumber: j['alternative_contact_number']?.toString(),
      email:                   j['email']?.toString(),
      remarks:                 j['remarks']?.toString(),
      warehouseId:             j['warehouse_id'] != null ? (j['warehouse_id'] as num).toInt() : null,
      warehouseName:           j['warehouse_name']?.toString(),
      transportPartnerId:      j['transport_partner_id'] != null ? (j['transport_partner_id'] as num).toInt() : null,
      partnerName:             j['partner_name']?.toString(),
    );
}

// ─────────────────────────────────────────────────────────────────────────────
// TourPlanVisitModel (sourcing visit line item)
// ─────────────────────────────────────────────────────────────────────────────
class TourPlanVisitModel {
  final int     id;
  final int     tourPlanId;
  final int     tourPlanType;
  final String? bloodBankName;
  final String? contactPerson;
  final String? mobileNumber;
  final String? email;
  final String? address;
  final String? ffpCompany;
  final double  plasmaPrice;
  final int     potentialPerMonth;
  final String? paymentTerms;
  final String? sourcingRemarks;
  final double  partAPrice;
  final double  partBPrice;
  final double  partCPrice;
  final bool    includeGst;
  final int?    gstRateId;
  final double  totalPlasmaPrice;
  final String? reportingTime;

  const TourPlanVisitModel({
    required this.id,
    required this.tourPlanId,
    required this.tourPlanType,
    this.bloodBankName,
    this.contactPerson,
    this.mobileNumber,
    this.email,
    this.address,
    this.ffpCompany,
    this.plasmaPrice = 0,
    this.potentialPerMonth = 0,
    this.paymentTerms,
    this.sourcingRemarks,
    this.partAPrice = 0,
    this.partBPrice = 0,
    this.partCPrice = 0,
    this.includeGst = false,
    this.gstRateId,
    this.totalPlasmaPrice = 0,
    this.reportingTime,
  });

  factory TourPlanVisitModel.fromJson(Map<String, dynamic> j) =>
    TourPlanVisitModel(
      id:               (j['id'] as num).toInt(),
      tourPlanId:       (j['tour_plan_id'] as num).toInt(),
      tourPlanType:     (j['tour_plan_type'] as num?)?.toInt() ?? 1,
      bloodBankName:    j['blood_bank_name']?.toString(),
      contactPerson:    j['sourcing_contact_person']?.toString(),
      mobileNumber:     j['sourcing_mobile_number']?.toString(),
      email:            j['sourcing_email']?.toString(),
      address:          j['sourcing_address']?.toString(),
      ffpCompany:       j['sourcing_ffp_company']?.toString(),
      plasmaPrice:      (j['sourcing_plasma_price'] as num?)?.toDouble() ?? 0,
      potentialPerMonth:(j['sourcing_potential_per_month'] as num?)?.toInt() ?? 0,
      paymentTerms:     j['sourcing_payment_terms']?.toString(),
      sourcingRemarks:  j['sourcing_remarks']?.toString(),
      partAPrice:       (j['sourcing_part_a_price'] as num?)?.toDouble() ?? 0,
      partBPrice:       (j['sourcing_part_b_price'] as num?)?.toDouble() ?? 0,
      partCPrice:       (j['sourcing_part_c_price'] as num?)?.toDouble() ?? 0,
      includeGst:       j['include_gst'] == true,
      gstRateId:        j['gst_rate_id'] != null ? (j['gst_rate_id'] as num).toInt() : null,
      totalPlasmaPrice: (j['sourcing_total_plasma_price'] as num?)?.toDouble() ?? 0,
      reportingTime:    j['reporting_time']?.toString(),
    );
}
