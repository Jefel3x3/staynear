import { BedDouble, Building, Pencil, Plus, Trash2 } from 'lucide-react'
import { useId, useState } from 'react'
import { Link } from 'react-router'
import { toast } from 'sonner'
import { ConfirmDialog } from '@/components/common/ConfirmDialog'
import { EmptyState, ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { ListingStatusBadge, Meter, RoomStatusBadge, StatTile } from '@/components/owner/OwnerBits'
import { RoomDialog } from '@/components/owner/RoomDialog'
import { Button } from '@/components/ui/button'
import { NativeSelect } from '@/components/ui/input'
import { labelOf, ROOM_STATUSES, ROOM_TYPES } from '@/constants/property'
import { ROUTES } from '@/constants/routes'
import { occupancyOf } from '@/features/owner/summary'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import { useSession } from '@/stores/session'
import type { Property, Room, RoomStatus } from '@/types'
import { formatPeso, pluralize } from '@/utils/format'

type Editing = { property: Property; room: Room | null }

export default function OwnerRoomsPage() {
  const id = useId()
  const userId = useSession((s) => s.user!.id)
  const { state, reload } = useAsync(() => services.properties.listByOwner(userId), [userId])
  const [propertyFilter, setPropertyFilter] = useState('all')
  const [statusFilter, setStatusFilter] = useState<RoomStatus | 'all'>('all')
  const [editing, setEditing] = useState<Editing | null>(null)
  const [removing, setRemoving] = useState<{ property: Property; room: Room } | null>(null)

  const properties = state.data ?? []
  const totals = occupancyOf(properties)
  const shown = properties
    .filter((p) => propertyFilter === 'all' || p.id === propertyFilter)
    .map((p) => ({ property: p, rooms: p.rooms.filter((r) => statusFilter === 'all' || r.status === statusFilter) }))
    .filter(({ property, rooms }) => rooms.length > 0 || (statusFilter === 'all' && propertyFilter === property.id))

  async function saveRoom(room: Room) {
    if (!editing) return
    await services.rooms.save(editing.property.id, room)
    invalidateData()
    toast.success(editing.room ? `${room.name} saved` : `${room.name} added to ${editing.property.name}`)
    setEditing(null)
  }

  async function confirmRemove() {
    if (!removing) return
    try {
      await services.rooms.remove(removing.property.id, removing.room.id)
      invalidateData()
      toast.success(`${removing.room.name} removed`)
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'The room wasn’t removed. Try again.')
      throw error
    }
  }

  return (
    <>
      <PageHeader title="Rooms" description="Keep availability current. Renters who saved a place hear when a room opens up." />

      {state.status === 'error' && !state.data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : !state.data ? (
        <LoadingState label="Loading your rooms" />
      ) : properties.length === 0 ? (
        <EmptyState
          icon={Building}
          title="No properties yet"
          description="Rooms belong to a property. Add one first."
          action={
            <Button asChild>
              <Link to={ROUTES.owner.newProperty}>Add a property</Link>
            </Button>
          }
        />
      ) : (
        <>
          <div className="mb-6 grid grid-cols-2 gap-3 md:grid-cols-3">
            <StatTile label="Slots taken" value={`${totals.occupied}/${totals.capacity}`} note={<Meter value={totals.occupied} max={totals.capacity} label="Slots taken across all properties" className="mt-1" />} />
            <StatTile label="Rooms open" value={totals.availableRooms} note="Shown as available to renters" />
            <StatTile
              label="Rooms in total"
              value={properties.reduce((sum, p) => sum + p.rooms.length, 0)}
              note={`Across ${pluralize(properties.length, 'property', 'properties')}`}
              className="col-span-2 md:col-span-1"
            />
          </div>

          <div className="mb-4 flex flex-wrap gap-3">
            <label className="flex items-center gap-2 text-sm">
              <span className="text-muted">Property</span>
              <NativeSelect id={`${id}-property`} value={propertyFilter} onChange={(e) => setPropertyFilter(e.target.value)} className="h-9 w-auto min-w-44">
                <option value="all">All properties</option>
                {properties.map((p) => (
                  <option key={p.id} value={p.id}>
                    {p.name}
                  </option>
                ))}
              </NativeSelect>
            </label>
            <label className="flex items-center gap-2 text-sm">
              <span className="text-muted">Status</span>
              <NativeSelect
                id={`${id}-status`}
                value={statusFilter}
                onChange={(e) => setStatusFilter(e.target.value as RoomStatus | 'all')}
                className="h-9 w-auto"
              >
                <option value="all">Any status</option>
                {ROOM_STATUSES.map((s) => (
                  <option key={s.value} value={s.value}>
                    {s.label}
                  </option>
                ))}
              </NativeSelect>
            </label>
          </div>

          {shown.length === 0 ? (
            <EmptyState
              icon={BedDouble}
              title="No rooms match"
              description="Try another property or status."
              action={
                <Button
                  variant="outline"
                  onClick={() => {
                    setPropertyFilter('all')
                    setStatusFilter('all')
                  }}
                >
                  Clear filters
                </Button>
              }
            />
          ) : (
            <div className="flex flex-col gap-5">
              {shown.map(({ property, rooms }) => (
                <section key={property.id} aria-labelledby={`${id}-${property.id}`} className="rounded-md border border-line bg-surface">
                  <header className="flex flex-wrap items-center gap-x-3 gap-y-2 border-b border-line px-4 py-3">
                    <h2 id={`${id}-${property.id}`} className="min-w-0 font-semibold">
                      <Link to={ROUTES.owner.editProperty(property.id)} className="hover:underline">
                        {property.name}
                      </Link>
                    </h2>
                    <ListingStatusBadge status={property.status} />
                    <Button variant="ghost" size="sm" className="ml-auto" onClick={() => setEditing({ property, room: null })}>
                      <Plus aria-hidden />
                      Add room
                    </Button>
                  </header>
                  {rooms.length === 0 ? (
                    <p className="px-4 py-6 text-sm text-muted">No rooms yet. Add the rooms or bedspaces you rent out.</p>
                  ) : (
                    <ul className="divide-y divide-line">
                      {rooms.map((room) => {
                        const perPerson = room.type === 'bedspace' || room.type === 'shared'
                        return (
                          <li key={room.id} className="grid grid-cols-[minmax(0,1fr)_auto] items-center gap-x-4 gap-y-2 px-4 py-3 md:grid-cols-[minmax(0,1.4fr)_8rem_minmax(0,1fr)_auto]">
                            <div className="min-w-0">
                              <p className="font-medium">{room.name}</p>
                              <p className="text-sm text-muted">
                                {labelOf(ROOM_TYPES, room.type)} · {formatPeso(room.price)}
                                {perPerson ? ' per person' : ''}
                              </p>
                            </div>
                            <div className="order-last col-span-2 md:order-none md:col-span-1">
                              <RoomStatusBadge status={room.status} />
                            </div>
                            <div className="order-last col-span-2 md:order-none md:col-span-1">
                              <p className="text-xs text-muted">
                                {room.occupied}/{room.capacity} {perPerson ? 'beds' : pluralize(room.capacity, 'slot')} taken
                              </p>
                              <Meter value={room.occupied} max={room.capacity} label={`${room.name} occupancy`} className="mt-1 max-w-48" />
                            </div>
                            <div className="flex gap-1">
                              <Button variant="ghost" size="icon" aria-label={`Edit ${room.name}`} onClick={() => setEditing({ property, room })}>
                                <Pencil />
                              </Button>
                              <Button variant="ghost" size="icon" aria-label={`Remove ${room.name}`} onClick={() => setRemoving({ property, room })}>
                                <Trash2 />
                              </Button>
                            </div>
                          </li>
                        )
                      })}
                    </ul>
                  )}
                </section>
              ))}
            </div>
          )}
        </>
      )}

      <RoomDialog
        open={editing !== null}
        onOpenChange={(open) => !open && setEditing(null)}
        room={editing?.room ?? null}
        context={editing?.property.name}
        onSave={saveRoom}
      />
      <ConfirmDialog
        open={removing !== null}
        onOpenChange={(open) => !open && setRemoving(null)}
        title={`Remove ${removing?.room.name ?? 'this room'}?`}
        description={`It disappears from ${removing?.property.name ?? 'the listing'}. Inquiries about it stay in your inbox.`}
        confirmLabel="Remove room"
        destructive
        onConfirm={confirmRemove}
      />
    </>
  )
}
