import { createBrowserRouter, type RouteObject } from 'react-router'
import { AppLayout, type RouteHandle } from '@/components/layout/AppLayout'
import { ActiveWorkspaceLayout, DashboardLayout } from '@/components/layout/DashboardLayout'
import { ROUTES } from '@/constants/routes'
import { NotFoundPage, RouteErrorPage } from '@/pages/system'
import type { WorkspaceRole } from '@/types'
import { RequireAuth, RequireWorkspace } from './guards'
import {
  AboutPage,
  AdminAnalyticsPage,
  AdminOverviewPage,
  AdminPendingPage,
  AdminPropertiesPage,
  AdminReportsPage,
  AdminReviewsPage,
  AdminSettingsPage,
  AdminUsersPage,
  AdminVerificationPage,
  AccountPage,
  ContactPage,
  ExplorePage,
  FaqPage,
  ForgotPasswordPage,
  HomePage,
  LoginPage,
  MapRedirect,
  MessagesPage,
  NotificationsPage,
  OwnerInquiriesPage,
  OwnerOverviewPage,
  OwnerPropertiesPage,
  OwnerRoomsPage,
  OwnerVerificationPage,
  PropertyDetailsPage,
  PropertyEditorPage,
  RecentlyViewedPage,
  RegisterPage,
  RenterInquiriesPage,
  RenterOverviewPage,
  RenterProfilePage,
  ResetPasswordPage,
  SavedPage,
  VerifyEmailPage,
} from './pages'

/** Dashboard for one workspace, behind sign-in and the workspace check. */
function workspaceRoute(workspace: WorkspaceRole, children: RouteObject[]): RouteObject {
  return {
    element: (
      <RequireAuth>
        <RequireWorkspace workspace={workspace}>
          <DashboardLayout workspace={workspace} />
        </RequireWorkspace>
      </RequireAuth>
    ),
    children,
  }
}

/** Sign-in pages have no tab bar on phones: the form is the whole task. */
const authHandle: RouteHandle = { hideTabBar: true }
const editorHandle: RouteHandle = { hideTabBar: true }

export const router = createBrowserRouter([
  {
    element: <AppLayout />,
    errorElement: <RouteErrorPage />,
    children: [
      /* Public marketplace */
      { path: ROUTES.home, element: <HomePage /> },
      { path: ROUTES.explore, element: <ExplorePage /> },
      { path: ROUTES.map, element: <MapRedirect /> },
      {
        path: '/properties/:propertyId',
        element: <PropertyDetailsPage />,
        handle: { hideTabBar: true } satisfies RouteHandle,
      },
      { path: ROUTES.about, element: <AboutPage /> },
      { path: ROUTES.contact, element: <ContactPage /> },
      { path: ROUTES.faq, element: <FaqPage /> },

      /* Accounts */
      { path: ROUTES.login, element: <LoginPage />, handle: authHandle },
      { path: ROUTES.register, element: <RegisterPage />, handle: authHandle },
      { path: ROUTES.forgotPassword, element: <ForgotPasswordPage />, handle: authHandle },
      { path: ROUTES.resetPassword, element: <ResetPasswordPage />, handle: authHandle },
      { path: ROUTES.verifyEmail, element: <VerifyEmailPage />, handle: authHandle },
      {
        path: '/renters/:renterId',
        element: (
          <RequireAuth>
            <RenterProfilePage />
          </RequireAuth>
        ),
      },

      /* Messaging: one page for the list and the open chat; it scrolls inside itself. */
      {
        path: ROUTES.messages,
        element: (
          <RequireAuth>
            <MessagesPage />
          </RequireAuth>
        ),
        handle: { hideFooter: true, fullHeight: true } satisfies RouteHandle,
      },
      {
        path: '/messages/:conversationId',
        element: (
          <RequireAuth>
            <MessagesPage />
          </RequireAuth>
        ),
        handle: { hideTabBar: true, hideFooter: true, fullHeight: true } satisfies RouteHandle,
      },

      /* Signed-in pages shared by every dashboard */
      {
        element: (
          <RequireAuth>
            <ActiveWorkspaceLayout />
          </RequireAuth>
        ),
        children: [
          { path: ROUTES.notifications, element: <NotificationsPage /> },
          { path: ROUTES.account, element: <AccountPage /> },
        ],
      },

      /* Renter dashboard */
      workspaceRoute('renter', [
        { path: ROUTES.renter.overview, element: <RenterOverviewPage /> },
        { path: ROUTES.renter.saved, element: <SavedPage /> },
        { path: ROUTES.renter.inquiries, element: <RenterInquiriesPage /> },
        { path: ROUTES.renter.recent, element: <RecentlyViewedPage /> },
      ]),

      /* Owner dashboard */
      workspaceRoute('owner', [
        { path: ROUTES.owner.overview, element: <OwnerOverviewPage /> },
        { path: ROUTES.owner.properties, element: <OwnerPropertiesPage /> },
        // The editor has its own sticky save bar, so phones hide the tab bar.
        { path: ROUTES.owner.newProperty, element: <PropertyEditorPage />, handle: editorHandle },
        { path: '/owner/properties/:propertyId/edit', element: <PropertyEditorPage />, handle: editorHandle },
        { path: ROUTES.owner.rooms, element: <OwnerRoomsPage /> },
        { path: ROUTES.owner.inquiries, element: <OwnerInquiriesPage /> },
        { path: ROUTES.owner.verification, element: <OwnerVerificationPage /> },
      ]),

      /* Admin dashboard */
      workspaceRoute('admin', [
        { path: ROUTES.admin.overview, element: <AdminOverviewPage /> },
        { path: ROUTES.admin.users, element: <AdminUsersPage /> },
        { path: ROUTES.admin.properties, element: <AdminPropertiesPage /> },
        { path: ROUTES.admin.pending, element: <AdminPendingPage /> },
        { path: ROUTES.admin.ownerVerification, element: <AdminVerificationPage key="owner" kind="owner" /> },
        { path: ROUTES.admin.propertyVerification, element: <AdminVerificationPage key="property" kind="property" /> },
        { path: ROUTES.admin.reports, element: <AdminReportsPage /> },
        { path: ROUTES.admin.reviews, element: <AdminReviewsPage /> },
        { path: ROUTES.admin.analytics, element: <AdminAnalyticsPage /> },
        { path: ROUTES.admin.settings, element: <AdminSettingsPage /> },
      ]),

      { path: '*', element: <NotFoundPage /> },
    ],
  },
])
