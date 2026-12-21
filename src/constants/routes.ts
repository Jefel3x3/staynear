/** Every in-app path lives here so links never drift from the router. */
export const ROUTES = {
  home: '/',
  explore: '/explore',
  map: '/map',
  property: (id: string) => `/properties/${id}`,
  about: '/about',
  contact: '/contact',
  faq: '/faq',

  login: '/login',
  register: '/register',
  forgotPassword: '/forgot-password',
  resetPassword: '/reset-password',
  verifyEmail: '/verify-email',

  messages: '/messages',
  conversation: (id: string) => `/messages/${id}`,
  notifications: '/notifications',
  account: '/account',
  renterProfile: (id: string) => `/renters/${id}`,

  renter: {
    overview: '/renter',
    saved: '/renter/saved',
    inquiries: '/renter/inquiries',
    recent: '/renter/recent',
  },

  owner: {
    overview: '/owner',
    properties: '/owner/properties',
    newProperty: '/owner/properties/new',
    editProperty: (id: string) => `/owner/properties/${id}/edit`,
    rooms: '/owner/rooms',
    inquiries: '/owner/inquiries',
    verification: '/owner/verification',
  },

  admin: {
    overview: '/admin',
    users: '/admin/users',
    properties: '/admin/properties',
    pending: '/admin/pending',
    ownerVerification: '/admin/owner-verification',
    propertyVerification: '/admin/property-verification',
    reports: '/admin/reports',
    reviews: '/admin/reviews',
    analytics: '/admin/analytics',
    settings: '/admin/settings',
  },
} as const
