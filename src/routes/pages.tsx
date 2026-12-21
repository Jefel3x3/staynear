import { lazy } from 'react'
import { Navigate, useLocation } from 'react-router'
import { ROUTES } from '@/constants/routes'

/* Pages load on demand so the first visit only downloads what it shows. */
export const HomePage = lazy(() => import('@/pages/public/HomePage'))
export const ExplorePage = lazy(() => import('@/pages/public/ExplorePage'))
export const PropertyDetailsPage = lazy(() => import('@/pages/public/PropertyDetailsPage'))
export const AboutPage = lazy(() => import('@/pages/public/AboutPage'))
export const ContactPage = lazy(() => import('@/pages/public/ContactPage'))
export const FaqPage = lazy(() => import('@/pages/public/FaqPage'))

export const LoginPage = lazy(() => import('@/pages/auth/LoginPage'))
export const RegisterPage = lazy(() => import('@/pages/auth/RegisterPage'))
export const ForgotPasswordPage = lazy(() => import('@/pages/auth/ForgotPasswordPage'))
export const ResetPasswordPage = lazy(() => import('@/pages/auth/ResetPasswordPage'))
export const VerifyEmailPage = lazy(() => import('@/pages/auth/VerifyEmailPage'))
export const AccountPage = lazy(() => import('@/pages/account/AccountPage'))
export const RenterProfilePage = lazy(() => import('@/pages/account/RenterProfilePage'))

export const MessagesPage = lazy(() => import('@/pages/messages/MessagesPage'))
export const NotificationsPage = lazy(() => import('@/pages/account/NotificationsPage'))

export const RenterOverviewPage = lazy(() => import('@/pages/renter/RenterOverviewPage'))
export const SavedPage = lazy(() => import('@/pages/renter/SavedPage'))
export const RenterInquiriesPage = lazy(() => import('@/pages/renter/RenterInquiriesPage'))
export const RecentlyViewedPage = lazy(() => import('@/pages/renter/RecentlyViewedPage'))

export const OwnerOverviewPage = lazy(() => import('@/pages/owner/OwnerOverviewPage'))
export const OwnerPropertiesPage = lazy(() => import('@/pages/owner/OwnerPropertiesPage'))
export const PropertyEditorPage = lazy(() => import('@/pages/owner/PropertyEditorPage'))
export const OwnerRoomsPage = lazy(() => import('@/pages/owner/OwnerRoomsPage'))
export const OwnerInquiriesPage = lazy(() => import('@/pages/owner/OwnerInquiriesPage'))
export const OwnerVerificationPage = lazy(() => import('@/pages/owner/OwnerVerificationPage'))

export const AdminOverviewPage = lazy(() => import('@/pages/admin/AdminOverviewPage'))
export const AdminUsersPage = lazy(() => import('@/pages/admin/AdminUsersPage'))
export const AdminPropertiesPage = lazy(() => import('@/pages/admin/AdminPropertiesPage'))
export const AdminPendingPage = lazy(() => import('@/pages/admin/AdminPendingPage'))
export const AdminVerificationPage = lazy(() => import('@/pages/admin/AdminVerificationPage'))
export const AdminReportsPage = lazy(() => import('@/pages/admin/AdminReportsPage'))
export const AdminReviewsPage = lazy(() => import('@/pages/admin/AdminReviewsPage'))
export const AdminAnalyticsPage = lazy(() => import('@/pages/admin/AdminAnalyticsPage'))
export const AdminSettingsPage = lazy(() => import('@/pages/admin/AdminSettingsPage'))

/** /map is the same search with the map open. */
export function MapRedirect() {
  const { search } = useLocation()
  const params = new URLSearchParams(search)
  params.set('view', 'map')
  return <Navigate to={{ pathname: ROUTES.explore, search: params.toString() }} replace />
}
