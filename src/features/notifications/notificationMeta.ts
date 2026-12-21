import { useNavigate } from 'react-router'
import { services } from '@/services'
import type { AppNotification } from '@/types'

/** Opens a notification: marks it read, then follows its link. */
export function useOpenNotification() {
  const navigate = useNavigate()
  return (notification: AppNotification) => {
    if (!notification.read) void services.notifications.markRead(notification.id)
    if (notification.link) navigate(notification.link)
  }
}
