import { CircleCheck } from 'lucide-react'
import { useId, type ReactNode } from 'react'
import { Controller, useFormContext, useWatch } from 'react-hook-form'
import { AMENITY_ICONS } from '@/components/property/icons'
import { ChipToggle } from '@/components/search/ChipToggle'
import { FormField } from '@/components/ui/form'
import { Input, NativeSelect, Textarea } from '@/components/ui/input'
import { Switch } from '@/components/ui/misc'
import {
  AMENITIES,
  FURNISHING,
  GENDER_POLICIES,
  PETS_POLICIES,
  PROPERTY_CATEGORIES,
  PROPERTY_TYPES,
  SMOKING_POLICIES,
  VISITORS_POLICIES,
} from '@/constants/property'
import type { PropertyFormValues } from '@/features/owner/propertyForm'
import { cn } from '@/utils/cn'
import { fieldAria } from '@/utils/fieldAria'
import { toggleIn } from '@/utils/list'

/** One section of the property editor. */
export function FormCard({
  id,
  title,
  description,
  complete,
  children,
}: {
  id: string
  title: string
  description?: string
  complete?: boolean
  children: ReactNode
}) {
  return (
    <section id={id} aria-labelledby={`${id}-title`} className="scroll-mt-28 rounded-md border border-line bg-surface p-5 md:p-6">
      <div className="mb-5 flex items-start justify-between gap-4">
        <div>
          <h2 id={`${id}-title`} className="text-lg font-semibold tracking-tight">
            {title}
          </h2>
          {description && <p className="mt-0.5 text-sm text-muted">{description}</p>}
        </div>
        {complete && (
          <span className="inline-flex shrink-0 items-center gap-1 text-xs font-medium text-success">
            <CircleCheck className="size-4" aria-hidden />
            Complete
          </span>
        )}
      </div>
      {children}
    </section>
  )
}

function Options<T extends string>({ options }: { options: readonly { value: T; label: string }[] }) {
  return options.map((o) => (
    <option key={o.value} value={o.value}>
      {o.label}
    </option>
  ))
}

const numberOrNull = (value: unknown) => (value === '' || value === null ? null : Number(value))

export function BasicsFields() {
  const id = useId()
  const { register, formState, control } = useFormContext<PropertyFormValues>()
  const { errors } = formState
  const descriptionLength = useWatch({ control, name: 'description' }).length

  return (
    <div className="grid gap-4 sm:grid-cols-2">
      <FormField id={`${id}-name`} label="Listing name" error={errors.name?.message} className="sm:col-span-2" hint="Short and specific, e.g. “Talamban Ladies Boarding House”.">
        <Input id={`${id}-name`} {...fieldAria(`${id}-name`, errors.name?.message, true)} {...register('name')} />
      </FormField>
      <FormField id={`${id}-type`} label="Type of place">
        <NativeSelect id={`${id}-type`} {...register('type')}>
          <Options options={PROPERTY_TYPES} />
        </NativeSelect>
      </FormField>
      <FormField id={`${id}-category`} label="Best for">
        <NativeSelect id={`${id}-category`} {...register('category')}>
          <Options options={PROPERTY_CATEGORIES} />
        </NativeSelect>
      </FormField>
      <FormField id={`${id}-gender`} label="Who can stay">
        <NativeSelect id={`${id}-gender`} {...register('genderPolicy')}>
          <Options options={GENDER_POLICIES} />
        </NativeSelect>
      </FormField>
      <FormField id={`${id}-furnishing`} label="Furnishing">
        <NativeSelect id={`${id}-furnishing`} {...register('furnishing')}>
          <Options options={FURNISHING} />
        </NativeSelect>
      </FormField>
      <FormField id={`${id}-area`} label="Floor area (m²)" optional error={errors.floorAreaSqm?.message}>
        <Input
          id={`${id}-area`}
          type="number"
          inputMode="numeric"
          min={4}
          {...fieldAria(`${id}-area`, errors.floorAreaSqm?.message)}
          {...register('floorAreaSqm', { setValueAs: numberOrNull })}
        />
      </FormField>
      <FormField
        id={`${id}-description`}
        label="Description"
        error={errors.description?.message}
        className="sm:col-span-2"
        aside={<span className="text-xs text-muted tabular-nums">{descriptionLength}/2000</span>}
        hint="What’s nearby, what’s shared, who it suits, and anything renters ask about."
      >
        <Textarea
          id={`${id}-description`}
          rows={6}
          {...fieldAria(`${id}-description`, errors.description?.message, true)}
          {...register('description')}
        />
      </FormField>
    </div>
  )
}

