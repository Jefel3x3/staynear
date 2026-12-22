import { Bell } from 'lucide-react'
import { useState } from 'react'
import { Link } from 'react-router'
import { LogoMark } from '@/components/common/Logo'
import { Button } from '@/components/ui/button'
import { Img } from '@/components/ui/img'
import { Avatar } from '@/components/ui/misc'
import { Popover, PopoverContent, PopoverTrigger } from '@/components/ui/menu'
import { ROUTES } from '@/constants/routes'
import { useOpenNotification } from '@/features/notifications/notificationMeta'
import { services } from '@/services'
import { useLive, useUnreadNotificationCount } from '@/stores/live'
import { useSession } from '@/stores/session'
import type { AppNotification } from '@/types'
import { cn } from '@/utils/cn'
import { formatRelative } from '@/utils/format'


/**
 * One notification, read as a sentence: who did what, the quote or detail under it, and
 * the place it's about on the right. StayNear's own updates show the StayNear mark.
 */
export function NotificationRow({ notification: n, onOpen }: { notification: AppNotification; onOpen: (n: AppNotification) => void }) {
  // Messages don't name the place in their sentence, so add it to the time line.
  const placeInMeta = n.place && !n.title.includes(n.place.name) ? n.place.name : null
  return (
    <button
      type="button"
      onClick={() => onOpen(n)}
      className="flex w-full items-start gap-3 px-4 py-3.5 text-left transition-colors duration-150 hover:bg-page"
    >
      {n.actor ? (
        <Avatar name={n.actor.name} src={n.actor.avatarUrl} size={40} />
      ) : (
        <span className="grid size-10 shrink-0 place-items-center rounded-full border border-line bg-surface text-charcoal">
          <LogoMark className="size-6" />
        </span>
      )}
      <span className="min-w-0 flex-1">
        <span className={cn('block text-sm leading-snug', n.read ? 'text-ink-soft' : 'text-ink')}>
          {n.actor ? (
            <>
              <span className="font-semibold text-ink">{n.actor.name}</span> {n.title}
            </>
          ) : (
            <span className={cn(!n.read && 'font-medium')}>{n.title}</span>
          )}
        </span>
        {n.body && <span className="mt-0.5 line-clamp-2 block text-[0.8125rem] leading-snug text-muted">{n.body}</span>}
        <span className="mt-1.5 flex min-w-0 items-center gap-1.5 text-xs text-muted">
          {!n.read && (
            <>
              <span className="size-1.5 shrink-0 rounded-full bg-charcoal-soft" aria-hidden />
              <span className="sr-only">Unread.</span>
            </>
          )}
          <span className="shrink-0">{formatRelative(n.createdAt)}</span>
          {placeInMeta && (
            <>
              <span aria-hidden>·</span>
              <span className="truncate">{placeInMeta}</span>
            </>
          )}
        </span>
      </span>
      {n.place?.photoUrl && <Img src={n.place.photoUrl} alt="" className="size-11 shrink-0 rounded-sm bg-page object-cover" />}
    </button>
  )
}

export function NotificationBell({ className }: { className?: string }) {
  const [open, setOpen] = useState(false)
  const userId = useSession((s) => s.user?.id)
  const notifications = useLive((s) => s.notifications)
  const unread = useUnreadNotificationCount()
  const openNotification = useOpenNotification()

  return (
    <Popover open={open} onOpenChange={setOpen}>
      <PopoverTrigger asChild>
        <button
          type="button"
          className={cn('frost relative grid size-11 place-items-center rounded-full text-ink hover:bg-white', className)}
          aria-label={unread > 0 ? `Notifications, ${unread} unread` : 'Notifications'}
        >
          <Bell className="size-5" strokeWidth={1.75} />
          {unread > 0 && <span className="absolute top-2.5 right-3 size-2 rounded-full bg-alert ring-2 ring-white" />}
        </button>
      </PopoverTrigger>
      <PopoverContent align="end" className="w-[min(24rem,calc(100vw-1.5rem))] p-0">
        <div className="flex items-center justify-between border-b border-line px-4 py-3">
          <h2 className="text-sm font-semibold">Notifications</h2>
          {unread > 0 && userId && (
            <Button variant="link" size="sm" onClick={() => void services.notifications.markAllRead(userId)}>
              Mark all as read
            </Button>
          )}
        </div>
        <div className="max-h-[min(26rem,60dvh)] divide-y divide-line overflow-y-auto">
          {notifications.length === 0 ? (
            <p className="px-4 py-10 text-center text-sm text-muted">You’re all caught up.</p>
          ) : (
            notifications.slice(0, 6).map((n) => (
              <NotificationRow
                key={n.id}
                notification={n}
                onOpen={(item) => {
                  setOpen(false)
                  openNotification(item)
                }}
              />
            ))
          )}
        </div>
        <Link
          to={ROUTES.notifications}
          onClick={() => setOpen(false)}
          className="block border-t border-line px-4 py-3 text-center text-sm font-medium text-charcoal hover:bg-page"
        >
          See all notifications
        </Link>
      </PopoverContent>
    </Popover>
  )
}
