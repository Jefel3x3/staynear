import { ArrowRight, BadgeCheck, GraduationCap, MapPin, MessageSquareText, Search } from 'lucide-react'
import { useId, useMemo, useState, type FormEvent, type ReactNode } from 'react'
import { Link, useNavigate } from 'react-router'
import { ErrorState } from '@/components/common/states'
import { PROPERTY_TYPE_ICONS } from '@/components/property/icons'
import { PropertyCardSkeleton, PropertyPhotoCard } from '@/components/property/PropertyCards'
import { Button } from '@/components/ui/button'
import { Input, NativeSelect } from '@/components/ui/input'
import { Skeleton } from '@/components/ui/misc'
import { HERO_PHOTO } from '@/content/site'
import { CITIES, LANDMARKS } from '@/constants/locations'
import { PROPERTY_TYPES } from '@/constants/property'
import { ROUTES } from '@/constants/routes'
import { BUDGET_PRESETS } from '@/constants/search'
import { startingPrice } from '@/features/properties/selectors'
import { EMPTY_FILTERS } from '@/features/search/filterProperties'
import { writeFilters } from '@/features/search/urlState'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import type { PropertyFilters, PropertyType } from '@/types'
import { formatPeso, pluralize } from '@/utils/format'
import { Img } from '@/components/ui/img'

/** Builds an Explore link for a set of filters. */
function exploreHref(patch: Partial<PropertyFilters>): string {
  const search = writeFilters(new URLSearchParams(), { ...EMPTY_FILTERS, ...patch }).toString()
  return search ? `${ROUTES.explore}?${search}` : ROUTES.explore
}

/* ---------- Hero search: the four fields from the brief ---------- */

function HeroSearch() {
  const navigate = useNavigate()
  const id = useId()
  const [city, setCity] = useState('')
  const [place, setPlace] = useState('')
  const [type, setType] = useState('')
  const [budget, setBudget] = useState('')

  function submit(event: FormEvent) {
    event.preventDefault()
    const cityOption = CITIES.find((c) => c.city === city)
    const preset = BUDGET_PRESETS[Number(budget)]
    navigate(
      exploreHref({
        query: place,
        city: cityOption?.city ?? null,
        province: cityOption?.province ?? null,
        types: type ? [type as PropertyType] : [],
        minPrice: budget !== '' ? (preset?.min ?? null) : null,
        maxPrice: budget !== '' ? (preset?.max ?? null) : null,
      }),
    )
  }

  return (
    <form
      onSubmit={submit}
      role="search"
      aria-label="Find a place"
      className="grid gap-3 rounded-[24px] border border-white/85 bg-panel-solid p-4 shadow-raised sm:grid-cols-2 md:p-5 lg:grid-cols-[1.1fr_1.3fr_1fr_1fr_auto] lg:items-end"
    >
      <div className="flex flex-col gap-1.5">
        <label htmlFor={`${id}-city`} className="field-label">
          City or municipality
        </label>
        <NativeSelect id={`${id}-city`} value={city} onChange={(e) => setCity(e.target.value)}>
          <option value="">Anywhere</option>
          {CITIES.map((c) => (
            <option key={c.city} value={c.city}>
              {c.city}
            </option>
          ))}
        </NativeSelect>
      </div>
      <div className="flex flex-col gap-1.5">
        <label htmlFor={`${id}-place`} className="field-label">
          Specific location
        </label>
        <Input
          id={`${id}-place`}
          value={place}
          onChange={(e) => setPlace(e.target.value)}
          placeholder="Barangay, school or landmark"
        />
      </div>
      <div className="flex flex-col gap-1.5">
        <label htmlFor={`${id}-type`} className="field-label">
          Type of place
        </label>
        <NativeSelect id={`${id}-type`} value={type} onChange={(e) => setType(e.target.value)}>
          <option value="">Any type</option>
          {PROPERTY_TYPES.map((t) => (
            <option key={t.value} value={t.value}>
              {t.label}
            </option>
          ))}
        </NativeSelect>
      </div>
      <div className="flex flex-col gap-1.5">
        <label htmlFor={`${id}-budget`} className="field-label">
          Monthly budget
        </label>
        <NativeSelect id={`${id}-budget`} value={budget} onChange={(e) => setBudget(e.target.value)}>
          <option value="">Any budget</option>
          {BUDGET_PRESETS.map((preset, index) => (
            <option key={preset.label} value={index}>
              {preset.label}
            </option>
          ))}
        </NativeSelect>
      </div>
      <Button type="submit" size="lg" className="sm:col-span-2 lg:col-span-1 lg:h-11">
        <Search aria-hidden />
        Search
      </Button>
    </form>
  )
}

