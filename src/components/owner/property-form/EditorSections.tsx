import { ArrowDown, ArrowUp, BedDouble, ImagePlus, MapPin, Pencil, Star, Trash2 } from 'lucide-react'
import { useId, useMemo, useRef, useState, type ChangeEvent } from 'react'
import { Controller, useFormContext, useWatch } from 'react-hook-form'
import { MapView } from '@/components/map/MapView'
import { RoomDialog } from '@/components/owner/RoomDialog'
import { RoomStatusBadge } from '@/components/owner/OwnerBits'
import { Button } from '@/components/ui/button'
import { FormField } from '@/components/ui/form'
import { Input, NativeSelect } from '@/components/ui/input'
import { CITIES } from '@/constants/locations'
import { labelOf, ROOM_TYPES } from '@/constants/property'
import { tempId, type PropertyFormValues } from '@/features/owner/propertyForm'
import type { PropertyPhoto, Room } from '@/types'
import { formatPeso, pluralize } from '@/utils/format'
import { fieldAria } from '@/utils/fieldAria'
import { Img } from '@/components/ui/img'

/* ---------- Location ---------- */

const PROVINCES = [...new Set(CITIES.map((c) => c.province))].sort()

export function LocationFields() {
  const id = useId()
  const { register, formState, control, setValue } = useFormContext<PropertyFormValues>()
  const { errors } = formState
  const [province, cityName, lat, lng] = useWatch({ control, name: ['province', 'city', 'lat', 'lng'] })
  const cities = CITIES.filter((c) => c.province === province)
  const city = CITIES.find((c) => c.city === cityName)
  const pin = lat !== null && lng !== null ? { lat, lng } : null
  // Fit the map to the city (and the saved pin) once; moving the pin shouldn't re-zoom it.
  const [initial] = useState(() => ({ pin, city: cityName }))
  const fitTo = useMemo(() => {
    if (!city) return undefined
    const centre = { lat: city.lat, lng: city.lng }
    return initial.pin && initial.city === city.city ? [centre, initial.pin] : [centre]
  }, [city, initial])

  const setPin = (point: { lat: number; lng: number } | null) => {
    setValue('lat', point?.lat ?? null, { shouldDirty: true, shouldValidate: formState.isSubmitted })
    setValue('lng', point?.lng ?? null, { shouldDirty: true })
  }

  const provinceField = register('province')
  const cityField = register('city')

  return (
    <div className="grid gap-4 sm:grid-cols-2">
      <FormField id={`${id}-province`} label="Province" error={errors.province?.message}>
        <NativeSelect
          id={`${id}-province`}
          {...fieldAria(`${id}-province`, errors.province?.message)}
          {...provinceField}
          onChange={(e) => {
            void provinceField.onChange(e)
            setValue('city', '', { shouldDirty: true })
            setPin(null)
          }}
        >
          <option value="">Choose a province</option>
          {PROVINCES.map((p) => (
            <option key={p} value={p}>
              {p}
            </option>
          ))}
        </NativeSelect>
      </FormField>
      <FormField id={`${id}-city`} label="City or municipality" error={errors.city?.message}>
        <NativeSelect
          id={`${id}-city`}
          disabled={!province}
          {...fieldAria(`${id}-city`, errors.city?.message)}
          {...cityField}
          onChange={(e) => {
            void cityField.onChange(e)
            setPin(null)
          }}
        >
          <option value="">{province ? 'Choose a city' : 'Choose the province first'}</option>
          {cities.map((c) => (
            <option key={c.city} value={c.city}>
              {c.city}
            </option>
          ))}
        </NativeSelect>
      </FormField>
      <FormField id={`${id}-barangay`} label="Barangay" error={errors.barangay?.message}>
        <Input id={`${id}-barangay`} list={`${id}-barangays`} autoComplete="off" {...fieldAria(`${id}-barangay`, errors.barangay?.message)} {...register('barangay')} />
        <datalist id={`${id}-barangays`}>
          {city?.barangays.map((b) => <option key={b} value={b} />)}
        </datalist>
      </FormField>
      <FormField id={`${id}-street`} label="Street address" error={errors.street?.message} hint="Renters see the street only after you accept their inquiry.">
        <Input id={`${id}-street`} autoComplete="off" {...fieldAria(`${id}-street`, errors.street?.message, true)} {...register('street')} />
      </FormField>
      <FormField
        id={`${id}-landmark`}
        label="Nearby landmark"
        optional
        error={errors.landmark?.message}
        className="sm:col-span-2"
        hint="E.g. “5-minute walk to USC Talamban”."
      >
        <Input id={`${id}-landmark`} {...fieldAria(`${id}-landmark`, errors.landmark?.message, true)} {...register('landmark')} />
      </FormField>

      <div className="sm:col-span-2">
        <div className="mb-1.5 flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1">
          <p id={`${id}-pin-label`} className="field-label">
            Pin on the map
          </p>
          {city && (
            <Button variant="link" size="sm" className="h-auto px-0" onClick={() => setPin({ lat: city.lat, lng: city.lng })}>
              {pin ? 'Reset to the city centre' : 'Pin at the city centre'}
            </Button>
          )}
        </div>
        {city ? (
          <MapView
            markers={[]}
            fitTo={fitTo}
            focus={pin ? { position: pin, label: 'Your place' } : null}
            onPick={setPin}
            className="h-72 rounded-md border border-line md:h-80"
          />
        ) : (
          <div className="grid h-40 place-items-center rounded-md border border-dashed border-line bg-page px-6 text-center text-sm text-muted">
            Choose the province and city first. Then click the map where the place is.
          </div>
        )}
        <p className="mt-1.5 text-xs text-muted" aria-live="polite">
          {pin
            ? `Pinned at ${pin.lat.toFixed(4)}, ${pin.lng.toFixed(4)}. Click the map again to move it.`
            : city
              ? 'Click the map where the entrance is. Search results use this point to measure distance.'
              : null}
        </p>
        {errors.lat?.message && (
          <p className="mt-1 flex items-center gap-1 text-xs text-danger">
            <MapPin className="size-3.5" aria-hidden />
            {errors.lat.message}
          </p>
        )}
      </div>
    </div>
  )
}

