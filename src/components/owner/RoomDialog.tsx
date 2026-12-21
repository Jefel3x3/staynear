import { zodResolver } from '@hookform/resolvers/zod'
import { useId, useState } from 'react'
import { Controller, useForm, useWatch } from 'react-hook-form'
import { AMENITY_ICONS } from '@/components/property/icons'
import { ChipToggle } from '@/components/search/ChipToggle'
import { Button } from '@/components/ui/button'
import { Dialog, DialogContent } from '@/components/ui/dialog'
import { FormAlert, FormField } from '@/components/ui/form'
import { Input, NativeSelect } from '@/components/ui/input'
import { AMENITIES, ROOM_STATUSES, ROOM_TYPES } from '@/constants/property'
import { emptyRoom, roomSchema, type RoomValues } from '@/features/owner/propertyForm'
import type { Room } from '@/types'
import { fieldAria } from '@/utils/fieldAria'
import { toggleIn } from '@/utils/list'

/** Amenities that make sense per room; the rest are set on the whole property. */
const ROOM_AMENITIES = AMENITIES.filter((a) =>
  ['aircon', 'electric-fan', 'private-bathroom', 'shared-bathroom', 'furnished', 'wifi'].includes(a.value),
)

interface RoomDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  /** null adds a new room */
  room: Room | null
  /** Shown above the title, e.g. the property name */
  context?: string
  onSave: (room: Room) => void | Promise<void>
}

function RoomForm({ room, context, onSave, onCancel }: Omit<RoomDialogProps, 'open' | 'onOpenChange'> & { onCancel: () => void }) {
  const id = useId()
  const [submitError, setSubmitError] = useState<string | null>(null)
  const { register, handleSubmit, formState, control } = useForm<RoomValues>({
    resolver: zodResolver(roomSchema),
    defaultValues: room ?? emptyRoom(),
  })
  const { errors, isSubmitting } = formState
  const type = useWatch({ control, name: 'type' })
  const perPerson = type === 'bedspace' || type === 'shared'

  async function submit(values: RoomValues) {
    setSubmitError(null)
    try {
      // Keep status honest: a room can't be open when every slot is taken.
      const status = values.status === 'available' && values.occupied >= values.capacity ? 'full' : values.status
      await onSave({ ...values, status })
    } catch (error) {
      setSubmitError(error instanceof Error ? error.message : 'The room wasn’t saved. Try again.')
    }
  }

  return (
    <DialogContent
      eyebrow={context}
      title={room ? `Edit ${room.name}` : 'Add a room'}
      description="Each room or unit has its own price and capacity."
      footer={
        <>
          <Button variant="ghost" onClick={onCancel}>
            Cancel
          </Button>
          <Button type="submit" form={`${id}-form`} loading={isSubmitting}>
            {room ? 'Save room' : 'Add room'}
          </Button>
        </>
      }
    >
      <form id={`${id}-form`} onSubmit={handleSubmit(submit)} noValidate className="grid gap-4 sm:grid-cols-2">
        <FormField id={`${id}-name`} label="Room name" error={errors.name?.message}>
          <Input id={`${id}-name`} placeholder="Room 2A" {...fieldAria(`${id}-name`, errors.name?.message)} {...register('name')} />
        </FormField>
        <FormField id={`${id}-type`} label="Type">
          <NativeSelect id={`${id}-type`} {...register('type')}>
            {ROOM_TYPES.map((t) => (
              <option key={t.value} value={t.value}>
                {t.label}
              </option>
            ))}
          </NativeSelect>
        </FormField>
        <FormField
          id={`${id}-price`}
          label={perPerson ? 'Price per person (₱/mo)' : 'Monthly price (₱)'}
          error={errors.price?.message}
        >
          <Input
            id={`${id}-price`}
            type="number"
            inputMode="numeric"
            min={500}
            step={100}
            {...fieldAria(`${id}-price`, errors.price?.message)}
            {...register('price', { valueAsNumber: true })}
          />
        </FormField>
        <FormField id={`${id}-status`} label="Status">
          <NativeSelect id={`${id}-status`} {...register('status')}>
            {ROOM_STATUSES.map((s) => (
              <option key={s.value} value={s.value}>
                {s.label}
              </option>
            ))}
          </NativeSelect>
        </FormField>
        <FormField id={`${id}-capacity`} label={perPerson ? 'Beds' : 'People who can stay'} error={errors.capacity?.message}>
          <Input
            id={`${id}-capacity`}
            type="number"
            inputMode="numeric"
            min={1}
            {...fieldAria(`${id}-capacity`, errors.capacity?.message)}
            {...register('capacity', { valueAsNumber: true })}
          />
        </FormField>
        <FormField id={`${id}-occupied`} label={perPerson ? 'Beds taken' : 'People staying now'} error={errors.occupied?.message}>
          <Input
            id={`${id}-occupied`}
            type="number"
            inputMode="numeric"
            min={0}
            {...fieldAria(`${id}-occupied`, errors.occupied?.message)}
            {...register('occupied', { valueAsNumber: true })}
          />
        </FormField>
        <fieldset className="sm:col-span-2">
          <legend className="field-label mb-2">In this room</legend>
          <Controller
            control={control}
            name="amenities"
            render={({ field }) => (
              <div className="flex flex-wrap gap-2">
                {ROOM_AMENITIES.map((amenity) => {
                  const Icon = AMENITY_ICONS[amenity.value]
                  return (
                    <ChipToggle
                      key={amenity.value}
                      pressed={field.value.includes(amenity.value)}
                      onClick={() => field.onChange(toggleIn(field.value, amenity.value))}
                      icon={<Icon className="size-4" aria-hidden />}
                    >
                      {amenity.label}
                    </ChipToggle>
                  )
                })}
              </div>
            )}
          />
        </fieldset>
        {submitError && (
          <div className="sm:col-span-2">
            <FormAlert>{submitError}</FormAlert>
          </div>
        )}
      </form>
    </DialogContent>
  )
}

export function RoomDialog({ open, onOpenChange, room, context, onSave }: RoomDialogProps) {
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      {/* Mounted only while open, so each opening starts from the room's saved values. */}
      {open && <RoomForm key={room?.id ?? 'new'} room={room} context={context} onSave={onSave} onCancel={() => onOpenChange(false)} />}
    </Dialog>
  )
}