const PROOF = [
  { icon: BadgeCheck, label: 'Verified owners' },
  { icon: MessageSquareText, label: 'Chat before you visit' },
  { icon: MapPin, label: 'Search near a school' },
]

/** A large photo carries the promise; the search panel overlaps its foot. */
function Hero() {
  return (
    <section className="mx-auto w-full max-w-[1280px] px-4 pt-3 md:px-6 md:pt-6">
      <div className="relative isolate flex min-h-[min(68svh,34rem)] flex-col justify-end overflow-hidden rounded-[28px] bg-fog-deep md:min-h-[32rem]">
        <Img
          src={HERO_PHOTO.url}
          srcSet={`${HERO_PHOTO.thumbUrl} 640w, ${HERO_PHOTO.url} 1280w`}
          sizes="(min-width: 1280px) 1232px, 100vw"
          alt={HERO_PHOTO.alt}
          fetchPriority="high"
          className="absolute inset-0 -z-10 size-full object-cover"
        />
        <div className="photo-scrim absolute inset-x-0 bottom-0 -z-10 h-[78%]" aria-hidden />
        <a
          href={HERO_PHOTO.credit.source}
          target="_blank"
          rel="noreferrer"
          className="frost-blur absolute top-4 right-4 rounded-full px-3 py-1 text-xs text-ink hover:bg-white/85"
        >
          Photo: {HERO_PHOTO.credit.author}, {HERO_PHOTO.credit.license}
        </a>
        <div className="px-5 pt-24 pb-8 text-white md:px-10 md:pb-24">
          <h1 className="text-[2.5rem] leading-[1.02] font-bold tracking-[-0.03em] text-balance sm:text-5xl lg:text-[4rem]">
            Find a place.
            <br />
            Feel at home.
          </h1>
          <p className="mt-4 max-w-lg text-base text-pretty text-white/90 md:text-lg">
            Apartments, boarding houses, dorms and bedspaces near your school or work. Monthly prices, free rooms and
            owners you can message directly.
          </p>
          <ul className="mt-5 flex flex-wrap gap-2">
            {PROOF.map((item) => (
              <li key={item.label} className="inline-flex h-9 items-center gap-2 rounded-full bg-white/90 px-3.5 text-sm font-semibold text-ink">
                <item.icon className="size-4" aria-hidden />
                {item.label}
              </li>
            ))}
          </ul>
        </div>
      </div>
      <div className="relative z-10 -mt-4 md:mx-6 md:-mt-14">
        <HeroSearch />
      </div>
    </section>
  )
}

/* ---------- Quick ways in ---------- */

function SectionHeader({ title, description, action }: { title: string; description?: string; action?: ReactNode }) {
  return (
    <div className="mb-5 flex flex-wrap items-end justify-between gap-3">
      <div>
        <h2 className="text-[1.625rem] leading-tight font-semibold tracking-[-0.02em] text-ink md:text-[2rem]">{title}</h2>
        {description && <p className="mt-1 text-[0.9375rem] text-pretty text-muted">{description}</p>}
      </div>
      {action}
    </div>
  )
}

