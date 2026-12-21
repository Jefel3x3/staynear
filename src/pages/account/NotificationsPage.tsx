import { Bell } from 'lucide-react'
import { useState } from 'react'
import { toast } from 'sonner'
import { FilterPills } from '@/components/common/FilterPills'
import { EmptyState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { NotificationRow } from '@/components/navigation/NotificationBell'
import { Button } from '@/components/ui/button'
import { useOpenNotification } from '@/features/notifications/notificationMeta'
import { services } from '@/services'
import { useLive, useUnreadNotificationCount } from '@/stores/live'
import { useSession } from '@/stores/session'
import type { AppNotification } from '@/types'
import { formatDay } from '@/utils/format'

type Filter = 'all' | 'unread'

export default function NotificationsPage() {
  const userId = useSession((s) => s.user!.id)
  const notifications = useLive((s) => s.notifications)
  const loaded = useLive((s) => s.loaded)
  const unread = useUnreadNotificationCount()
  const openNotification = useOpenNotification()
  const [filter, setFilter] = useState<Filter>('all')
  const [marking, setMarking] = useState(false)

  const shown = filter === 'unread' ? notifications.filter((n) => !n.read) : notifications
  const groups = shown.reduce<{ day: string; items: AppNotification[] }[]>((acc, n) => {
    const day = formatDay(n.createdAt)
    const group = acc.at(-1)
    if (group?.day === day) group.items.push(n)
    else acc.push({ day, items: [n] })
    return acc
  }, [])

  async function markAll() {
    setMarking(true)
    try {
      await services.notifications.markAllRead(userId)
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'That didn’t go through. Try again.')
    } finally {
      setMarking(false)
    }
  }

  return (
    <>
      <PageHeader
        title="Notifications"
        description="Messages, inquiry updates and news about your listings."
        actions={
          unread > 0 && (
            <Button variant="outline" onClick={markAll} loading={marking}>
              Mark all as read
            </Button>
          )
        }
      />
      {!loaded ? (
        <LoadingState label="Loading notifications" />
      ) : notifications.length === 0 ? (
        <EmptyState icon={Bell} title="Nothing yet" description="We’ll let you know when someone messages you or an inquiry changes." />
      ) : (
        <>
          <FilterPills
            label="Show notifications"
            value={filter}
            onChange={setFilter}
            options={[
              { value: 'all', label: 'All', count: notifications.length },
              { value: 'unread', label: 'Unread', count: unread },
            ]}
          />
          {groups.length === 0 ? (
            <EmptyState icon={Bell} title="You’re all caught up" description="No unread notifications." />
          ) : (
            <div className="flex flex-col gap-5">
              {groups.map((group) => (
                <section key={group.day} aria-label={group.day}>
                  <h2 className="field-label mb-2">{group.day}</h2>
                  <ul className="divide-y divide-line overflow-hidden rounded-md border border-line bg-surface">
                    {group.items.map((n) => (
                      <li key={n.id}>
                        <NotificationRow notification={n} onOpen={openNotification} />
                      </li>
                    ))}
                  </ul>
                </section>
              ))}
            </div>
          )}
        </>
      )}
    </>
  )
}