/* ---------- Rooms ---------- */

export function RoomsField({ propertyName }: { propertyName: string }) {
  const { control, formState } = useFormContext<PropertyFormValues>()
  const [editing, setEditing] = useState<{ room: Room | null } | null>(null)
  const roomsError = formState.errors.rooms?.message ?? formState.errors.rooms?.root?.message

  return (
    <Controller
      control={control}
      name="rooms"
      render={({ field }) => {
        const rooms = field.value
        const save = (room: Room) => {
          const exists = rooms.some((r) => r.id === room.id && room.id)
          field.onChange(exists ? rooms.map((r) => (r.id === room.id ? room : r)) : [...rooms, { ...room, id: tempId('room') }])
          setEditing(null)
        }
        return (
          <div>
            {rooms.length > 0 ? (
              <ul className="divide-y divide-line rounded-md border border-line">
                {rooms.map((room) => (
                  <li key={room.id} className="flex flex-wrap items-center gap-x-4 gap-y-2 px-4 py-3">
                    <div className="min-w-0 flex-1 basis-48">
                      <p className="font-medium">{room.name}</p>
                      <p className="text-sm text-muted">
                        {labelOf(ROOM_TYPES, room.type)} · {formatPeso(room.price)}
                        {room.type === 'bedspace' || room.type === 'shared' ? ' per person' : ''} ·{' '}
                        {room.occupied}/{room.capacity} {pluralize(room.capacity, 'slot')} taken
                      </p>
                    </div>
                    <RoomStatusBadge status={room.status} />
                    <div className="flex gap-1">
                      <Button variant="ghost" size="icon" aria-label={`Edit ${room.name}`} onClick={() => setEditing({ room })}>
                        <Pencil />
                      </Button>
                      <Button
                        variant="ghost"
                        size="icon"
                        aria-label={`Remove ${room.name}`}
                        onClick={() => field.onChange(rooms.filter((r) => r.id !== room.id))}
                      >
                        <Trash2 />
                      </Button>
                    </div>
                  </li>
                ))}
              </ul>
            ) : (
              <div className="flex flex-col items-center rounded-md border border-dashed border-line bg-page px-6 py-8 text-center">
                <BedDouble className="mb-2 size-6 text-muted" aria-hidden />
                <p className="text-sm text-muted">Add each room, bedspace or unit you rent out, with its own price.</p>
              </div>
            )}
            {roomsError && <p className="mt-2 text-xs text-danger">{roomsError}</p>}
            <Button variant="outline" className="mt-3" onClick={() => setEditing({ room: null })}>
              Add a room
            </Button>
            <RoomDialog
              open={editing !== null}
              onOpenChange={(open) => !open && setEditing(null)}
              room={editing?.room ?? null}
              context={propertyName || undefined}
              onSave={save}
            />
          </div>
        )
      }}
    />
  )
}

/* ---------- Photos ---------- */

const MAX_PHOTOS = 12
const MAX_BYTES = 8 * 1024 * 1024

function move<T>(list: T[], from: number, to: number): T[] {
  const next = [...list]
  const [item] = next.splice(from, 1)
  if (item !== undefined) next.splice(to, 0, item)
  return next
}

