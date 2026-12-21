/// Every fixed list of values in StayNear, with the labels people see.
///
/// Mirrors `src/types` and `src/constants` on the website. `wire` is the value stored
/// in the data (and later in Firestore), so it must never change.
library;

abstract interface class WireEnum {
  String get wire;
  String get label;
}

/// Finds the enum value for a stored string. Throws on unknown values, so bad data is
/// caught when it loads rather than shown wrongly.
T parseWire<T extends WireEnum>(List<T> values, String wire) =>
    values.firstWhere((v) => v.wire == wire, orElse: () => throw FormatException('Unknown value "$wire" for $T'));

T? parseWireOrNull<T extends WireEnum>(List<T> values, String? wire) => wire == null ? null : parseWire(values, wire);

/* ---------- People ---------- */

enum AccountStatus implements WireEnum {
  active('active', 'Active'),
  suspended('suspended', 'Suspended');

  const AccountStatus(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum VerificationStatus implements WireEnum {
  unverified('unverified', 'Not verified'),
  pending('pending', 'Being reviewed'),
  verified('verified', 'Verified'),
  rejected('rejected', 'Not approved');

  const VerificationStatus(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

/// Which side of StayNear the person is using. One account can rent and own.
/// Admin tools stay on the website, so the app has no admin workspace.
enum Workspace implements WireEnum {
  renter('renter', 'Renting'),
  owner('owner', 'Owner');

  const Workspace(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum Occupation implements WireEnum {
  student('student', 'Student', 'Course and year, e.g. BS Nursing, 3rd year'),
  employed('employed', 'Employed', 'Job title, e.g. Customer support, night shift'),
  selfEmployed('self-employed', 'Self-employed', 'What you do, e.g. Freelance graphic designer'),
  other('other', 'Other', 'A short description');

  const Occupation(this.wire, this.label, this.detailHint);
  @override
  final String wire;
  @override
  final String label;
  final String detailHint;
}

/* ---------- Listings ---------- */

enum PropertyType implements WireEnum {
  apartment('apartment', 'Apartment', 'Apartments'),
  boardingHouse('boarding-house', 'Boarding House', 'Boarding houses'),
  dormitory('dormitory', 'Dormitory', 'Dormitories'),
  roomForRent('room-for-rent', 'Room for Rent', 'Rooms for rent'),
  studioUnit('studio-unit', 'Studio Unit', 'Studio units'),
  sharedAccommodation('shared-accommodation', 'Shared Accommodation', 'Shared places');

  const PropertyType(this.wire, this.label, this.plural);
  @override
  final String wire;
  @override
  final String label;
  final String plural;
}

enum PropertyCategory implements WireEnum {
  general('general', 'Anyone'),
  students('students', 'Students'),
  professionals('professionals', 'Working professionals'),
  families('families', 'Families');

  const PropertyCategory(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum GenderPolicy implements WireEnum {
  mixed('mixed', 'Mixed'),
  femaleOnly('female-only', 'Female only'),
  maleOnly('male-only', 'Male only');

  const GenderPolicy(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum Furnishing implements WireEnum {
  furnished('furnished', 'Furnished'),
  semiFurnished('semi-furnished', 'Semi-furnished'),
  unfurnished('unfurnished', 'Unfurnished');

  const Furnishing(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum ListingStatus implements WireEnum {
  draft('draft', 'Draft'),
  pending('pending', 'Pending review'),
  active('active', 'Active'),
  rejected('rejected', 'Rejected'),
  archived('archived', 'Archived');

  const ListingStatus(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum Amenity implements WireEnum {
  wifi('wifi', 'Wi-Fi'),
  aircon('aircon', 'Air conditioning'),
  electricFan('electric-fan', 'Electric fan'),
  parking('parking', 'Parking'),
  kitchen('kitchen', 'Kitchen'),
  laundry('laundry', 'Laundry'),
  cctv('cctv', 'CCTV'),
  privateBathroom('private-bathroom', 'Private bathroom'),
  sharedBathroom('shared-bathroom', 'Shared bathroom'),
  furnished('furnished', 'Furnished'),
  waterSupply('water-supply', '24/7 water');

  const Amenity(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum RoomType implements WireEnum {
  private('private', 'Private room'),
  shared('shared', 'Shared room'),
  bedspace('bedspace', 'Bedspace'),
  studio('studio', 'Studio'),
  wholeUnit('whole-unit', 'Whole unit');

  const RoomType(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum RoomStatus implements WireEnum {
  available('available', 'Available'),
  reserved('reserved', 'Reserved'),
  full('full', 'Full'),
  unavailable('unavailable', 'Not available');

  const RoomStatus(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum VisitorsPolicy implements WireEnum {
  allowed('allowed', 'Visitors allowed'),
  daytimeOnly('daytime-only', 'Daytime visits only'),
  notAllowed('not-allowed', 'No visitors');

  const VisitorsPolicy(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum PetsPolicy implements WireEnum {
  allowed('allowed', 'Pets allowed'),
  caseByCase('case-by-case', 'Ask the owner'),
  notAllowed('not-allowed', 'No pets');

  const PetsPolicy(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum SmokingPolicy implements WireEnum {
  allowed('allowed', 'Smoking allowed'),
  outsideOnly('outside-only', 'Outside only'),
  notAllowed('not-allowed', 'No smoking');

  const SmokingPolicy(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

/* ---------- Search ---------- */

enum SortOption implements WireEnum {
  recommended('recommended', 'Recommended'),
  priceAsc('price-asc', 'Lowest price'),
  priceDesc('price-desc', 'Highest price'),
  newest('newest', 'Newest'),
  distance('distance', 'Nearest');

  const SortOption(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

/* ---------- Activity ---------- */

enum MessageType implements WireEnum {
  text('text', 'Text'),
  image('image', 'Photo'),
  system('system', 'Update');

  const MessageType(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum InquiryStatus implements WireEnum {
  pending('pending', 'Waiting for reply'),
  accepted('accepted', 'Accepted'),
  declined('declined', 'Declined'),
  withdrawn('withdrawn', 'Withdrawn');

  const InquiryStatus(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum NotificationType implements WireEnum {
  message('message', 'Message'),
  inquiry('inquiry', 'Inquiry'),
  inquiryUpdate('inquiry-update', 'Inquiry update'),
  listingApproved('listing-approved', 'Listing approved'),
  listingRejected('listing-rejected', 'Listing sent back'),
  verification('verification', 'Verification'),
  availability('availability', 'Availability');

  const NotificationType(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum ReportTarget implements WireEnum {
  property('property', 'Listing'),
  user('user', 'Person'),
  conversation('conversation', 'Chat');

  const ReportTarget(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum ReportReason implements WireEnum {
  misleading('misleading', 'Photos or details don’t match', 'The place looks or works differently from the listing.'),
  wrongPrice('wrong-price', 'Wrong price', 'The owner asked for a different rent or extra fees.'),
  notAvailable('not-available', 'No longer available', 'The rooms are taken but the listing is still up.'),
  scam('scam', 'Possible scam', 'Asked for payment before a visit, or the owner can’t be reached.'),
  inappropriate('inappropriate', 'Inappropriate content', 'Offensive photos or text.'),
  harassment('harassment', 'Harassment', 'Threats, insults or unwanted messages.'),
  other('other', 'Something else', 'Tell us what happened.');

  const ReportReason(this.wire, this.label, this.hint);
  @override
  final String wire;
  @override
  final String label;
  final String hint;
}

enum ReportStatus implements WireEnum {
  open('open', 'Open'),
  resolved('resolved', 'Resolved'),
  dismissed('dismissed', 'Dismissed');

  const ReportStatus(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum ReviewStatus implements WireEnum {
  published('published', 'Published'),
  hidden('hidden', 'Hidden'),
  flagged('flagged', 'Flagged');

  const ReviewStatus(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}

enum VerificationKind implements WireEnum {
  owner('owner', 'Owner'),
  property('property', 'Property');

  const VerificationKind(this.wire, this.label);
  @override
  final String wire;
  @override
  final String label;
}
