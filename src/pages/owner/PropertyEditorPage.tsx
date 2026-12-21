import { zodResolver } from '@hookform/resolvers/zod'
import { Building, CircleCheck, CircleDashed, Info } from 'lucide-react'
import { useEffect, useMemo, useRef, useState, type FormEvent } from 'react'
import { FormProvider, useForm, useWatch, type FieldErrors } from 'react-hook-form'
import { Link, useBlocker, useNavigate, useParams } from 'react-router'
import { toast } from 'sonner'
import { ConfirmDialog } from '@/components/common/ConfirmDialog'
import { EmptyState, ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { ListingStatusBadge } from '@/components/owner/OwnerBits'
import { BasicsFields, FormCard, RulesFields, TermsFields } from '@/components/owner/property-form/BasicSections'
import { LocationFields, PhotosField, RoomsField } from '@/components/owner/property-form/EditorSections'
import { Button } from '@/components/ui/button'
import { ROUTES } from '@/constants/routes'
import {
  completeSections,
  emptyPropertyValues,
  FORM_SECTIONS,
  propertyFormSchema,
  propertyToValues,
  valuesToDraft,
  type FormSectionId,
  type PropertyFormValues,
} from '@/features/owner/propertyForm'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import { useSession } from '@/stores/session'
import type { Property } from '@/types'

const SECTION_COPY: Record<FormSectionId, string> = {
  basics: 'What kind of place it is and who it suits.',
  location: 'Renters search by distance, so pin the entrance.',
  rooms: 'Each room, bedspace or unit you rent out.',
  terms: 'What a renter pays to move in.',
  rules: 'What’s included and what the house expects.',
  photos: 'Bright, honest photos of the rooms and shared spaces.',
}

function firstErrorSection(errors: FieldErrors<PropertyFormValues>): FormSectionId | null {
  const failing = new Set(Object.keys(errors))
  return FORM_SECTIONS.find((section) => section.fields.some((field) => failing.has(field)))?.id ?? null
}

function Editor({ property }: { property: Property | null }) {
  const navigate = useNavigate()
  const userId = useSession((s) => s.user!.id)
  const defaultValues = useMemo(() => (property ? propertyToValues(property) : emptyPropertyValues()), [property])
  const form = useForm<PropertyFormValues>({ resolver: zodResolver(propertyFormSchema), defaultValues })
  const { handleSubmit, trigger, getValues, reset, control, formState } = form
  const values = useWatch({ control }) as PropertyFormValues
  const complete = completeSections(values)
  const [saving, setSaving] = useState<'draft' | 'submit' | null>(null)

  const status = property?.status ?? 'draft'
  const canSubmit = status === 'draft' || status === 'rejected' || status === 'archived'

  /* ---- Unsaved changes ---- */
  const isDirty = formState.isDirty
  // Read at navigation time: saving resets the form and navigates before the next render.
  const dirtyRef = useRef(false)
  const leaving = useRef(false)
  useEffect(() => {
    dirtyRef.current = isDirty
  }, [isDirty])
  const blocker = useBlocker(
    ({ currentLocation, nextLocation }) =>
      dirtyRef.current && !leaving.current && currentLocation.pathname !== nextLocation.pathname,
  )
  useEffect(() => {
    if (!isDirty) return
    const warn = (event: BeforeUnloadEvent) => event.preventDefault()
    window.addEventListener('beforeunload', warn)
    return () => window.removeEventListener('beforeunload', warn)
  }, [isDirty])

  async function save(formValues: PropertyFormValues, submit: boolean) {
    setSaving(submit ? 'submit' : 'draft')
    try {
      const draft = valuesToDraft(formValues)
      const saved = property
        ? await services.properties.update(property.id, draft, submit)
        : await services.properties.create(userId, draft, submit)
      invalidateData()
      leaving.current = true
      reset(propertyToValues(saved))
      if (submit) {
        if (saved.status === 'active') toast.success('Your listing is live', { description: 'Renters can find it in search now.' })
        else toast.success('Sent for review', { description: 'StayNear usually checks new listings within a day. We’ll notify you.' })
        navigate(ROUTES.owner.properties)
      } else if (saved.status === 'draft' || saved.status === 'rejected' || saved.status === 'archived') {
        toast.success('Draft saved', { description: 'Only you can see it until you submit it for review.' })
        if (!property) navigate(ROUTES.owner.editProperty(saved.id), { replace: true })
        else leaving.current = false
      } else {
        toast.success(saved.status === 'active' ? 'Changes are live' : 'Changes saved')
        navigate(ROUTES.owner.properties)
      }
    } catch (error) {
      leaving.current = false
      toast.error(error instanceof Error ? error.message : 'The listing wasn’t saved. Try again.')
    } finally {
      setSaving(null)
    }
  }

  async function saveDraft() {
    if (!(await trigger('name', { shouldFocus: true }))) {
      toast.error('Name the place before saving the draft.')
      return
    }
    await save(getValues(), false)
  }

  const onInvalid = (errors: FieldErrors<PropertyFormValues>) => {
    const section = firstErrorSection(errors)
    const title = FORM_SECTIONS.find((s) => s.id === section)?.title
    toast.error('Some details are missing', { description: title ? `Start with “${title}”.` : undefined })
    if (section === 'location' || section === 'rooms' || section === 'photos') {
      document.getElementById(section)?.scrollIntoView({ behavior: 'smooth', block: 'start' })
    }
  }

  const submitLabel = canSubmit ? 'Submit for review' : 'Save changes'
  const onPrimary = (event: FormEvent) => handleSubmit((v) => save(v, canSubmit), onInvalid)(event)

  return (
    <FormProvider {...form}>
      <PageHeader
        title={property ? `Edit ${property.name}` : 'Add a property'}
        description={
          property ? (
            <span className="inline-flex flex-wrap items-center gap-2">
              <ListingStatusBadge status={status} />
              {status === 'active' && 'Changes appear on the live listing as soon as you save.'}
              {status === 'pending' && 'StayNear is reviewing this listing. Saved changes are part of the review.'}
            </span>
          ) : (
            'Save a draft any time. Submit it when every section is complete.'
          )
        }
        actions={
          property &&
          status === 'active' && (
            <Button variant="link" asChild>
              <Link to={ROUTES.property(property.id)}>View listing</Link>
            </Button>
          )
        }
      />

      {property?.rejectionReason && (status === 'rejected' || status === 'archived') && (
        <div role="note" className="mb-6 flex gap-3 rounded-md border border-danger/30 bg-danger-soft p-4 text-sm">
          <Info className="mt-0.5 size-4 shrink-0 text-danger" aria-hidden />
          <div>
            <p className="font-medium text-ink">{status === 'rejected' ? 'What to change' : 'Why it was taken down'}</p>
            <p className="mt-0.5 text-ink-soft">{property.rejectionReason}</p>
          </div>
        </div>
      )}

      <div className="xl:grid xl:grid-cols-[minmax(0,1fr)_200px] xl:gap-8">
        <form id="property-form" onSubmit={onPrimary} noValidate className="flex flex-col gap-5">
          <FormCard id="basics" title="Basics" description={SECTION_COPY.basics} complete={complete.has('basics')}>
            <BasicsFields />
          </FormCard>
          <FormCard id="location" title="Location" description={SECTION_COPY.location} complete={complete.has('location')}>
            <LocationFields />
          </FormCard>
          <FormCard id="rooms" title="Rooms" description={SECTION_COPY.rooms} complete={complete.has('rooms')}>
            <RoomsField propertyName={values.name} />
          </FormCard>
          <FormCard id="terms" title="Rent and terms" description={SECTION_COPY.terms} complete={complete.has('terms')}>
            <TermsFields />
          </FormCard>
          <FormCard id="rules" title="Amenities and rules" description={SECTION_COPY.rules} complete={complete.has('rules')}>
            <RulesFields />
          </FormCard>
          <FormCard id="photos" title="Photos" description={SECTION_COPY.photos} complete={complete.has('photos')}>
            <PhotosField />
          </FormCard>
        </form>

        <aside className="hidden xl:block">
          <nav aria-label="Listing sections" className="sticky top-24">
            <p className="field-label pb-2">Sections</p>
            <ol className="flex flex-col gap-0.5">
              {FORM_SECTIONS.map((section) => {
                const done = complete.has(section.id)
                return (
                  <li key={section.id}>
                    <a href={`#${section.id}`} className="flex items-center gap-2 rounded-sm px-2 py-1.5 text-sm hover:bg-page">
                      {done ? (
                        <CircleCheck className="size-4 text-success" aria-hidden />
                      ) : (
                        <CircleDashed className="size-4 text-muted" aria-hidden />
                      )}
                      {section.title}
                      <span className="sr-only">{done ? '(complete)' : '(not complete)'}</span>
                    </a>
                  </li>
                )
              })}
            </ol>
            <p className="mt-3 px-2 text-xs text-muted">
              {complete.size} of {FORM_SECTIONS.length} complete
            </p>
          </nav>
        </aside>
      </div>

      <div className="sticky bottom-0 z-20 -mx-4 mt-6 border-t border-line bg-surface/95 px-4 py-3 backdrop-blur md:-mx-6 md:px-6 lg:mx-0 lg:rounded-md lg:border lg:px-5">
        <div className="flex flex-wrap items-center justify-end gap-x-3 gap-y-2">
          <p className="mr-auto hidden text-xs text-muted sm:block" aria-live="polite">
            {formState.isDirty ? 'Unsaved changes' : property ? 'All changes saved' : 'Nothing saved yet'}
          </p>
          <Button variant="ghost" onClick={() => navigate(ROUTES.owner.properties)}>
            Cancel
          </Button>
          {canSubmit && (
            <Button variant="outline" onClick={saveDraft} loading={saving === 'draft'} disabled={saving !== null}>
              Save draft
            </Button>
          )}
          <Button type="submit" form="property-form" loading={saving === 'submit'} disabled={saving !== null}>
            {submitLabel}
          </Button>
        </div>
      </div>

      <ConfirmDialog
        open={blocker.state === 'blocked'}
        onOpenChange={(open) => {
          if (!open && blocker.state === 'blocked') blocker.reset()
        }}
        title="Leave without saving?"
        description="Your changes to this listing will be lost."
        confirmLabel="Leave"
        cancelLabel="Keep editing"
        destructive
        onConfirm={() => {
          if (blocker.state === 'blocked') blocker.proceed()
        }}
      />
    </FormProvider>
  )
}

export default function PropertyEditorPage() {
  const { propertyId } = useParams()
  const userId = useSession((s) => s.user!.id)
  const { state, reload } = useAsync(
    async () => (propertyId ? ((await services.properties.listByOwner(userId)).find((p) => p.id === propertyId) ?? null) : null),
    [propertyId, userId],
  )

  if (!propertyId) return <Editor key="new" property={null} />
  if (state.status === 'error') return <ErrorState error={state.error} onRetry={reload} />
  const data = state.data
  // Wait for this listing (useAsync keeps the previous result while loading).
  if (data === undefined || (state.status === 'loading' && data?.id !== propertyId)) {
    return <LoadingState label="Loading the listing" />
  }
  if (data === null)
    return (
      <EmptyState
        icon={Building}
        title="This listing isn’t yours or no longer exists"
        description="You can only edit properties you own."
        action={
          <Button asChild variant="outline">
            <Link to={ROUTES.owner.properties}>Back to my properties</Link>
          </Button>
        }
      />
    )
  // Keyed so the form mounts once per listing; background refreshes don't reset it.
  return <Editor key={propertyId} property={data} />
}

