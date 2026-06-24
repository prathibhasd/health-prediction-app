class WarehouseModel {
  final int     id;
  final String  name;
  final String? entityLicenseNumber;
  final String? licenseValidity;
  final String? entityContactPerson;
  final String? email;
  final String? mobileNo;
  final String? gstin;
  final String? panId;
  final int?    countryId;
  final String? countryName;
  final int?    stateId;
  final String? stateName;
  final int?    cityId;
  final String? cityName;
  final String? address;
  final String? pincode;
  final String? ffpProcurementCompany;
  final String? finalAcceptedOffer;
  final String? paymentTerms;
  final String? faxNumber;
  final String? bankAccountNumber;
  final String? ifscCode;
  final String? logo;
  final String? entityCustomerCareNo;
  final String? billingAddress;
  final String? latitude;
  final String? longitude;
  final bool    isPlantWarehouse;
  final List<String> documents;
  final String  accountStatus;
  final DateTime? createdAt;

  const WarehouseModel({
    required this.id,
    required this.name,
    this.entityLicenseNumber,
    this.licenseValidity,
    this.entityContactPerson,
    this.email,
    this.mobileNo,
    this.gstin,
    this.panId,
    this.countryId,
    this.countryName,
    this.stateId,
    this.stateName,
    this.cityId,
    this.cityName,
    this.address,
    this.pincode,
    this.ffpProcurementCompany,
    this.finalAcceptedOffer,
    this.paymentTerms,
    this.faxNumber,
    this.bankAccountNumber,
    this.ifscCode,
    this.logo,
    this.entityCustomerCareNo,
    this.billingAddress,
    this.latitude,
    this.longitude,
    this.isPlantWarehouse = false,
    this.documents = const [],
    this.accountStatus = 'active',
    this.createdAt,
  });

  factory WarehouseModel.fromJson(Map<String, dynamic> j) {
    List<String> docs = [];
    final rawDocs = j['documents'];
    if (rawDocs is List) {
      docs = rawDocs.map((e) => e.toString()).toList();
    }
    return WarehouseModel(
      id:                     (j['id'] as num).toInt(),
      name:                   j['name']?.toString() ?? '',
      entityLicenseNumber:    j['entity_license_number']?.toString(),
      licenseValidity:        j['license_validity']?.toString(),
      entityContactPerson:    j['entity_contact_person']?.toString(),
      email:                  j['email']?.toString(),
      mobileNo:               j['mobile_no']?.toString(),
      gstin:                  j['gstin']?.toString(),
      panId:                  j['pan_id']?.toString(),
      countryId:              j['country_id']  != null ? (j['country_id']  as num).toInt() : null,
      countryName:            j['country_name']?.toString(),
      stateId:                j['state_id']    != null ? (j['state_id']    as num).toInt() : null,
      stateName:              j['state_name']?.toString(),
      cityId:                 j['city_id']     != null ? (j['city_id']     as num).toInt() : null,
      cityName:               j['city_name']?.toString(),
      address:                j['address']?.toString(),
      pincode:                j['pincode']?.toString(),
      ffpProcurementCompany:  j['ffp_procurement_company']?.toString(),
      finalAcceptedOffer:     j['final_accepted_offer']?.toString(),
      paymentTerms:           j['payment_terms']?.toString(),
      faxNumber:              j['fax_number']?.toString(),
      bankAccountNumber:      j['bank_account_number']?.toString(),
      ifscCode:               j['ifsc_code']?.toString(),
      logo:                   j['logo']?.toString(),
      entityCustomerCareNo:   j['entity_customer_care_no']?.toString(),
      billingAddress:         j['billing_address']?.toString(),
      latitude:               j['latitude']?.toString(),
      longitude:              j['longitude']?.toString(),
      isPlantWarehouse:       j['is_plant_warehouse'] == true || j['is_plant_warehouse'] == 'true',
      documents:              docs,
      accountStatus:          j['account_status']?.toString() ?? 'active',
      createdAt:              j['created_at'] != null ? DateTime.tryParse(j['created_at'].toString()) : null,
    );
  }
}