function BrowseByType() {
  return (
    <section className="mx-auto w-full max-w-[1280px] px-4 pt-12 pb-10 md:px-6 md:pt-16">
      <SectionHeader title="What are you looking for?" />
      <ul className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-6">
        {PROPERTY_TYPES.map((type) => {
          const Icon = PROPERTY_TYPE_ICONS[type.value]
          return (
            <li key={type.value}>
              <Link
                to={exploreHref({ types: [type.value] })}
                className="frost flex h-full min-h-28 flex-col justify-between gap-4 rounded-[18px] p-4 transition-colors duration-150 hover:bg-white"
              >
                <Icon className="size-6 text-charcoal" strokeWidth={1.6} aria-hidden />
                <span className="text-[0.9375rem] font-semibold text-ink">{type.plural}</span>
              </Link>
            </li>
          )
        })}
      </ul>
    </section>
  )
}

function NearSchools() {
  return (
    <section className="mx-auto w-full max-w-[1280px] px-4 pb-10 md:px-6">
      <SectionHeader title="Near your school or work" description="Places within 3 km, closest first." />
      <ul className="scrollbar-none -mx-4 grid auto-cols-max grid-flow-col grid-rows-3 gap-2 overflow-x-auto px-4 md:mx-0 md:flex md:flex-wrap md:overflow-visible md:px-0">
        {LANDMARKS.map((landmark) => (
          <li key={landmark.name}>
            <Link
              to={exploreHref({ near: { center: { lat: landmark.lat, lng: landmark.lng }, label: landmark.name, radiusKm: 3 } })}
              className="inline-flex min-h-11 items-center gap-2 rounded-full bg-white/80 px-4 py-2 text-sm font-medium text-ink transition-colors duration-150 hover:bg-white"
            >
              {landmark.kind === 'school' ? (
                <GraduationCap className="size-4 text-muted" aria-hidden />
              ) : (
                <MapPin className="size-4 text-muted" aria-hidden />
              )}
              {landmark.name}
              <span className="text-[0.8125rem] font-normal text-muted">{landmark.city}</span>
            </Link>
          </li>
        ))}
      </ul>
    </section>
  )
}

/* ---------- Listings and cities, from one search ---------- */

function useHomeListings() {
  const { state, reload } = useAsync(
    () => services.properties.search({ filters: EMPTY_FILTERS, sort: 'recommended', page: 1, pageSize: 200 }),
    [],
  )
  const derived = useMemo(() => {
    const items = state.data?.items ?? []
    const featured = items.filter((p) => p.verificationStatus === 'verified').slice(0, 4)
    const cities = CITIES.map((city) => {
      const inCity = items.filter((p) => p.location.city === city.city)
      return {
        ...city,
        count: inCity.length,
        from: inCity.length > 0 ? Math.min(...inCity.map(startingPrice)) : null,
      }
    })
    return { featured, cities }
  }, [state.data])
  return { state, reload, ...derived }
}

function Featured({ listings }: { listings: ReturnType<typeof useHomeListings> }) {
  const { state, reload, featured } = listings
  return (
    <section>
      <div className="mx-auto max-w-[1280px] px-4 py-10 md:px-6 md:py-12">
        <SectionHeader
          title="Verified places"
          description="Owners who showed us their ID and proof of ownership."
          action={
            <Button asChild variant="link" className="px-0">
              <Link to={ROUTES.explore}>
                See all places
                <ArrowRight aria-hidden />
              </Link>
            </Button>
          }
        />
        {state.status === 'error' && !state.data ? (
          <ErrorState error={state.error} onRetry={reload} title="We couldn’t load listings" />
        ) : (
          <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
            {state.status === 'loading' && !state.data
              ? Array.from({ length: 4 }, (_, i) => <PropertyCardSkeleton key={i} variant="photo" />)
              : featured.map((property) => <PropertyPhotoCard key={property.id} property={property} carousel />)}
          </div>
        )}
      </div>
    </section>
  )
}

