import { zodResolver } from '@hookform/resolvers/zod'
import { BadgeCheck, ExternalLink } from 'lucide-react'
import { useId, useState } from 'react'
import { useForm, useWatch } from 'react-hook-form'
import { Link } from 'react-router'
import { toast } from 'sonner'
import { Button } from '@/components/ui/button'
import { FormAlert, FormField } from '@/components/ui/form'
import { fieldAria } from '@/utils/fieldAria'
import { Input, NativeSelect, Textarea } from '@/components/ui/input'
import { Badge } from '@/components/ui/misc'
import { OCCUPATIONS } from '@/constants/people'
import { ROUTES } from '@/constants/routes'
import { makeRenterProfileSchema, todayISO, type RenterProfileValues } from '@/features/account/schemas'
import { services } from '@/services'
import { useSession } from '@/stores/session'
import type { User } from '@/types'

const PRESENTATION_MAX = 600

function toValues(user: User): RenterProfileValues {
  const profile = user.renterProfile
  return {
    budgetMonthly: profile?.budgetMonthly ?? 5000,
    occupation: profile?.occupation ?? 'student',
    occupationDetail: profile?.occupationDetail ?? '',
    schoolOrWorkplace: profile?.schoolOrWorkplace ?? '',
    preferredMoveIn: profile?.preferredMoveIn?.slice(0, 10) ?? '',
    occupants: profile?.occupants ?? 1,
    presentation: profile?.presentation ?? '',
  }
}

/** What owners see when this person sends an inquiry. */
export function RenterProfileForm({ user }: { user: User }) {
  const id = useId()
  const setUser = useSession((s) => s.setUser)
  const [today] = useState(todayISO)
  const [schema] = useState(() => makeRenterProfileSchema(today))
  const [submitError, setSubmitError] = useState<string | null>(null)
  const { register, handleSubmit, formState, reset, control } = useForm<RenterProfileValues>({
    resolver: zodResolver(schema),
    defaultValues: toValues(user),
  })
  const { errors, isSubmitting, isDirty } = formState
  const occupation = useWatch({ control, name: 'occupation' })
  const presentationLength = useWatch({ control, name: 'presentation' }).length
  const detailHint = OCCUPATIONS.find((o) => o.value === occupation)?.detailHint
  const hasProfile = user.renterProfile !== null

  async function submit(values: RenterProfileValues) {
    setSubmitError(null)
    try {
      const updated = await services.users.updateRenterProfile(user.id, {
        ...values,
        preferredMoveIn: values.preferredMoveIn || null,
        // Set by StayNear after an ID check; the service ignores what the browser sends.
        certified: user.renterProfile?.certified ?? false,
      })
      setUser(updated)
      reset(toValues(updated))
      toast.success(hasProfile ? 'Renter profile saved' : 'Renter profile created', {
        description: 'Owners will see it with your next inquiry.',
      })
    } catch (error) {
      setSubmitError(error instanceof Error ? error.message : 'Your profile wasn’t saved. Try again.')
    }
  }

  return (
    <form onSubmit={handleSubmit(submit)} noValidate className="flex flex-col gap-4">
      <div className="flex flex-wrap items-center gap-2 text-sm">
        {user.renterProfile?.certified ? (
          <Badge tone="ink">
            <BadgeCheck aria-hidden />
            ID checked by StayNear
          </Badge>
        ) : (
          <Badge>ID not checked yet</Badge>
        )}
        {hasProfile && (
          <Link
            to={ROUTES.renterProfile(user.id)}
            className="ml-auto inline-flex items-center gap-1 text-sm font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink"
          >
            See it as an owner would
            <ExternalLink className="size-3.5" aria-hidden />
          </Link>
        )}
      </div>

      <div className="grid gap-4 sm:grid-cols-2">
        <FormField id={`${id}-occupation`} label="Occupation">
          <NativeSelect id={`${id}-occupation`} {...register('occupation')}>
            {OCCUPATIONS.map((o) => (
              <option key={o.value} value={o.value}>
                {o.label}
              </option>
            ))}
          </NativeSelect>
        </FormField>
        <FormField id={`${id}-detail`} label="Details" optional error={errors.occupationDetail?.message} hint={detailHint}>
          <Input id={`${id}-detail`} {...fieldAria(`${id}-detail`, errors.occupationDetail?.message, true)} {...register('occupationDetail')} />
        </FormField>
        <FormField
          id={`${id}-school`}
          label={occupation === 'student' ? 'School' : 'Workplace'}
          optional
          error={errors.schoolOrWorkplace?.message}
          className="sm:col-span-2"
        >
          <Input
            id={`${id}-school`}
            placeholder={occupation === 'student' ? 'University of San Carlos' : 'Company or area, e.g. Cebu IT Park'}
            {...fieldAria(`${id}-school`, errors.schoolOrWorkplace?.message)}
            {...register('schoolOrWorkplace')}
          />
        </FormField>
        <FormField id={`${id}-budget`} label="Monthly budget (₱)" error={errors.budgetMonthly?.message}>
          <Input
            id={`${id}-budget`}
            type="number"
            inputMode="numeric"
            min={500}
            step={100}
            {...fieldAria(`${id}-budget`, errors.budgetMonthly?.message)}
            {...register('budgetMonthly', { valueAsNumber: true })}
          />
        </FormField>
        <FormField id={`${id}-occupants`} label="People staying" error={errors.occupants?.message}>
          <Input
            id={`${id}-occupants`}
            type="number"
            inputMode="numeric"
            min={1}
            max={10}
            {...fieldAria(`${id}-occupants`, errors.occupants?.message)}
            {...register('occupants', { valueAsNumber: true })}
          />
        </FormField>
        <FormField id={`${id}-movein`} label="Preferred move-in" optional error={errors.preferredMoveIn?.message}>
          <Input
            id={`${id}-movein`}
            type="date"
            min={today}
            {...fieldAria(`${id}-movein`, errors.preferredMoveIn?.message)}
            {...register('preferredMoveIn')}
          />
        </FormField>
      </div>

      <FormField
        id={`${id}-about`}
        label="About you"
        optional
        error={errors.presentation?.message}
        aside={
          <span className="text-xs text-muted tabular-nums">
            {presentationLength}/{PRESENTATION_MAX}
          </span>
        }
        hint="Your routine, who you’ll live with, and anything an owner should know."
      >
        <Textarea
          id={`${id}-about`}
          rows={5}
          {...fieldAria(`${id}-about`, errors.presentation?.message, true)}
          {...register('presentation')}
        />
      </FormField>

      {submitError && <FormAlert>{submitError}</FormAlert>}
      <div className="flex gap-2">
        <Button type="submit" loading={isSubmitting} disabled={hasProfile && !isDirty}>
          {hasProfile ? 'Save renter profile' : 'Create renter profile'}
        </Button>
        {isDirty && (
          <Button type="button" variant="ghost" onClick={() => reset()}>
            Cancel
          </Button>
        )}
      </div>
    </form>
  )
}
