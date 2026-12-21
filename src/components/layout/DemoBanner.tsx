import { ChevronDown, FlaskConical } from 'lucide-react'
import { useState } from 'react'
import { useNavigate } from 'react-router'
import { toast } from 'sonner'
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuLabel,
  DropdownMenuRadioGroup,
  DropdownMenuRadioItem,
  DropdownMenuTrigger,
} from '@/components/ui/menu'
import { ROUTES } from '@/constants/routes'
import { IS_DEMO } from '@/services'
import { DEMO_IDS } from '@/services/demo'
import { useSession } from '@/stores/session'

const VIEW_AS = [
  { value: 'guest', label: 'Guest', home: ROUTES.home },
  { value: DEMO_IDS.renter, label: 'Renter (Andrea)', home: ROUTES.renter.overview },
  { value: DEMO_IDS.owner, label: 'Owner (Ramon)', home: ROUTES.owner.overview },
  { value: DEMO_IDS.admin, label: 'Admin (Kim)', home: ROUTES.admin.overview },
] as const

/**
 * Always visible while the app runs on demo data, so nobody mistakes sample listings
 * or the account switcher for the real thing.
 */
export function DemoBanner() {
  const navigate = useNavigate()
  const [busy, setBusy] = useState(false)
  const userId = useSession((s) => s.user?.id ?? 'guest')
  const signInAsDemo = useSession((s) => s.signInAsDemo)
  const signOut = useSession((s) => s.signOut)

  if (!IS_DEMO) return null

  async function viewAs(value: string) {
    const option = VIEW_AS.find((o) => o.value === value)
    if (!option) return
    setBusy(true)
    try {
      if (value === 'guest') await signOut()
      else await signInAsDemo(value)
      navigate(option.home)
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'Could not switch accounts.')
    } finally {
      setBusy(false)
    }
  }

  const current = VIEW_AS.some((o) => o.value === userId) ? userId : 'other'

  return (
    <div className="border-b border-lavender-strong bg-lavender text-navy-800">
      <div className="mx-auto flex max-w-[1280px] flex-wrap items-center gap-x-3 gap-y-1 px-4 py-1.5 text-xs md:px-6">
        <FlaskConical className="size-3.5 shrink-0" aria-hidden />
        <p className="min-w-0 flex-1">
          <strong className="font-semibold">Demo mode.</strong>{' '}
          <span className="hidden sm:inline">Sample listings and people. Changes reset when you reload.</span>
          <span className="sm:hidden">Sample data, resets on reload.</span>
        </p>
        {/* A menu rather than a native select: arrow keys move through the list without switching accounts. */}
        <DropdownMenu>
          <DropdownMenuTrigger asChild disabled={busy}>
            <button
              type="button"
              aria-label={`View the demo as: ${VIEW_AS.find((o) => o.value === current)?.label ?? 'your test account'}`}
              className="inline-flex h-7 items-center gap-1 rounded-xs border border-lavender-strong bg-surface px-2 text-xs font-medium text-navy-800 disabled:opacity-60"
            >
              <span className="hidden sm:inline">View as:</span>
              {VIEW_AS.find((o) => o.value === current)?.label ?? 'Your test account'}
              <ChevronDown className="size-3.5" aria-hidden />
            </button>
          </DropdownMenuTrigger>
          <DropdownMenuContent>
            <DropdownMenuLabel>View the demo as</DropdownMenuLabel>
            <DropdownMenuRadioGroup value={current} onValueChange={(value) => void viewAs(value)}>
              {VIEW_AS.map((o) => (
                <DropdownMenuRadioItem key={o.value} value={o.value}>
                  {o.label}
                </DropdownMenuRadioItem>
              ))}
            </DropdownMenuRadioGroup>
          </DropdownMenuContent>
        </DropdownMenu>
      </div>
    </div>
  )
}
