import { useId, type ReactNode } from 'react'
import { AMENITY_ICONS, PROPERTY_TYPE_ICONS } from '@/components/property/icons'
import { Input, NativeSelect } from '@/components/ui/input'
import { Checkbox, Switch } from '@/components/ui/misc'
import { CITIES } from '@/constants/locations'
import { BUDGET_PRESETS } from '@/constants/search'
import { AMENITIES, FURNISHING, GENDER_POLICIES, PROPERTY_TYPES, ROOM_TYPES } from '@/constants/property'
import type { PropertyFilters } from '@/types'
import { toggleIn } from '@/utils/list'
import { ChipToggle } from './ChipToggle'
import { NearbyPicker } from './NearbyPicker'

const PROVINCES = [...new Set(CITIES.map((c) => c.province))]

function Section({ title, children, hint }: { title: string; children: ReactNode; hint?: string }) {
  return (
    <fieldset className="border-b border-line px-5 py-5 last:border-b-0">
      <legend className="float-left mb-3 w-full text-[0.9375rem] font-semibold">{title}</legend>
      {hint && <p className="clear-both -mt-1 mb-3 text-[0.8125rem] text-muted">{hint}</p>}
      <div className="clear-both">{children}</div>
    </fieldset>
  )
}

function parseAmount(raw: string): number | null {
  const digits = raw.replace(/[^\d]/g, '')
  return digits ? Number(digits) : null
}

interface FilterFieldsProps {
  value: PropertyFilters
  onChange: (next: PropertyFilters) => void
}

