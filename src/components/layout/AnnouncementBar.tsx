import { Megaphone, X } from 'lucide-react'
import { useState } from 'react'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'

/** The administrator's announcement, if any. Hiding it lasts until the text changes or the page reloads. */
export function AnnouncementBar() {
  const { state } = useAsync(() => services.settings.get(), [])
  const [hidden, setHidden] = useState<string | null>(null)
  const text = state.data?.announcement ?? ''
  if (!text || hidden === text) return null
  return (
    <div role="region" aria-label="Announcement" className="border-b border-fog-deep bg-stone">
      <div className="mx-auto flex max-w-[1280px] items-start gap-2.5 px-4 py-2 text-sm text-charcoal md:px-6">
        <Megaphone className="mt-0.5 size-4 shrink-0" aria-hidden />
        <p className="min-w-0 flex-1">{text}</p>
        <button type="button" onClick={() => setHidden(text)} className="-my-2 grid size-9 shrink-0 place-items-center rounded-full hover:bg-fog-deep" aria-label="Hide announcement">
          <X className="size-4" aria-hidden />
        </button>
      </div>
    </div>
  )
}
