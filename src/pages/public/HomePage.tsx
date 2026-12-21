import { ArrowRight, BadgeCheck, GraduationCap, MapPin, MessageSquareText, Search, Send } from 'lucide-react'
import { useId, useMemo, useState, type FormEvent, type ReactNode } from 'react'
import { Link, useNavigate } from 'react-router'
import { ErrorState } from '@/components/common/states'
import { PROPERTY_TYPE_ICONS } from '@/components/property/icons'
import { PropertyCardSkeleton, PropertyGridCard } from '@/components/property/PropertyCards'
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
      className="grid gap-3 rounded-md border border-line bg-surface p-4 shadow-raised sm:grid-cols-2 lg:grid-cols-[1.1fr_1.3fr_1fr_1fr_auto] lg:items-end lg:p-3"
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
      <Button type="submit" size="lg" className="sm:col-span-2 lg:col-span-1">
        <Search aria-hidden />
        Search
      </Button>
    </form>
  )
}

function Hero() {
  return (
    <section className="relative overflow-hidden bg-surface">
      <div className="mx-auto grid max-w-[1280px] gap-8 px-4 pt-8 pb-10 md:px-6 md:pt-12 lg:grid-cols-[1.05fr_1fr] lg:items-center lg:gap-12 lg:pb-14">
        <div>
          <h1 className="text-[2.25rem] leading-[1.05] font-semibold tracking-tight text-navy-950 sm:text-5xl lg:text-[3.5rem]">
            Find a place.
            <br />
            <span className="text-coral-600">Feel at home.</span>
          </h1>
          <p className="mt-4 max-w-md text-base text-ink-soft md:text-lg">
            Apartments, boarding houses, dorms and bedspaces near your school or work. Monthly prices, free rooms
            and owners you can message directly.
          </p>
          <ul className="mt-6 flex flex-wrap gap-x-5 gap-y-2 text-sm text-ink-soft">
            <li className="flex items-center gap-1.5">
              <BadgeCheck className="size-4 text-navy-700" aria-hidden />
              Verified owners
            </li>
            <li className="flex items-center gap-1.5">
              <MessageSquareText className="size-4 text-navy-700" aria-hidden />
              Chat before you visit
            </li>
            <li className="flex items-center gap-1.5">
              <MapPin className="size-4 text-navy-700" aria-hidden />
              Search near a school
            </li>
          </ul>
        </div>
        <figure className="relative hidden lg:block">
          <Img
            src={HERO_PHOTO.url}
            srcSet={`${HERO_PHOTO.thumbUrl} 640w, ${HERO_PHOTO.url} 1280w`}
            sizes="(min-width: 1280px) 600px, 46vw"
            alt={HERO_PHOTO.alt}
            fetchPriority="high"
            className="aspect-[4/3] w-full rounded-md object-cover"
          />
          <figcaption className="mt-2 text-right text-[0.6875rem] text-muted">
            Photo:{' '}
            <a href={HERO_PHOTO.credit.source} target="_blank" rel="noreferrer" className="underline hover:text-ink">
              {HERO_PHOTO.credit.author}
            </a>
            , {HERO_PHOTO.credit.license}
          </figcaption>
        </figure>
        <div className="lg:col-span-2">
          <HeroSearch />
        </div>
      </div>
    </section>
  )
}

/* ---------- Quick ways in ---------- */

function SectionHeader({ title, description, action }: { title: string; description?: string; action?: ReactNode }) {
  return (
    <div className="mb-5 flex flex-wrap items-end justify-between gap-3">
      <div>
        <h2 className="text-xl font-semibold tracking-tight text-ink md:text-2xl">{title}</h2>
        {description && <p className="mt-1 text-sm text-muted">{description}</p>}
      </div>
      {action}
    </div>
  )
}

