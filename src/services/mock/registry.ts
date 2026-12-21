/** Every demo service, in one module so the app can load the demo data on demand. */
import type { Services } from '../contracts'
import { mockInquiryService, mockNotificationService, mockReportService, mockReviewService, mockVerificationService } from './activity'
import { mockAuthService } from './auth'
import { mockFavoriteService, mockRecentlyViewedService } from './lists'
import { mockMessageService } from './messages'
import { mockPropertyService, mockRoomService } from './properties'
import { mockSettingsService } from './settings'
import { mockSupportService } from './support'
import { mockUserService } from './users'

export const mockServices: Services = {
  auth: mockAuthService,
  users: mockUserService,
  properties: mockPropertyService,
  rooms: mockRoomService,
  favorites: mockFavoriteService,
  recentlyViewed: mockRecentlyViewedService,
  messages: mockMessageService,
  inquiries: mockInquiryService,
  notifications: mockNotificationService,
  verification: mockVerificationService,
  reports: mockReportService,
  reviews: mockReviewService,
  support: mockSupportService,
  settings: mockSettingsService,
}
