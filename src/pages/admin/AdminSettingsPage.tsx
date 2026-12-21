import { zodResolver } from '@hookform/resolvers/zod'
import { useId, useState, type ReactNode } from 'react'
import { Controller, useForm, useWatch } from 'react-hook-form'
import { toast } from 'sonner'
import { ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { Button } from '@/components/ui/button'
import { FormAlert, FormField } from '@/components/ui/form'
import { Input, Textarea } from '@/components/ui/input'
import { Switch } from '@/components/ui/misc'
import { ANNOUNCEMENT_MAX, settingsSchema, toPlatformSettings, toSettingsValues, type SettingsValues } from '@/features/admin/settingsForm'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import type { PlatformSettings } from '@/types'
import { fieldAria } from '@/utils/fieldAria'

function SwitchRow({ id, title, hint, children }: { id: string; title: string; hint: ReactNode; children: ReactNode }) {
  return (
    <div className="flex items-start justify-between gap-4">
      <div className="min-w-0">
        <label htmlFor={id} className="font-medium">
          {title}
        </label>
        <p id={`${id}-hint`} className="mt-0.5 text-sm text-muted">
          {hint}
        </p>
      </div>
      {children}
    </div>
  )
}

function SettingsForm({ settings }: { settings: PlatformSettings }) {
  const id = useId()
  const [submitError, setSubmitError] = useState<string | null>(null)
  const { register, control, handleSubmit, formState, reset } = useForm<SettingsValues>({
    resolver: zodResolver(settingsSchema),
    defaultValues: toSettingsValues(settings),
  })
  const { errors, isSubmitting, isDirty } = formState
  const announcement = useWatch({ control, name: 'announcement' })
  const autoHide = useWatch({ control, name: 'autoHide' })

  async function submit(values: SettingsValues) {
    setSubmitError(null)
    try {
      const saved = await services.settings.update(toPlatformSettings(values))
      reset(toSettingsValues(saved))
      invalidateData()
      toast.success('Settings saved', { description: 'They apply right away. Demo: until you reload the page.' })
    } catch (error) {
      setSubmitError(error instanceof Error ? error.message : 'Your changes weren’t saved. Try again.')
    }
  }

  return (
    <form onSubmit={(e) => void handleSubmit(submit)(e)} noValidate className="flex max-w-2xl flex-col gap-6">
      {submitError && <FormAlert>{submitError}</FormAlert>}

      <section aria-labelledby={`${id}-a`} className="rounded-md border border-line bg-surface p-4 md:p-5">
        <h2 id={`${id}-a`} className="mb-3 font-semibold">
          Announcement
        </h2>
        <FormField
          id={`${id}-announcement`}
          label="Message at the top of every page"
          hint="Leave it empty to show nothing. People can hide it until the text changes."
          error={errors.announcement?.message}
          aside={
            <span className={announcement.length > ANNOUNCEMENT_MAX ? 'text-xs text-danger' : 'text-xs text-muted'}>
              {announcement.length}/{ANNOUNCEMENT_MAX}
            </span>
          }
        >
          <Textarea
            id={`${id}-announcement`}
            rows={3}
            placeholder="e.g. Classes start June 16. Book a visit early."
            {...fieldAria(`${id}-announcement`, errors.announcement?.message, true)}
            {...register('announcement')}
          />
        </FormField>
      </section>

      <section aria-labelledby={`${id}-l`} className="flex flex-col gap-5 rounded-md border border-line bg-surface p-4 md:p-5">
        <h2 id={`${id}-l`} className="font-semibold">
          Listings
        </h2>
        <SwitchRow
          id={`${id}-review`}
          title="Review listings before they go live"
          hint="When this is off, a listing goes live as soon as the owner submits it."
        >
          <Controller
            control={control}
            name="requireListingReview"
            render={({ field }) => (
              <Switch id={`${id}-review`} aria-describedby={`${id}-review-hint`} checked={field.value} onCheckedChange={field.onChange} />
            )}
          />
        </SwitchRow>
        <SwitchRow
          id={`${id}-autohide`}
          title="Hide listings with many open reports"
          hint="The listing leaves search until you close enough of its reports. The owner can still see it."
        >
          <Controller
            control={control}
            name="autoHide"
            render={({ field }) => (
              <Switch id={`${id}-autohide`} aria-describedby={`${id}-autohide-hint`} checked={field.value} onCheckedChange={field.onChange} />
            )}
          />
        </SwitchRow>
        {autoHide && (
          <FormField id={`${id}-threshold`} label="Open reports before hiding" hint="A whole number from 1 to 50." error={errors.threshold?.message} className="max-w-48">
            <Input id={`${id}-threshold`} inputMode="numeric" {...fieldAria(`${id}-threshold`, errors.threshold?.message, true)} {...register('threshold')} />
          </FormField>
        )}
      </section>

      <div className="flex flex-wrap gap-2">
        <Button type="submit" loading={isSubmitting} disabled={!isDirty}>
          Save settings
        </Button>
        <Button type="button" variant="ghost" disabled={!isDirty || isSubmitting} onClick={() => reset()}>
          Undo changes
        </Button>
      </div>
    </form>
  )
}

export default function AdminSettingsPage() {
  // Load once: saving resets the form from the saved values, so a reload isn't needed.
  const { state, reload } = useAsync(() => services.settings.get(), [])
  return (
    <>
      <PageHeader title="Platform settings" description="Rules that apply to everyone on StayNear." />
      {state.status === 'error' && !state.data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : !state.data ? (
        <LoadingState label="Loading settings" />
      ) : (
        <SettingsForm settings={state.data} />
      )}
    </>
  )
}
