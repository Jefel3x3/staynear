import { ChevronDown, MessageCircleQuestion } from 'lucide-react'
import { Accordion } from 'radix-ui'
import { Link } from 'react-router'
import { Button } from '@/components/ui/button'
import { FAQ } from '@/content/faq'
import { ROUTES } from '@/constants/routes'

export default function FaqPage() {
  return (
    <div className="mx-auto w-full max-w-3xl px-4 py-10 md:px-6 md:py-14">
      <h1 className="text-3xl font-semibold tracking-tight text-ink md:text-4xl">Questions and answers</h1>
      <p className="mt-3 text-ink-soft">How renting and listing work on StayNear, and how to stay safe.</p>

      <nav aria-label="Topics" className="mt-6 flex flex-wrap gap-2">
        {FAQ.map((group) => (
          <a
            key={group.id}
            href={`#${group.id}`}
            className="inline-flex h-8 items-center rounded-full border border-line-strong px-3 text-sm hover:border-charcoal-soft hover:text-charcoal"
          >
            {group.title}
          </a>
        ))}
      </nav>

      {FAQ.map((group) => (
        <section key={group.id} id={group.id} aria-labelledby={`${group.id}-title`} className="mt-10 scroll-mt-24">
          <h2 id={`${group.id}-title`} className="mb-3 text-lg font-semibold">
            {group.title}
          </h2>
          <Accordion.Root type="multiple" className="divide-y divide-line frost rounded-[18px]">
            {group.items.map((item) => (
              <Accordion.Item key={item.id} value={item.id} id={item.id} className="scroll-mt-24">
                <Accordion.Header>
                  <Accordion.Trigger className="group flex w-full items-center justify-between gap-4 px-4 py-4 text-left font-medium text-ink hover:bg-page">
                    {item.question}
                    <ChevronDown className="size-4 shrink-0 text-muted transition-transform group-data-[state=open]:rotate-180" aria-hidden />
                  </Accordion.Trigger>
                </Accordion.Header>
                <Accordion.Content className="space-y-2 px-4 pb-4 text-sm leading-relaxed text-ink-soft">
                  {item.answer.map((paragraph) => (
                    <p key={paragraph.slice(0, 32)}>{paragraph}</p>
                  ))}
                </Accordion.Content>
              </Accordion.Item>
            ))}
          </Accordion.Root>
        </section>
      ))}

      <div className="mt-12 flex flex-col items-start gap-4 rounded-[28px] bg-stone p-6 sm:flex-row sm:items-center md:p-8">
        <MessageCircleQuestion className="size-8 shrink-0 text-charcoal" strokeWidth={1.5} aria-hidden />
        <div className="flex-1">
          <h2 className="font-semibold text-charcoal-strong">Didn’t find your answer?</h2>
          <p className="text-sm text-ink-soft">Send us a message and we’ll get back to you.</p>
        </div>
        <Button asChild variant="primary">
          <Link to={ROUTES.contact}>Contact us</Link>
        </Button>
      </div>
    </div>
  )
}