export function PhotosField() {
  const id = useId()
  const inputRef = useRef<HTMLInputElement>(null)
  const { control, formState, register } = useFormContext<PropertyFormValues>()
  const [skipped, setSkipped] = useState<string | null>(null)
  const photoErrors = formState.errors.photos

  return (
    <Controller
      control={control}
      name="photos"
      render={({ field }) => {
        const photos = field.value
        const onFiles = (event: ChangeEvent<HTMLInputElement>) => {
          const files = [...(event.target.files ?? [])]
          event.target.value = ''
          const room = MAX_PHOTOS - photos.length
          const usable = files.filter((f) => f.type.startsWith('image/') && f.size <= MAX_BYTES)
          const added: PropertyPhoto[] = usable.slice(0, room).map((file) => {
            // Demo: the photo stays in this browser tab only. The backend phase uploads it.
            const url = URL.createObjectURL(file)
            return { id: tempId('photo'), url, thumbUrl: null, alt: '', isPrimary: false, credit: null }
          })
          const dropped = files.length - added.length
          setSkipped(
            dropped > 0
              ? `${pluralize(dropped, 'file')} skipped. Use JPG, PNG or WebP images up to 8 MB, ${MAX_PHOTOS} photos in all.`
              : null,
          )
          field.onChange([...photos, ...added])
        }

        return (
          <div>
            <p className="mb-3 text-sm text-muted">
              The first photo is the cover. Add a short description to each one so people using screen readers know what it shows.
            </p>
            {photos.length > 0 && (
              <ol className="grid gap-3 sm:grid-cols-2">
                {photos.map((photo, index) => {
                  const altError = Array.isArray(photoErrors) ? photoErrors[index]?.alt?.message : undefined
                  const altId = `${id}-alt-${photo.id}`
                  return (
                    <li key={photo.id} className="flex gap-3 rounded-md border border-line p-2.5">
                      <div className="relative shrink-0">
                        <Img loading="lazy" decoding="async" src={photo.thumbUrl ?? photo.url} alt="" className="size-24 rounded-sm object-cover" />
                        {index === 0 && (
                          <span className="absolute top-1 left-1 rounded-xs bg-navy-800 px-1.5 py-0.5 text-[0.6875rem] font-medium text-white">
                            Cover
                          </span>
                        )}
                      </div>
                      <div className="flex min-w-0 flex-1 flex-col gap-2">
                        <FormField id={altId} label={`Photo ${index + 1} description`} error={altError}>
                          <Input
                            id={altId}
                            placeholder="Bedroom with study desk"
                            className="h-9"
                            {...fieldAria(altId, altError)}
                            {...register(`photos.${index}.alt`)}
                          />
                        </FormField>
                        <div className="flex flex-wrap gap-1">
                          <Button
                            variant="ghost"
                            size="icon-sm"
                            aria-label={`Move photo ${index + 1} earlier`}
                            disabled={index === 0}
                            onClick={() => field.onChange(move(photos, index, index - 1))}
                          >
                            <ArrowUp />
                          </Button>
                          <Button
                            variant="ghost"
                            size="icon-sm"
                            aria-label={`Move photo ${index + 1} later`}
                            disabled={index === photos.length - 1}
                            onClick={() => field.onChange(move(photos, index, index + 1))}
                          >
                            <ArrowDown />
                          </Button>
                          {index > 0 && (
                            <Button variant="ghost" size="sm" onClick={() => field.onChange(move(photos, index, 0))}>
                              <Star aria-hidden />
                              Make cover
                            </Button>
                          )}
                          <Button
                            variant="ghost"
                            size="sm"
                            className="text-danger"
                            onClick={() => field.onChange(photos.filter((p) => p.id !== photo.id))}
                            aria-label={`Remove photo ${index + 1}`}
                          >
                            <Trash2 aria-hidden />
                            Remove
                          </Button>
                        </div>
                      </div>
                    </li>
                  )
                })}
              </ol>
            )}
            <input
              ref={inputRef}
              id={`${id}-files`}
              type="file"
              accept="image/jpeg,image/png,image/webp"
              multiple
              className="sr-only"
              tabIndex={-1}
              aria-hidden
              onChange={onFiles}
            />
            <div className="mt-3 flex flex-wrap items-center gap-x-4 gap-y-2">
              <Button variant="outline" onClick={() => inputRef.current?.click()} disabled={photos.length >= MAX_PHOTOS}>
                <ImagePlus aria-hidden />
                Add photos
              </Button>
              <span className="text-xs text-muted">
                {photos.length}/{MAX_PHOTOS} · JPG, PNG or WebP, up to 8 MB each
              </span>
            </div>
            {skipped && <p className="mt-2 text-xs text-ink-soft">{skipped}</p>}
            {photoErrors?.message && <p className="mt-2 text-xs text-danger">{photoErrors.message}</p>}
          </div>
        )
      }}
    />
  )
}
