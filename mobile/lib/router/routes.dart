/// Every in-app path lives here so links never drift from the router.
abstract final class Routes {
  // Renting tabs (guests see these too)
  static const explore = '/explore';
  static const saved = '/saved';
  static const messages = '/messages';
  static const menu = '/menu';

  // Owner tabs
  static const ownerHome = '/owner';
  static const ownerInquiries = '/owner/inquiries';
  static const ownerMessages = '/owner/messages';
  static const ownerMenu = '/owner/menu';

  // Full-screen pages, opened over the tabs
  static const signIn = '/sign-in';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';

  /// Opened from the emails: `?code=` carries the one-time code.
  static const resetPassword = '/reset-password';
  static const verifyEmail = '/verify-email';
  static const map = '/map';
  static String property(String id) => '/properties/$id';
  static String conversation(String id) => '/chat/$id';
  static const notifications = '/notifications';
  static const account = '/account';
  static const recent = '/recent';
  static const renterInquiries = '/inquiries';
  static const ownerProperties = '/owner/properties';
  static const ownerNewProperty = '/owner/properties/new';
  static String ownerEditProperty(String id) => '/owner/properties/$id/edit';

  /// A renter's profile as an owner who received their inquiry sees it.
  static String renterProfile(String id) => '/renters/$id';
  static const ownerRooms = '/owner/rooms';
  static const ownerVerification = '/owner/verification';

  /// For renters who don't own yet: turns on the owner side of their account.
  static const listYourProperty = '/list-your-property';
  static const about = '/about';
  static const faq = '/faq';
  static const contact = '/contact';

  /// Paths that belong to the owner workspace; everything else is renting or shared.
  static bool isOwnerPath(String path) => path == ownerHome || path.startsWith('$ownerHome/');

  /// The renting tab roots, which owners leave for their own tabs.
  static const renterTabs = [explore, saved, messages, menu];
}