function BrowseByCity({ listings }: { listings: ReturnType<typeof useHomeListings> }) {
  const { state, cities } = listings
  const loading = state.status === 'loading' && !state.data
  return (
    <section className="mx-auto w-full max-w-[1280px] px-4 py-10 md:px-6 md:py-12">
      <SectionHeader title="Browse by city" />
      <ul className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        {cities.map((city) => (
          <li key={city.city}>
            <Link
              to={exploreHref({ city: city.city, province: city.province })}
              className="group frost flex h-full items-center justify-between gap-3 rounded-[18px] px-4 py-3.5 transition-colors duration-150 hover:bg-white"
            >
              <span className="min-w-0">
                <span className="block font-semibold text-ink">{city.city}</span>
                <span className="block text-[0.8125rem] text-muted">{city.province}</span>
              </span>
              <span className="shrink-0 text-right">
                {loading ? (
                  <Skeleton className="h-4 w-16" />
                ) : (
                  <>
                    <span className="block text-sm font-semibold text-ink">{pluralize(city.count, 'place')}</span>
                    {city.from !== null && <span className="block text-[0.8125rem] text-muted">from {formatPeso(city.from)}</span>}
                  </>
                )}
              </span>
            </Link>
          </li>
        ))}
      </ul>
    </section>
  )
}

/* ---------- How it works and the owner banner ---------- */

const STEPS = [
  { title: 'Search near where you study or work', body: 'Filter by budget, room type, amenities and who can stay.' },
  { title: 'Send an inquiry', body: 'Pick a room and a move-in date. The owner sees your renter profile.' },
  { title: 'Chat, visit, move in', body: 'Ask questions in the chat and arrange a visit before you pay anything.' },
]

function HowItWorks() {
  return (
    <section className="mx-auto w-full max-w-[1280px] px-4 pb-10 md:px-6 md:pb-12">
      <SectionHeader title="How StayNear works" />
      <ol className="grid gap-4 md:grid-cols-3">
        {STEPS.map((step, index) => (
          <li key={step.title} className="frost flex gap-4 rounded-[24px] p-5">
            <span className="grid size-10 shrink-0 place-items-center rounded-full bg-charcoal text-base font-semibold text-white tabular-nums" aria-hidden>
              {index + 1}
            </span>
            <div>
              <h3 className="text-[1.0625rem] font-semibold text-ink">{step.title}</h3>
              <p className="mt-1 text-[0.9375rem] text-pretty text-muted">{step.body}</p>
            </div>
          </li>
        ))}
      </ol>
    </section>
  )
}

function OwnerBanner() {
  return (
    <section className="mx-auto w-full max-w-[1280px] px-4 pb-12 md:px-6 md:pb-16">
      <div className="flex flex-col gap-6 rounded-[28px] bg-charcoal px-6 py-8 text-white md:flex-row md:items-center md:px-10 md:py-10">
        <div className="flex-1">
          <h2 className="text-[1.625rem] leading-tight font-semibold tracking-[-0.02em] text-balance md:text-[2rem]">
            Have a room or apartment to rent out?
          </h2>
          <p className="mt-2 max-w-xl text-[0.9375rem] text-pretty text-white/80 md:text-base">
            Add your place, keep track of which rooms are free, and answer inquiries from one dashboard.
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-x-6 gap-y-3">
          <Button asChild size="lg" className="justify-between gap-3 bg-white pr-1.5 pl-6 text-ink hover:bg-fog">
            <Link to={ROUTES.owner.newProperty}>
              List your place
              <span aria-hidden className="grid size-10 place-items-center rounded-full bg-charcoal text-white">
                <ArrowRight className="size-4.5" />
              </span>
            </Link>
          </Button>
          <Link
            to={`${ROUTES.faq}#owners`}
            className="py-2 text-[0.9375rem] font-semibold text-white underline decoration-white/40 underline-offset-4 hover:decoration-white"
          >
            How listing works
          </Link>
        </div>
      </div>
    </section>
  )
}

export default function HomePage() {
  const listings = useHomeListings()
  return (
    <>
      <Hero />
      <BrowseByType />
      <NearSchools />
      <Featured listings={listings} />
      <BrowseByCity listings={listings} />
      <HowItWorks />
      <OwnerBanner />
    </>
  )
}
