import { Briefcase, GraduationCap, Landmark as LandmarkIcon, LocateFixed, X } from 'lucide-react'
import { useId } from 'react'
import { Button } from '@/components/ui/button'
import { NativeSelect } from '@/components/ui/input'
import { LANDMARKS, RADIUS_OPTIONS } from '@/constants/locations'
import { GEOLOCATION_MESSAGES, useGeolocation } from '@/features/search/useGeolocation'
import type { NearbyQuery, RadiusKm } from '@/types'
import { cn } from '@/utils/cn'

const KIND_ICON = { school: GraduationCap, workplace: Briefcase, landmark: LandmarkIcon } as const

interface NearbyPickerProps {
  value: NearbyQuery | null
  onChange: (value: NearbyQuery | null) => void
}

/** Search near the person's location, a school, a workplace or a landmark, within a radius. */
export function NearbyPicker({ value, onChange }: NearbyPickerProps) {
  const selectId = useId()
  const { status, locate } = useGeolocation()
  const radiusKm: RadiusKm = value?.radiusKm ?? 3
  const selectedLandmark = LANDMARKS.find((l) => value && l.lat === value.center.lat && l.lng === value.center.lng)

  async function useMyLocation() {
    const point = await locate()
    if (point) onChange({ center: point, label: 'Your location', radiusKm })
  }

  const message = status in GEOLOCATION_MESSAGES ? GEOLOCATION_MESSAGES[status as keyof typeof GEOLOCATION_MESSAGES] : null

  return (
    <div className="space-y-3">
      <div className="flex flex-wrap gap-2">
        <Button variant="outline" size="sm" onClick={useMyLocation} loading={status === 'locating'}>
          {status !== 'locating' && <LocateFixed aria-hidden />}
          {status === 'locating' ? 'Finding you…' : 'Use my location'}
        </Button>
        {value && (
          <Button variant="ghost" size="sm" onClick={() => onChange(null)}>
            <X aria-hidden />
            Clear
          </Button>
        )}
      </div>
      {message && (
        <p role="status" className="rounded-xs border border-line bg-page px-3 py-2 text-[0.8125rem] text-ink-soft">
          {message}
        </p>
      )}

      <div>
        <label htmlFor={selectId} className="mb-1.5 block text-[0.8125rem] text-muted">
          Or near a school, workplace or landmark
        </label>
        <NativeSelect
          id={selectId}
          value={selectedLandmark?.name ?? ''}
          onChange={(e) => {
            const landmark = LANDMARKS.find((l) => l.name === e.target.value)
            onChange(landmark ? { center: { lat: landmark.lat, lng: landmark.lng }, label: landmark.name, radiusKm } : null)
          }}
        >
          <option value="">Choose a place</option>
          {(['school', 'workplace', 'landmark'] as const).map((kind) => (
            <optgroup key={kind} label={kind === 'school' ? 'Schools' : kind === 'workplace' ? 'Workplaces' : 'Landmarks'}>
              {LANDMARKS.filter((l) => l.kind === kind).map((l) => (
                <option key={l.name} value={l.name}>
                  {l.name} · {l.city}
                </option>
              ))}
            </optgroup>
          ))}
        </NativeSelect>
      </div>

      {value && (
        <div>
          <p className="mb-1.5 flex items-center gap-1.5 text-[0.8125rem] text-muted">
            {(() => {
              const Icon = selectedLandmark ? KIND_ICON[selectedLandmark.kind] : LocateFixed
              return <Icon className="size-3.5" aria-hidden />
            })()}
            Within this distance of <span className="font-medium text-ink">{value.label}</span>
          </p>
          <div className="flex rounded-sm border border-line-strong p-0.5" role="radiogroup" aria-label="Search radius">
            {RADIUS_OPTIONS.map((km) => (
              <button
                key={km}
                type="button"
                role="radio"
                aria-checked={radiusKm === km}
                onClick={() => onChange({ ...value, radiusKm: km })}
                className={cn(
                  'flex-1 rounded-xs py-1.5 text-sm transition-colors',
                  radiusKm === km ? 'bg-navy-800 font-medium text-white' : 'hover:bg-page',
                )}
              >
                {km} km
              </button>
            ))}
          </div>
        </div>
      )}
    </div>
  )
}
