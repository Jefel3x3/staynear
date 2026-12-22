import { zodResolver } from '@hookform/resolvers/zod'
import { BadgeCheck, Camera, Trash2 } from 'lucide-react'
import { useId, useRef, useState, type ChangeEvent } from 'react'
import { useForm } from 'react-hook-form'
import { Link } from 'react-router'
import { toast } from 'sonner'
import { Button } from '@/components/ui/button'
import { FormAlert, FormField } from '@/components/ui/form'
import { fieldAria } from '@/utils/fieldAria'
import { Input } from '@/components/ui/input'
import { Avatar, Badge } from '@/components/ui/misc'
import { CITIES } from '@/constants/locations'
import { ROUTES } from '@/constants/routes'
import { profileSchema, type ProfileValues } from '@/features/account/schemas'
import { normalizePhone } from '@/features/auth/schemas'
import { IS_DEMO, services } from '@/services'
import { useSession } from '@/stores/session'
import type { User } from '@/types'

const MAX_PHOTO_BYTES = 5 * 1024 * 1024
const PHOTO_TYPES = ['image/jpeg', 'image/png', 'image/webp']

/** Profile photo. Demo: the picked file is kept as an object URL in this tab only. */
function AvatarPicker({ user }: { user: User }) {
  const setUser = useSession((s) => s.setUser)
  const inputRef = useRef<HTMLInputElement>(null)
  const [busy, setBusy] = useState(false)

  async function save(avatarUrl: string | null) {
    setBusy(true)
    const previous = user.avatarUrl
    try {
      setUser(await services.users.update(user.id, { avatarUrl }))
      if (previous?.startsWith('blob:')) URL.revokeObjectURL(previous)
      toast.success(avatarUrl ? 'Photo updated' : 'Photo removed')
    } catch (error) {
      if (avatarUrl?.startsWith('blob:')) URL.revokeObjectURL(avatarUrl)
      toast.error(error instanceof Error ? error.message : 'Your photo wasn’t saved.')
    } finally {
      setBusy(false)
    }
  }

  function onPick(event: ChangeEvent<HTMLInputElement>) {
    const file = event.target.files?.[0]
    event.target.value = ''
    if (!file) return
    if (!PHOTO_TYPES.includes(file.type)) return void toast.error('Use a JPG, PNG or WebP photo.')
    if (file.size > MAX_PHOTO_BYTES) return void toast.error('Use a photo smaller than 5 MB.')
    void save(URL.createObjectURL(file))
  }

  return (
    <div className="flex items-center gap-4">
      <Avatar name={user.fullName} src={user.avatarUrl} size={72} />
      <div className="flex flex-col items-start gap-1.5">
        <div className="flex flex-wrap gap-2">
          <Button type="button" variant="outline" size="sm" loading={busy} onClick={() => inputRef.current?.click()}>
            <Camera aria-hidden />
            {user.avatarUrl ? 'Change photo' : 'Add a photo'}
          </Button>
          {user.avatarUrl && (
            <Button type="button" variant="ghost" size="sm" disabled={busy} onClick={() => void save(null)}>
              <Trash2 aria-hidden />
              Remove
            </Button>
          )}
        </div>
        <p className="text-xs text-muted">
          JPG, PNG or WebP, up to 5 MB.{IS_DEMO && ' Demo: the photo stays in this tab only.'}
        </p>
        <input ref={inputRef} type="file" accept={PHOTO_TYPES.join(',')} className="sr-only" tabIndex={-1} aria-hidden onChange={onPick} />
      </div>
    </div>
  )
}

export function ProfileForm({ user }: { user: User }) {
  const id = useId()
  const setUser = useSession((s) => s.setUser)
  const [submitError, setSubmitError] = useState<string | null>(null)
  const { register, handleSubmit, formState, reset } = useForm<ProfileValues>({
    resolver: zodResolver(profileSchema),
    defaultValues: { fullName: user.fullName, phoneNumber: user.phoneNumber ?? '', city: user.city ?? '' },
  })
  const { errors, isSubmitting, isDirty } = formState

  async function submit(values: ProfileValues) {
    setSubmitError(null)
    try {
      const updated = await services.users.update(user.id, {
        fullName: values.fullName,
        phoneNumber: normalizePhone(values.phoneNumber),
        city: values.city || null,
      })
      setUser(updated)
      reset({ fullName: updated.fullName, phoneNumber: updated.phoneNumber ?? '', city: updated.city ?? '' })
      toast.success('Profile saved')
    } catch (error) {
      setSubmitError(error instanceof Error ? error.message : 'Your changes weren’t saved. Try again.')
    }
  }

  return (
    <div className="flex flex-col gap-6">
      <AvatarPicker user={user} />

      <div className="flex flex-wrap items-center gap-x-3 gap-y-1 rounded-sm bg-page px-3.5 py-3 text-sm">
        <span className="text-muted">Email</span>
        <span className="font-medium text-ink">{user.email}</span>
        {user.emailVerified ? (
          <Badge tone="success">
            <BadgeCheck aria-hidden />
            Verified
          </Badge>
        ) : (
          <>
            <Badge tone="warning">Not verified</Badge>
            <Link to={`${ROUTES.verifyEmail}?next=${encodeURIComponent(ROUTES.account)}`} className="text-sm font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
              Verify now
            </Link>
          </>
        )}
      </div>

      <form onSubmit={handleSubmit(submit)} noValidate className="grid gap-4 sm:grid-cols-2">
        <FormField id={`${id}-name`} label="Full name" error={errors.fullName?.message} className="sm:col-span-2">
          <Input id={`${id}-name`} autoComplete="name" {...fieldAria(`${id}-name`, errors.fullName?.message)} {...register('fullName')} />
        </FormField>
        <FormField
          id={`${id}-phone`}
          label="Mobile number"
          optional
          error={errors.phoneNumber?.message}
          hint="Owners see it only after they accept your inquiry."
        >
          <Input
            id={`${id}-phone`}
            type="tel"
            inputMode="tel"
            autoComplete="tel"
            placeholder="0917 555 0142"
            {...fieldAria(`${id}-phone`, errors.phoneNumber?.message, true)}
            {...register('phoneNumber')}
          />
        </FormField>
        <FormField id={`${id}-city`} label="City you live in" optional error={errors.city?.message}>
          <Input id={`${id}-city`} list={`${id}-cities`} autoComplete="address-level2" {...fieldAria(`${id}-city`, errors.city?.message)} {...register('city')} />
          <datalist id={`${id}-cities`}>
            {CITIES.map((c) => (
              <option key={c.city} value={c.city} />
            ))}
          </datalist>
        </FormField>
        {submitError && (
          <div className="sm:col-span-2">
            <FormAlert>{submitError}</FormAlert>
          </div>
        )}
        <div className="flex gap-2 sm:col-span-2">
          <Button type="submit" loading={isSubmitting} disabled={!isDirty}>
            Save profile
          </Button>
          {isDirty && (
            <Button type="button" variant="ghost" onClick={() => reset()}>
              Cancel
            </Button>
          )}
        </div>
      </form>
    </div>
  )
}