/** Every search filter. Used by the filter panel; changes stay a draft until applied. */
export function FilterFields({ value, onChange }: FilterFieldsProps) {
  const ids = { province: useId(), city: useId(), min: useId(), max: useId(), available: useId() }
  const set = (patch: Partial<PropertyFilters>) => onChange({ ...value, ...patch })
  const cities = CITIES.filter((c) => !value.province || c.province === value.province)

  return (
    <div>
      <Section title="Location">
        <div className="grid grid-cols-2 gap-3">
          <div>
            <label htmlFor={ids.province} className="mb-1.5 block text-[0.8125rem] text-muted">
              Province
            </label>
            <NativeSelect
              id={ids.province}
              value={value.province ?? ''}
              onChange={(e) => {
                const province = e.target.value || null
                const keepCity = CITIES.some((c) => c.city === value.city && c.province === province)
                set({ province, city: keepCity ? value.city : null })
              }}
            >
              <option value="">Any province</option>
              {PROVINCES.map((p) => (
                <option key={p}>{p}</option>
              ))}
            </NativeSelect>
          </div>
          <div>
            <label htmlFor={ids.city} className="mb-1.5 block text-[0.8125rem] text-muted">
              City or municipality
            </label>
            <NativeSelect
              id={ids.city}
              value={value.city ?? ''}
              onChange={(e) => {
                const city = CITIES.find((c) => c.city === e.target.value)
                set({ city: city?.city ?? null, province: city?.province ?? value.province })
              }}
            >
              <option value="">Any city</option>
              {cities.map((c) => (
                <option key={c.city}>{c.city}</option>
              ))}
            </NativeSelect>
          </div>
        </div>
      </Section>

      <Section title="Near a place" hint="Find places close to you, your school or your work.">
        <NearbyPicker value={value.near} onChange={(near) => set({ near })} />
      </Section>

      <Section title="Type of place">
        <div className="flex flex-wrap gap-2">
          {PROPERTY_TYPES.map((type) => {
            const Icon = PROPERTY_TYPE_ICONS[type.value]
            return (
              <ChipToggle
                key={type.value}
                pressed={value.types.includes(type.value)}
                onClick={() => set({ types: toggleIn(value.types, type.value) })}
                icon={<Icon aria-hidden />}
              >
                {type.label}
              </ChipToggle>
            )
          })}
        </div>
      </Section>

      <Section title="Monthly budget" hint="Based on the lowest price of a free room.">
        <div className="flex flex-wrap gap-2">
          {BUDGET_PRESETS.map((preset) => (
            <ChipToggle
              key={preset.label}
              pressed={value.minPrice === preset.min && value.maxPrice === preset.max}
              onClick={() =>
                value.minPrice === preset.min && value.maxPrice === preset.max
                  ? set({ minPrice: null, maxPrice: null })
                  : set({ minPrice: preset.min, maxPrice: preset.max })
              }
            >
              {preset.label}
            </ChipToggle>
          ))}
        </div>
        <div className="mt-3 grid grid-cols-2 gap-3">
          <div>
            <label htmlFor={ids.min} className="mb-1.5 block text-[0.8125rem] text-muted">
              Minimum (₱)
            </label>
            <Input
              id={ids.min}
              inputMode="numeric"
              placeholder="No minimum"
              value={value.minPrice ?? ''}
              onChange={(e) => set({ minPrice: parseAmount(e.target.value) })}
            />
          </div>
          <div>
            <label htmlFor={ids.max} className="mb-1.5 block text-[0.8125rem] text-muted">
              Maximum (₱)
            </label>
            <Input
              id={ids.max}
              inputMode="numeric"
              placeholder="No maximum"
              value={value.maxPrice ?? ''}
              onChange={(e) => set({ maxPrice: parseAmount(e.target.value) })}
              aria-invalid={value.minPrice !== null && value.maxPrice !== null && value.maxPrice < value.minPrice}
            />
          </div>
        </div>
        {value.minPrice !== null && value.maxPrice !== null && value.maxPrice < value.minPrice && (
          <p className="mt-2 text-[0.8125rem] text-danger">The maximum is lower than the minimum.</p>
        )}
      </Section>

      <Section title="Availability">
        <label htmlFor={ids.available} className="flex items-center justify-between gap-4">
          <span className="text-sm">Only places with a free room or bed</span>
          <Switch
            id={ids.available}
            checked={value.availableOnly}
            onCheckedChange={(checked) => set({ availableOnly: checked })}
          />
        </label>
      </Section>

      <Section title="Room type">
        <div className="flex flex-wrap gap-2">
          {ROOM_TYPES.map((room) => (
            <ChipToggle
              key={room.value}
              pressed={value.roomTypes.includes(room.value)}
              onClick={() => set({ roomTypes: toggleIn(value.roomTypes, room.value) })}
            >
              {room.label}
            </ChipToggle>
          ))}
        </div>
      </Section>

      <Section title="Amenities" hint="Show places that have all of these.">
        <div className="grid grid-cols-1 gap-x-4 gap-y-3 xs:grid-cols-2">
          {AMENITIES.map((amenity) => {
            const Icon = AMENITY_ICONS[amenity.value]
            const id = `amenity-${amenity.value}`
            return (
              <label key={amenity.value} htmlFor={id} className="flex cursor-pointer items-center gap-2.5 text-sm">
                <Checkbox
                  id={id}
                  checked={value.amenities.includes(amenity.value)}
                  onCheckedChange={() => set({ amenities: toggleIn(value.amenities, amenity.value) })}
                />
                <Icon className="size-4 text-muted" aria-hidden />
                {amenity.label}
              </label>
            )
          })}
        </div>
      </Section>

      <Section title="Furnishing">
        <div className="flex flex-wrap gap-2">
          {FURNISHING.map((option) => (
            <ChipToggle
              key={option.value}
              pressed={value.furnishing.includes(option.value)}
              onClick={() => set({ furnishing: toggleIn(value.furnishing, option.value) })}
            >
              {option.label}
            </ChipToggle>
          ))}
        </div>
      </Section>

      <Section title="Who can stay">
        <div className="flex flex-wrap gap-2" role="radiogroup" aria-label="Who can stay">
          <ChipToggle role="radio" aria-checked={value.gender === null} pressed={value.gender === null} onClick={() => set({ gender: null })}>
            Anyone
          </ChipToggle>
          {GENDER_POLICIES.map((option) => (
            <ChipToggle
              key={option.value}
              role="radio"
              aria-checked={value.gender === option.value}
              pressed={value.gender === option.value}
              onClick={() => set({ gender: option.value })}
            >
              {option.label}
            </ChipToggle>
          ))}
        </div>
      </Section>
    </div>
  )
}