function BrowseByType() {
  return (
    <section className="mx-auto w-full max-w-[1280px] px-4 py-10 md:px-6">
      <SectionHeader title="What are you looking for?" />
      <ul className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-6">
        {PROPERTY_TYPES.map((type) => {
          const Icon = PROPERTY_TYPE_ICONS[type.value]
          return (
            <li key={type.value}>
              <Link
                to={exploreHref({ types: [type.value] })}
                className="flex h-full flex-col gap-3 rounded-sm border border-line bg-surface p-4 transition-colors hover:border-navy-700/40 hover:bg-lavender/50"
              >
                <Icon className="size-6 text-navy-800" strokeWidth={1.6} aria-hidden />
                <span className="text-sm font-medium text-ink">{type.plural}</span>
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
      <ul className="flex flex-wrap gap-2">
        {LANDMARKS.map((landmark) => (
          <li key={landmark.name}>
            <Link
              to={exploreHref({ near: { center: { lat: landmark.lat, lng: landmark.lng }, label: landmark.name, radiusKm: 3 } })}
              className="inline-flex h-9 items-center gap-2 rounded-full border border-line-strong bg-surface px-3.5 text-sm text-ink hover:border-navy-700 hover:text-navy-800"
            >
              {landmark.kind === 'school' ? (
                <GraduationCap className="size-4 text-muted" aria-hidden />
              ) : (
                <MapPin className="size-4 text-muted" aria-hidden />
              )}
              {landmark.name}
              <span className="text-xs text-muted">{landmark.city}</span>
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
    <section className="border-y border-line bg-page">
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
          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
            {state.status === 'loading' && !state.data
              ? Array.from({ length: 4 }, (_, i) => <PropertyCardSkeleton key={i} variant="grid" />)
              : featured.map((property, i) => <PropertyGridCard key={property.id} property={property} eager={i < 2} />)}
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
              className="group flex h-full items-center justify-between gap-3 rounded-sm border border-line bg-surface px-4 py-3.5 transition-colors hover:border-navy-700/40"
            >
              <span className="min-w-0">
                <span className="block font-medium text-ink">{city.city}</span>
                <span className="block text-xs text-muted">{city.province}</span>
              </span>
              <span className="shrink-0 text-right">
                {loading ? (
                  <Skeleton className="h-4 w-16" />
                ) : (
                  <>
                    <span className="block text-sm font-medium text-navy-800">{pluralize(city.count, 'place')}</span>
                    {city.from !== null && <span className="block text-xs text-muted">from {formatPeso(city.from)}</span>}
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
  { icon: Search, title: 'Search near where you study or work', body: 'Filter by budget, room type, amenities and who can stay.' },
  { icon: Send, title: 'Send an inquiry', body: 'Pick a room and a move-in date. The owner sees your renter profile.' },
  { icon: MessageSquareText, title: 'Chat, visit, move in', body: 'Ask questions in the chat and arrange a visit before you pay anything.' },
]

function HowItWorks() {
  return (
    <section className="mx-auto w-full max-w-[1280px] px-4 pb-10 md:px-6 md:pb-12">
      <SectionHeader title="How StayNear works" />
      <ol className="grid gap-4 md:grid-cols-3">
        {STEPS.map((step, index) => (
          <li key={step.title} className="flex gap-4 rounded-sm border border-line bg-surface p-5">
            <span className="grid size-10 shrink-0 place-items-center rounded-full bg-lavender text-navy-800">
              <step.icon className="size-5" aria-hidden />
            </span>
            <div>
              <p className="text-xs font-semibold text-muted">Step {index + 1}</p>
              <h3 className="mt-0.5 font-medium text-ink">{step.title}</h3>
              <p className="mt-1 text-sm text-muted">{step.body}</p>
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
      <div className="flex flex-col gap-5 rounded-md bg-peach px-6 py-8 md:flex-row md:items-center md:px-10">
        <div className="flex-1">
          <h2 className="text-xl font-semibold tracking-tight text-coral-800 md:text-2xl">Have a room or apartment to rent out?</h2>
          <p className="mt-1.5 max-w-xl text-sm text-ink-soft md:text-base">
            Add your place, keep track of which rooms are free, and answer inquiries from one dashboard.
          </p>
        </div>
        <div className="flex flex-wrap gap-2">
          <Button asChild size="lg">
            <Link to={ROUTES.owner.newProperty}>List your place</Link>
          </Button>
          <Button asChild size="lg" variant="outline" className="bg-surface">
            <Link to={`${ROUTES.faq}#owners`}>How listing works</Link>
          </Button>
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