export function TermsFields() {
  const id = useId()
  const { register, formState } = useFormContext<PropertyFormValues>()
  const { errors } = formState
  const money = [
    { name: 'monthlyRent', label: 'Base monthly rent (₱)', hint: 'Used when a renter takes the whole place. Room prices are set per room.' },
    { name: 'securityDeposit', label: 'Security deposit (₱)', hint: 'Enter 0 if there is none.' },
    { name: 'advancePayment', label: 'Advance payment (₱)', hint: 'Enter 0 if there is none.' },
  ] as const

  return (
    <div className="grid gap-4 sm:grid-cols-2">
      {money.map((field) => (
        <FormField key={field.name} id={`${id}-${field.name}`} label={field.label} error={errors[field.name]?.message} hint={field.hint}>
          <Input
            id={`${id}-${field.name}`}
            type="number"
            inputMode="numeric"
            min={0}
            step={100}
            {...fieldAria(`${id}-${field.name}`, errors[field.name]?.message, true)}
            {...register(field.name, { valueAsNumber: true })}
          />
        </FormField>
      ))}
      <FormField id={`${id}-stay`} label="Minimum stay (months)" error={errors.minimumStayMonths?.message}>
        <Input
          id={`${id}-stay`}
          type="number"
          inputMode="numeric"
          min={1}
          max={24}
          {...fieldAria(`${id}-stay`, errors.minimumStayMonths?.message)}
          {...register('minimumStayMonths', { valueAsNumber: true })}
        />
      </FormField>
    </div>
  )
}

export function RulesFields() {
  const id = useId()
  const { register, formState, control } = useFormContext<PropertyFormValues>()
  const { errors } = formState
  const hasCurfew = useWatch({ control, name: 'hasCurfew' })

  return (
    <div className="flex flex-col gap-6">
      <fieldset>
        <legend className="field-label mb-2">Amenities for the whole place</legend>
        <Controller
          control={control}
          name="amenities"
          render={({ field }) => (
            <div className="flex flex-wrap gap-2">
              {AMENITIES.map((amenity) => {
                const Icon = AMENITY_ICONS[amenity.value]
                return (
                  <ChipToggle
                    key={amenity.value}
                    pressed={field.value.includes(amenity.value)}
                    onClick={() => field.onChange(toggleIn(field.value, amenity.value))}
                    icon={<Icon aria-hidden />}
                  >
                    {amenity.label}
                  </ChipToggle>
                )
              })}
            </div>
          )}
        />
      </fieldset>

      <div className="grid gap-4 sm:grid-cols-3">
        <FormField id={`${id}-visitors`} label="Visitors">
          <NativeSelect id={`${id}-visitors`} {...register('visitors')}>
            <Options options={VISITORS_POLICIES} />
          </NativeSelect>
        </FormField>
        <FormField id={`${id}-pets`} label="Pets">
          <NativeSelect id={`${id}-pets`} {...register('pets')}>
            <Options options={PETS_POLICIES} />
          </NativeSelect>
        </FormField>
        <FormField id={`${id}-smoking`} label="Smoking">
          <NativeSelect id={`${id}-smoking`} {...register('smoking')}>
            <Options options={SMOKING_POLICIES} />
          </NativeSelect>
        </FormField>
      </div>

      <div className="flex flex-wrap items-end gap-4">
        <label htmlFor={`${id}-curfew-switch`} className="flex cursor-pointer items-center gap-3 py-2 text-sm font-medium">
          <Controller
            control={control}
            name="hasCurfew"
            render={({ field }) => <Switch id={`${id}-curfew-switch`} checked={field.value} onCheckedChange={field.onChange} />}
          />
          There is a curfew
        </label>
        <FormField
          id={`${id}-curfew`}
          label="Curfew time"
          error={errors.curfewTime?.message}
          className={cn('w-40', !hasCurfew && 'hidden')}
        >
          <Input id={`${id}-curfew`} type="time" {...fieldAria(`${id}-curfew`, errors.curfewTime?.message)} {...register('curfewTime')} />
        </FormField>
      </div>

      <FormField
        id={`${id}-other`}
        label="Other house rules"
        optional
        error={errors.otherRules?.message}
        hint="One rule per line, e.g. “Quiet hours from 10 PM”."
      >
        <Textarea id={`${id}-other`} rows={4} {...fieldAria(`${id}-other`, errors.otherRules?.message, true)} {...register('otherRules')} />
      </FormField>
    </div>
  )
}
