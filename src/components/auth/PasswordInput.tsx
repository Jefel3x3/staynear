import { Check, Eye, EyeOff } from 'lucide-react'
import { useState, type ComponentProps } from 'react'
import { Input } from '@/components/ui/input'
import { PASSWORD_RULES } from '@/features/auth/schemas'
import { cn } from '@/utils/cn'

/** Password field with a show/hide button. */
export function PasswordInput({ className, ...props }: Omit<ComponentProps<'input'>, 'type'>) {
  const [visible, setVisible] = useState(false)
  return (
    <div className="relative">
      <Input type={visible ? 'text' : 'password'} className={cn('pr-11', className)} {...props} />
      <button
        type="button"
        onClick={() => setVisible((v) => !v)}
        className="absolute top-1/2 right-1 grid size-9 -translate-y-1/2 place-items-center rounded-xs text-muted hover:text-ink"
        aria-label={visible ? 'Hide password' : 'Show password'}
        aria-pressed={visible}
      >
        {visible ? <EyeOff className="size-4" aria-hidden /> : <Eye className="size-4" aria-hidden />}
      </button>
    </div>
  )
}

/** Live checklist under a new-password field. */
export function PasswordRules({ value, id }: { value: string; id?: string }) {
  return (
    <ul id={id} className="flex flex-wrap gap-x-4 gap-y-1 text-xs" aria-label="Password requirements">
      {PASSWORD_RULES.map((rule) => {
        const met = rule.test(value)
        return (
          <li key={rule.id} className={cn('flex items-center gap-1', met ? 'text-success' : 'text-muted')}>
            <Check className={cn('size-3.5', !met && 'opacity-30')} aria-hidden />
            {rule.label}
            <span className="sr-only">{met ? '(done)' : '(missing)'}</span>
          </li>
        )
      })}
    </ul>
  )
}
