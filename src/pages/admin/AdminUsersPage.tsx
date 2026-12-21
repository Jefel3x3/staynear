import { ChevronRight, Search, Users } from 'lucide-react'
import { useState } from 'react'
import { useSearchParams } from 'react-router'
import { toast } from 'sonner'
import { AccountStatusBadge, DetailRow } from '@/components/admin/AdminBits'
import { ConfirmDialog } from '@/components/common/ConfirmDialog'
import { FilterPills } from '@/components/common/FilterPills'
import { EmptyState, ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { VerificationBadge } from '@/components/owner/OwnerBits'
import { Button } from '@/components/ui/button'
import { Dialog, DialogContent } from '@/components/ui/dialog'
import { Input } from '@/components/ui/input'
import { Avatar, Badge } from '@/components/ui/misc'
import { REPORT_REASON_LABELS } from '@/constants/moderation'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import { useSession } from '@/stores/session'
import type { Property, Report, User } from '@/types'
import { formatDate, pluralize } from '@/utils/format'

type RoleFilter = 'all' | 'renter' | 'owner' | 'admin'

async function loadUsers() {
  const [users, properties, reports] = await Promise.all([services.users.list(), services.properties.listAll(), services.reports.list()])
  return { users: users.sort((a, b) => a.fullName.localeCompare(b.fullName)), properties, reports }
}

function matchesRole(user: User, role: RoleFilter) {
  if (role === 'admin') return user.isAdmin
  if (role === 'owner') return user.ownerEnabled
  if (role === 'renter') return !user.isAdmin && !user.ownerEnabled
  return true
}

function RoleBadges({ user }: { user: User }) {
  return (
    <span className="flex flex-wrap gap-1">
      {user.isAdmin && <Badge tone="navy">Admin</Badge>}
      {user.ownerEnabled && <Badge tone="coral">Owner</Badge>}
      {!user.isAdmin && <Badge>Renter</Badge>}
    </span>
  )
}

function UserDialog({
  user,
  listings,
  reports,
  onClose,
  onToggleStatus,
}: {
  user: User | null
  listings: Property[]
  reports: Report[]
  onClose: () => void
  onToggleStatus: (user: User) => void
}) {
  const me = useSession((s) => s.user!)
  if (!user) return <Dialog open={false} />
  const canSuspend = !user.isAdmin && user.id !== me.id
  return (
    <Dialog open onOpenChange={(open) => !open && onClose()}>
      <DialogContent
        title={user.fullName}
        description={user.email}
        footer={
          canSuspend ? (
            <Button variant={user.accountStatus === 'active' ? 'danger' : 'primary'} onClick={() => onToggleStatus(user)}>
              {user.accountStatus === 'active' ? 'Suspend account' : 'Reactivate account'}
            </Button>
          ) : (
            <p className="mr-auto text-sm text-muted">Administrator accounts can’t be suspended here.</p>
          )
        }
      >
        <div className="mb-3 flex flex-wrap items-center gap-2">
          <AccountStatusBadge status={user.accountStatus} />
          <RoleBadges user={user} />
        </div>
        <dl className="divide-y divide-line">
          <DetailRow label="Phone">{user.phoneNumber ?? 'Not added'}</DetailRow>
          <DetailRow label="City">{user.city ?? 'Not added'}</DetailRow>
          <DetailRow label="Joined">{formatDate(user.createdAt)}</DetailRow>
          <DetailRow label="Email">{user.emailVerified ? 'Confirmed' : 'Not confirmed yet'}</DetailRow>
          {user.ownerEnabled && (
            <>
              <DetailRow label="Owner check">
                <VerificationBadge status={user.ownerVerificationStatus} />
              </DetailRow>
              <DetailRow label="Listings">
                {listings.length ? listings.map((p) => p.name).join(', ') : 'None yet'}
              </DetailRow>
            </>
          )}
          <DetailRow label="Reports">
            {reports.length ? (
              <ul className="flex flex-col gap-1">
                {reports.map((r) => (
                  <li key={r.id}>
                    {REPORT_REASON_LABELS[r.reason]} · <span className="text-muted">{r.status}</span>
                  </li>
                ))}
              </ul>
            ) : (
              'No reports about this person'
            )}
          </DetailRow>
        </dl>
      </DialogContent>
    </Dialog>
  )
}

export default function AdminUsersPage() {
  const { state, reload } = useAsync(loadUsers, [])
  const [params, setParams] = useSearchParams()
  const [query, setQuery] = useState('')
  const [openId, setOpenId] = useState<string | null>(null)
  const [confirming, setConfirming] = useState<User | null>(null)

  const role = (['renter', 'owner', 'admin'] as const).find((r) => r === params.get('role')) ?? 'all'
  const status = (['active', 'suspended'] as const).find((s) => s === params.get('status')) ?? 'all'

  function setFilter(key: 'role' | 'status', value: string) {
    const next = new URLSearchParams(params)
    if (value === 'all') next.delete(key)
    else next.set(key, value)
    setParams(next, { replace: true })
  }

  async function toggleStatus(user: User) {
    const next = user.accountStatus === 'active' ? 'suspended' : 'active'
    try {
      await services.users.setAccountStatus(user.id, next)
      invalidateData()
      toast.success(next === 'suspended' ? `${user.fullName} is suspended` : `${user.fullName} can sign in again`)
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'That didn’t go through. Try again.')
      throw error
    }
  }

  const data = state.data
  const needle = query.trim().toLowerCase()
  const byRole = data?.users.filter((u) => matchesRole(u, role)) ?? []
  const shown = byRole
    .filter((u) => status === 'all' || u.accountStatus === status)
    .filter((u) => !needle || `${u.fullName} ${u.email} ${u.city ?? ''}`.toLowerCase().includes(needle))
  const open = data?.users.find((u) => u.id === openId) ?? null

  return (
    <>
      <PageHeader title="Users" description="Everyone with a StayNear account. Open a person to see their details or suspend them." />
      {state.status === 'error' && !data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : !data ? (
        <LoadingState label="Loading users" />
      ) : (
        <>
          <div className="relative mb-4 max-w-sm">
            <Search className="pointer-events-none absolute top-1/2 left-3 size-4 -translate-y-1/2 text-muted" aria-hidden />
            <Input
              type="search"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder="Search by name, email or city"
              aria-label="Search users"
              className="pl-9"
            />
          </div>
          <FilterPills
            label="Filter by role"
            value={role}
            onChange={(value) => setFilter('role', value)}
            options={(['all', 'renter', 'owner', 'admin'] as const).map((value) => ({
              value,
              label: value === 'all' ? 'Everyone' : value === 'renter' ? 'Renters only' : value === 'owner' ? 'Owners' : 'Admins',
              count: data.users.filter((u) => matchesRole(u, value)).length,
            }))}
          />
          <FilterPills
            label="Filter by account status"
            value={status}
            onChange={(value) => setFilter('status', value)}
            options={(['all', 'active', 'suspended'] as const).map((value) => ({
              value,
              label: value === 'all' ? 'Any status' : value === 'active' ? 'Active' : 'Suspended',
              count: value === 'all' ? byRole.length : byRole.filter((u) => u.accountStatus === value).length,
            }))}
          />
          {shown.length === 0 ? (
            <EmptyState icon={Users} title="No one matches" description="Try another name or clear the filters." />
          ) : (
            <ul className="divide-y divide-line rounded-md border border-line bg-surface">
              {shown.map((user) => (
                <li key={user.id}>
                  <button type="button" onClick={() => setOpenId(user.id)} className="flex w-full items-center gap-3 px-4 py-3 text-left hover:bg-page">
                    <Avatar name={user.fullName} src={user.avatarUrl} size={40} />
                    <span className="min-w-0 flex-1">
                      <span className="block truncate text-sm font-medium">{user.fullName}</span>
                      <span className="block truncate text-xs text-muted">
                        {user.email}
                        {user.city && ` · ${user.city}`}
                      </span>
                    </span>
                    <span className="hidden sm:block">
                      <RoleBadges user={user} />
                    </span>
                    <AccountStatusBadge status={user.accountStatus} />
                    <ChevronRight className="size-4 shrink-0 text-muted" aria-hidden />
                  </button>
                </li>
              ))}
            </ul>
          )}
          <p className="mt-3 text-xs text-muted">Showing {pluralize(shown.length, 'person', 'people')}</p>
          <UserDialog
            user={open}
            listings={open ? data.properties.filter((p) => p.ownerId === open.id) : []}
            reports={open ? data.reports.filter((r) => r.targetType === 'user' && r.targetId === open.id) : []}
            onClose={() => setOpenId(null)}
            onToggleStatus={setConfirming}
          />
        </>
      )}
      <ConfirmDialog
        open={confirming !== null}
        onOpenChange={(o) => !o && setConfirming(null)}
        title={confirming?.accountStatus === 'active' ? `Suspend ${confirming.fullName}?` : `Reactivate ${confirming?.fullName ?? 'this account'}?`}
        description={
          confirming?.accountStatus === 'active'
            ? 'They can’t sign in, and their listings leave search until you reactivate them.'
            : 'They can sign in again and their live listings return to search.'
        }
        confirmLabel={confirming?.accountStatus === 'active' ? 'Suspend' : 'Reactivate'}
        destructive={confirming?.accountStatus === 'active'}
        onConfirm={() => toggleStatus(confirming!)}
      />
    </>
  )
}
