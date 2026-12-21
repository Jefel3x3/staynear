import {
  BedDouble,
  Bell,
  Building,
  ChartColumn,
  ClipboardCheck,
  Flag,
  Heart,
  History,
  House,
  LayoutDashboard,
  MessageSquare,
  Plus,
  Search,
  Send,
  Settings,
  ShieldCheck,
  Star,
  UserCheck,
  Users,
  type LucideIcon,
} from 'lucide-react'
import { ROUTES } from '@/constants/routes'
import type { WorkspaceRole } from '@/types'

export type NavBadge = 'messages' | 'notifications'

export interface NavItem {
  label: string
  to: string
  icon: LucideIcon
  /** Only active on an exact match (for overview pages that prefix others). */
  end?: boolean
  badge?: NavBadge
}

/** Where each dashboard starts. */
export const WORKSPACE_HOME: Record<WorkspaceRole, string> = {
  renter: ROUTES.renter.overview,
  owner: ROUTES.owner.overview,
  admin: ROUTES.admin.overview,
}

export const WORKSPACE_LABELS: Record<WorkspaceRole, string> = {
  renter: 'Renting',
  owner: 'Owner',
  admin: 'Admin',
}

export const DASHBOARD_NAV: Record<WorkspaceRole, NavItem[]> = {
  renter: [
    { label: 'Overview', to: ROUTES.renter.overview, icon: LayoutDashboard, end: true },
    { label: 'Saved', to: ROUTES.renter.saved, icon: Heart },
    { label: 'Inquiries', to: ROUTES.renter.inquiries, icon: Send },
    { label: 'Messages', to: ROUTES.messages, icon: MessageSquare, badge: 'messages' },
    { label: 'Recently viewed', to: ROUTES.renter.recent, icon: History },
    { label: 'Notifications', to: ROUTES.notifications, icon: Bell, badge: 'notifications' },
    { label: 'Profile & settings', to: ROUTES.account, icon: Settings },
  ],
  owner: [
    { label: 'Overview', to: ROUTES.owner.overview, icon: LayoutDashboard, end: true },
    { label: 'My properties', to: ROUTES.owner.properties, icon: Building, end: true },
    { label: 'Add property', to: ROUTES.owner.newProperty, icon: Plus },
    { label: 'Rooms', to: ROUTES.owner.rooms, icon: BedDouble },
    { label: 'Inquiries', to: ROUTES.owner.inquiries, icon: UserCheck },
    { label: 'Messages', to: ROUTES.messages, icon: MessageSquare, badge: 'messages' },
    { label: 'Notifications', to: ROUTES.notifications, icon: Bell, badge: 'notifications' },
    { label: 'Verification', to: ROUTES.owner.verification, icon: ShieldCheck },
    { label: 'Profile & settings', to: ROUTES.account, icon: Settings },
  ],
  admin: [
    { label: 'Overview', to: ROUTES.admin.overview, icon: LayoutDashboard, end: true },
    { label: 'Users', to: ROUTES.admin.users, icon: Users },
    { label: 'Properties', to: ROUTES.admin.properties, icon: Building },
    { label: 'Pending listings', to: ROUTES.admin.pending, icon: ClipboardCheck },
    { label: 'Owner verification', to: ROUTES.admin.ownerVerification, icon: UserCheck },
    { label: 'Property verification', to: ROUTES.admin.propertyVerification, icon: ShieldCheck },
    { label: 'Reports', to: ROUTES.admin.reports, icon: Flag },
    { label: 'Reviews', to: ROUTES.admin.reviews, icon: Star },
    { label: 'Analytics', to: ROUTES.admin.analytics, icon: ChartColumn },
    { label: 'Platform settings', to: ROUTES.admin.settings, icon: Settings },
  ],
}

/** The phone bottom bar. The fourth slot is always the menu button. */
export const MOBILE_TABS: Record<WorkspaceRole | 'guest', NavItem[]> = {
  guest: [
    { label: 'Search', to: ROUTES.explore, icon: Search },
    { label: 'Saved', to: ROUTES.renter.saved, icon: Heart },
    { label: 'Messages', to: ROUTES.messages, icon: MessageSquare },
  ],
  renter: [
    { label: 'Search', to: ROUTES.explore, icon: Search },
    { label: 'Saved', to: ROUTES.renter.saved, icon: Heart },
    { label: 'Messages', to: ROUTES.messages, icon: MessageSquare, badge: 'messages' },
  ],
  owner: [
    { label: 'Home', to: ROUTES.owner.overview, icon: House, end: true },
    { label: 'Inquiries', to: ROUTES.owner.inquiries, icon: UserCheck },
    { label: 'Messages', to: ROUTES.messages, icon: MessageSquare, badge: 'messages' },
  ],
  admin: [
    { label: 'Overview', to: ROUTES.admin.overview, icon: LayoutDashboard, end: true },
    { label: 'Pending', to: ROUTES.admin.pending, icon: ClipboardCheck },
    { label: 'Reports', to: ROUTES.admin.reports, icon: Flag },
  ],
}

export const PUBLIC_LINKS: NavItem[] = [
  { label: 'Explore places', to: ROUTES.explore, icon: Search },
  { label: 'Map', to: ROUTES.map, icon: House },
]
